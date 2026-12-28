--!strict
-- Tower Climb. Two towers. On your turn a marker swings across a bar: tap while it
-- is in the green to climb (two ledges from the very middle). The green narrows
-- with every step, and a miss drops you to your last safe ledge and ends the turn.
-- Rest keeps what you have climbed and ends the turn. First to the top wins; if
-- the starter gets there first, the other has one turn to draw level. No chance.
-- Action: { n, at = where the marker was, -1 to 1 } or { n, rest = true }.
local Check = require("../../Check")
local Types = require("../../Types")

export type State = {
	first: number,
	top: number,
	turn: number,
	actions: number,
	height: { number },
	safe: { number }, -- the ledge a miss drops back to
	streak: number, -- climbs made this turn
	turns: number, -- turns finished
	done: boolean,
	winner: number,
	reason: string,
}

local MAX_TURNS = 60 -- far beyond a real game; it only stops an endless one

local Rules = { turnSeconds = 20, MAX_TURNS = MAX_TURNS }

-- Half the width of the green, of a bar that runs -1 to 1.
function Rules.zone(streak: number): number
	return math.max(0.13, 0.46 - 0.065 * streak)
end

-- The middle part of it, worth two ledges.
function Rules.sweet(streak: number): number
	return Rules.zone(streak) * 0.3
end

-- Ledges a tap climbs; 0 is a miss.
function Rules.gain(at: number, streak: number): number
	local off = math.abs(at)
	return if off <= Rules.sweet(streak) then 2 elseif off <= Rules.zone(streak) then 1 else 0
end

-- Seconds the marker takes to cross and come back.
function Rules.period(streak: number): number
	return math.max(1.1, 1.8 - 0.1 * streak)
end

function Rules.new(_seed: number, first: number, options: any): State
	local wanted = options and options.rounds
	return {
		first = first,
		top = if wanted == 10 or wanted == 20 then wanted else 15,
		turn = first,
		actions = 0,
		height = { 0, 0 },
		safe = { 0, 0 },
		streak = 0,
		turns = 0,
		done = false,
		winner = 0,
		reason = "",
	}
end

function Rules.turn(state: State): number
	return state.turn
end

function Rules.validate(state: State, seat: number, action: unknown, _now: number): boolean
	if state.done or state.turn ~= seat or type(action) ~= "table" then
		return false
	end
	local move = action :: any
	if not Check.int(move.n, state.actions, state.actions) then
		return false
	end
	if move.rest ~= nil then
		-- nothing to keep, nothing to rest for
		return move.rest == true and move.at == nil and state.streak > 0
	end
	return Check.number(move.at, -1, 1)
end

local function finish(state: State, winner: number, reason: string)
	state.done, state.turn, state.winner, state.reason = true, 0, winner, reason
end

local function endTurn(state: State, seat: number)
	local other = 3 - seat
	state.safe[seat] = state.height[seat]
	state.streak = 0
	state.turns += 1
	local top = state.top
	if state.height[seat] >= top then
		if seat == state.first then
			state.turn = other -- their one turn to draw level
		else
			finish(state, if state.height[other] >= top then 0 else seat, "top")
		end
	elseif state.height[other] >= top then
		finish(state, other, "top")
	elseif state.turns >= MAX_TURNS then
		local a, b = state.height[1], state.height[2]
		finish(state, if a == b then 0 elseif a > b then 1 else 2, "highest")
	else
		state.turn = other
	end
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	state.actions += 1
	local from = state.height[seat]
	local event: Types.Event = { kind = "climb", seat = seat, from = from, to = from, streak = state.streak }
	if action.rest then
		event.kind = "rest"
		event.pause = 0.8
		endTurn(state, seat)
		return { event }
	end
	local gain = Rules.gain(action.at, state.streak)
	event.at = action.at
	event.gain = gain
	if gain == 0 then
		state.height[seat] = state.safe[seat]
		event.to = state.height[seat]
		event.pause = 2.3
		endTurn(state, seat)
	else
		state.height[seat] = math.min(state.top, from + gain)
		event.to = state.height[seat]
		event.pause = 1.8
		state.streak += 1
		if state.height[seat] >= state.top then
			endTurn(state, seat)
		end
	end
	return { event }
end

-- Out of time: keep what there is, or else a missed step.
function Rules.timeout(state: State, _seat: number): any
	if state.streak > 0 then
		return { n = state.actions, rest = true }
	end
	return { n = state.actions, at = 1 }
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	return { winner = state.winner, reason = state.reason, score = table.clone(state.height) }
end

function Rules.view(state: State, _seat: number): any
	return {
		series = {
			mode = "ledges",
			round = state.turns // 2 + 1,
			total = state.top,
			wins = { 0, 0 },
			over = false,
			winner = 0,
		},
		score = table.clone(state.height),
		top = state.top,
		turn = state.turn,
		actions = state.actions,
		height = table.clone(state.height),
		safe = table.clone(state.safe),
		streak = state.streak,
		done = state.done,
	}
end

return Rules
