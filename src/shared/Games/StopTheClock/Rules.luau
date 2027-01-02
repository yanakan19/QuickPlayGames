--!strict
-- Stop the Clock: a target time, a clock that shows only for its first two seconds,
-- one press each. Closest wins the round; most rounds wins. Both play at once, and
-- neither sees the other's stop until the round is over.
-- Action: { round = n, at = seconds on the clock when you pressed }
--
-- The server judges. It believes the time pressed only if it is no more than LAG
-- behind the server's own clock when the message lands (never ahead of it, bar
-- AHEAD); otherwise the server's own reading counts.
local Rng = require("../../Rng")
local Types = require("../../Types")

export type State = {
	s: number,
	round: number,
	total: number,
	phase: "ready" | "run" | "reveal",
	phaseAt: number,
	target: number,
	stops: { number }, -- this round's, -1 = not pressed
	wins: { number },
	winner: number, -- of the round being revealed
	done: boolean,
	solo: boolean?, -- practice: one stopper, and `wins[1]` is points
}

local CHOICES = { 3, 5, 7 }

local Rules = {
	ROUNDS = 5,
	READY = 2, -- the target is shown
	SHOWN = 2, -- then the clock is seen for this long
	OVER = 4, -- the round ends this long after the target
	REVEAL = 3.5,
	LAG = 0.4,
	AHEAD = 0.1,
}

local function start(state: State)
	local rng = Rng.new(0)
	rng.s = state.s
	state.target = rng:int(40, 100) / 10
	state.s = rng.s
	state.stops = { -1, -1 }
	state.winner = 0
end

function Rules.new(seed: number, _first: number, options: Types.Options?): State
	local wanted = options and options.rounds
	local state: State = {
		s = Rng.new(seed).s,
		round = 1,
		total = if table.find(CHOICES, wanted :: number) then wanted :: number else Rules.ROUNDS,
		phase = "ready",
		phaseAt = 0,
		target = 0,
		stops = { -1, -1 },
		wins = { 0, 0 },
		winner = 0,
		done = false,
		solo = options ~= nil and options.solo == true,
	}
	start(state)
	return state
end

function Rules.turn(_state: State): number
	return 0
end

function Rules.validate(state: State, seat: number, action: unknown, now: number): boolean
	if state.done or state.phase ~= "run" or (seat ~= 1 and seat ~= 2) or type(action) ~= "table" then
		return false
	end
	local round, at = (action :: any).round, (action :: any).at
	return round == state.round
		and type(at) == "number"
		and at == at
		and state.stops[seat] < 0
		and now >= state.phaseAt
end

-- How far off a stop was, in hundredths. Never pressing is worst of all.
local function miss(state: State, seat: number): number
	local stop = state.stops[seat]
	return if stop < 0 then math.huge else math.abs(math.round(stop * 100) - math.round(state.target * 100))
end

local function reveal(state: State, now: number): Types.Event
	local a, b = miss(state, 1), miss(state, 2)
	state.winner = if a == b then 0 elseif a < b then 1 else 2
	if state.solo then
		-- A point for every hundredth inside a second of the target.
		state.winner = 0
		state.wins[1] += if a < 100 then 100 - a else 0
	elseif state.winner ~= 0 then
		state.wins[state.winner] += 1
	end
	state.phase = "reveal"
	state.phaseAt = now
	return { kind = "reveal", winner = state.winner }
end

function Rules.apply(state: State, seat: number, action: any, now: number): { Types.Event }
	local mine = now - state.phaseAt
	local claimed: number = action.at
	local at = if claimed >= mine - Rules.LAG and claimed <= mine + Rules.AHEAD then claimed else mine
	state.stops[seat] = math.round(math.max(0, at) * 100) / 100
	local events: { Types.Event } = { { kind = "stop", seat = seat, only = seat } }
	if state.stops[1] >= 0 and (state.solo or state.stops[2] >= 0) then
		table.insert(events, reveal(state, now))
	end
	return events
end

function Rules.tick(state: State, now: number): { Types.Event }
	if state.done then
		return {}
	end
	local elapsed = now - state.phaseAt
	if state.phase == "ready" then
		if elapsed < Rules.READY then
			return {}
		end
		state.phase = "run"
		state.phaseAt = state.phaseAt + Rules.READY
		return { { kind = "run" } }
	elseif state.phase == "run" then
		if elapsed < state.target + Rules.OVER then
			return {}
		end
		return { reveal(state, now) }
	end
	if elapsed < Rules.REVEAL then
		return {}
	end
	local left = state.total - state.round
	if left <= 0 or (not state.solo and math.abs(state.wins[1] - state.wins[2]) > left) then
		state.done = true
		return { { kind = "done" } }
	end
	state.round += 1
	state.phase = "ready"
	state.phaseAt = now
	start(state)
	return { { kind = "round" } }
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	local a, b = state.wins[1], state.wins[2]
	if state.solo then
		return { winner = 0, reason = "rounds", score = { a, 0 } }
	end
	return { winner = if a == b then 0 elseif a > b then 1 else 2, reason = "rounds", score = { a, b } }
end

function Rules.view(state: State, seat: number): any
	local shown = state.phase == "reveal"
	return {
		round = state.round,
		total = state.total,
		target = state.target,
		phase = state.phase,
		phaseAt = state.phaseAt,
		mine = state.stops[seat],
		theirs = if shown then state.stops[3 - seat] else -1,
		winner = if shown then state.winner else 0,
		score = table.clone(state.wins),
		solo = state.solo,
		series = if state.solo
			then nil
			else {
				mode = "rounds",
				round = state.round,
				total = state.total,
				wins = table.clone(state.wins),
				over = false,
				winner = 0,
			},
		done = state.done,
	}
end

return Rules
