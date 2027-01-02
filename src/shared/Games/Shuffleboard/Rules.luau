--!strict
-- Shuffleboard. Four pucks each, thrown in turn onto a numbered square; when all
-- eight have stopped each scores the zone under its middle. First to the target.
-- Action: { n, x, dx, dy, power }  n = throws made so far this round; the rest in
-- the thrower's own view (their end at the bottom, forward is -y).
local Check = require("../../Check")
local Physics = require("./Physics")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type Puck = Physics.Puck
export type State = {
	seed: number,
	first: number,
	target: number,
	round: number,
	lead: number, -- who throws first this round
	thrown: number,
	turn: number,
	zones: { number }, -- see Physics.zone
	pucks: { Puck },
	score: { number },
	done: boolean,
	winner: number,
	reason: string,
}

local EACH = 4
local MAX_ROUNDS = 30 -- far beyond a real game; it only stops an endless one

local Rules = { turnSeconds = 25, EACH = EACH, MAX_ROUNDS = MAX_ROUNDS }

-- Facing zones carry the same number, so both ends see the same board. One of the
-- two inner pairs is the 10.
function Rules.layout(seed: number, round: number): { number }
	local rng = Rng.new(seed + round * 7919)
	local values = rng:shuffle({ 2, 3, 4, 5, 6, 7 })
	local zones = { values[1], values[2], values[3], values[4], values[5], values[5] }
	zones[if rng:chance(0.5) then 5 else 6] = 10
	return zones
end

function Rules.new(seed: number, first: number, options: any): State
	local wanted = options and options.rounds
	return {
		seed = seed,
		first = first,
		target = if wanted == 25 or wanted == 75 then wanted else 50,
		round = 1,
		lead = first,
		thrown = 0,
		turn = first,
		zones = Rules.layout(seed, 1),
		pucks = {},
		score = { 0, 0 },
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
	local shot = action :: any
	if not (Check.int(shot.n, state.thrown, state.thrown) and Check.number(shot.power, 0, 1)) then
		return false
	end
	if not Check.number(shot.x, -Physics.REACH - 0.001, Physics.REACH + 0.001) then
		return false
	end
	if not (Check.number(shot.dx, -1.01, 1.01) and Check.number(shot.dy, -1.01, -0.29)) then
		return false -- it has to go forwards
	end
	local length = shot.dx * shot.dx + shot.dy * shot.dy
	return length >= 0.98 and length <= 1.02
end

-- What each side's pucks are worth where they lie.
function Rules.count(pucks: { Puck }, zones: { number }): { number }
	local out = { 0, 0 }
	for _, puck in pucks do
		local zone = Physics.zone(puck.x, puck.y)
		if zone then
			out[puck.seat] += zones[zone]
		end
	end
	return out
end

local function copy(pucks: { Puck }): { Puck }
	local out = {}
	for i, puck in pucks do
		out[i] = { x = puck.x, y = puck.y, seat = puck.seat }
	end
	return out
end

-- The throw in board terms: seat 2 stands at the far side.
function Rules.world(seat: number, action: any): (number, number, number, number)
	local side = if seat == 1 then 1 else -1
	local dx, dy = Physics.unit(action.dx, action.dy)
	return action.x * side, Physics.LINE * side, dx * side, dy * side
end

local function endRound(state: State): any
	local points = Rules.count(state.pucks, state.zones)
	local resting = {}
	for i, puck in state.pucks do
		local zone = Physics.zone(puck.x, puck.y)
		resting[i] =
			{ x = puck.x, y = puck.y, seat = puck.seat, points = if zone then state.zones[zone] else 0 }
	end
	for seat = 1, 2 do
		state.score[seat] += points[seat]
	end
	local a, b = state.score[1], state.score[2]
	if math.max(a, b) >= state.target and a ~= b then
		state.done, state.winner, state.reason = true, if a > b then 1 else 2, "first to target"
	elseif state.round >= MAX_ROUNDS then
		state.done, state.reason = true, "out of rounds"
		state.winner = if a == b then 0 elseif a > b then 1 else 2
	end
	if state.done then
		state.turn = 0
	else
		state.round += 1
		-- the player behind throws last; level, the start alternates
		if a ~= b then
			state.lead = if a > b then 1 else 2
		else
			state.lead = if state.round % 2 == 1 then state.first else 3 - state.first
		end
		state.thrown = 0
		state.turn = state.lead
		state.zones = Rules.layout(state.seed, state.round)
		state.pucks = {}
	end
	return { points = points, pucks = resting }
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	local x, y, dx, dy = Rules.world(seat, action)
	local before = copy(state.pucks)
	local sim = Physics.run(Physics.start(state.pucks, seat, x, y, dx, dy, action.power))
	state.pucks = Physics.pucks(sim)
	state.thrown += 1
	local event: Types.Event = {
		kind = "throw",
		seat = seat,
		before = before,
		x = x,
		y = y,
		dx = dx,
		dy = dy,
		power = action.power,
		pause = sim.time + 1,
	}
	if state.thrown >= 2 * EACH then
		event.tally = endRound(state)
		event.pause = sim.time + 3
	else
		state.turn = if state.thrown % 2 == 0 then state.lead else 3 - state.lead
	end
	return { event }
end

-- Out of time: straight up the middle.
function Rules.timeout(state: State, _seat: number): any
	return { n = state.thrown, x = 0, dx = 0, dy = -1, power = Physics.powerFor(Physics.LINE) }
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	return { winner = state.winner, reason = state.reason, score = table.clone(state.score) }
end

-- Pucks each side still holds this round.
function Rules.left(state: State): { number }
	local first = (state.thrown + 1) // 2
	local second = state.thrown // 2
	local out = { 0, 0 }
	out[state.lead] = EACH - first
	out[3 - state.lead] = EACH - second
	return out
end

-- The seed is left out: later boards are worked out from it.
function Rules.view(state: State, _seat: number): any
	return {
		series = {
			mode = "target",
			round = state.round,
			total = state.target,
			wins = { 0, 0 },
			over = false,
			winner = 0,
		},
		pucks = copy(state.pucks),
		zones = table.clone(state.zones),
		turn = state.turn,
		thrown = state.thrown,
		left = Rules.left(state),
		round = state.round,
		target = state.target,
		score = table.clone(state.score),
		done = state.done,
	}
end

return Rules
