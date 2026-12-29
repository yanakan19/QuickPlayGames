--!strict
-- Basketball. One ball each in turn, from the same spot for both; the hoop moves
-- and gets farther away as the game goes. Most baskets wins; level after the last
-- ball, one more each until someone is ahead.
-- Action: { n, aim, power }  n = balls thrown so far; aim = where the ball crosses
-- the hoop's depth (-1 left to 1 right); power = how far it flies (0 to 1).
local Check = require("../../Check")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type Hoop = { x: number, far: number } -- x: -1..1 across, far: 0 near to 1
export type State = {
	seed: number,
	first: number,
	balls: number, -- each, before extra ones
	taken: number,
	turn: number,
	hoop: Hoop,
	shots: { { boolean } }, -- per seat, made or not
	score: { number },
	done: boolean,
	winner: number,
}

local EXTRA = 10 -- balls each at most after a level game, then it is a draw
local RIM = 0.125 -- how far off across still drops in
local DEEP = 0.065 -- and how far off in strength

local Rules = { turnSeconds = 20, EXTRA = EXTRA, RIM = RIM, DEEP = DEEP }

-- The strength that reaches the hoop.
function Rules.need(far: number): number
	return 0.45 + 0.35 * far
end

-- Where the hoop stands for pair number `k` (from 0). The same for both players.
function Rules.hoop(seed: number, k: number): Hoop
	local rng = Rng.new(seed + k * 7907)
	if k == 0 then
		return { x = 0, far = 0.1 }
	end
	local reach = math.min(k / 8, 1)
	return {
		x = rng:range(0.2 + 0.35 * reach, 0.25 + 0.45 * reach) * (if rng:chance(0.5) then 1 else -1),
		far = math.clamp(reach * 0.75 + rng:range(0, 0.25), 0, 1),
	}
end

-- How a throw ends: "swish", "in", "board" (all score), "rim", "short", "long",
-- "left" or "right". Also how far off it was, in rims across and in strength.
function Rules.judge(hoop: Hoop, aim: number, power: number): (string, number, number)
	local across = (aim - hoop.x) / RIM
	local deep = (power - Rules.need(hoop.far)) / DEEP
	local off = math.sqrt(across * across + deep * deep)
	local how
	if off <= 0.6 then
		how = "swish"
	elseif off <= 1 then
		how = "in"
	elseif deep > 0.8 and deep <= 2.2 and math.abs(across) <= 0.75 then
		how = "board" -- a little long, straight: down off the backboard
	elseif off <= 1.7 then
		how = "rim"
	elseif math.abs(deep) >= math.abs(across) then
		how = if deep < 0 then "short" else "long"
	else
		how = if across < 0 then "left" else "right"
	end
	return how, across, deep
end

function Rules.scores(how: string): boolean
	return how == "swish" or how == "in" or how == "board"
end

function Rules.new(seed: number, first: number, options: any): State
	local wanted = options and options.rounds
	return {
		seed = seed,
		first = first,
		balls = if wanted == 5 or wanted == 15 then wanted else 10,
		taken = 0,
		turn = first,
		hoop = Rules.hoop(seed, 0),
		shots = { {}, {} },
		score = { 0, 0 },
		done = false,
		winner = 0,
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
	return Check.int(shot.n, state.taken, state.taken)
		and Check.number(shot.aim, -1, 1)
		and Check.number(shot.power, 0, 1)
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	local hoop = state.hoop
	local how = Rules.judge(hoop, action.aim, action.power)
	local made = Rules.scores(how)
	table.insert(state.shots[seat], made)
	if made then
		state.score[seat] += 1
	end
	state.taken += 1
	local event: Types.Event = {
		kind = "shot",
		seat = seat,
		hoop = hoop,
		aim = action.aim,
		power = action.power,
		how = how,
		pause = 3,
	}
	if state.taken % 2 == 0 then
		local a, b = state.score[1], state.score[2]
		local pairs = state.taken // 2
		if pairs >= state.balls and (a ~= b or pairs >= state.balls + EXTRA) then
			state.done, state.turn = true, 0
			state.winner = if a == b then 0 elseif a > b then 1 else 2
			return { event }
		end
		state.hoop = Rules.hoop(state.seed, pairs)
	end
	-- the same player starts every pair
	state.turn = if state.taken % 2 == 0 then state.first else 3 - state.first
	return { event }
end

-- Out of time: the ball is dropped.
function Rules.timeout(state: State, _seat: number): any
	return { n = state.taken, aim = 0, power = 0 }
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	return { winner = state.winner, reason = "baskets", score = table.clone(state.score) }
end

-- The seed is left out: later hoops are worked out from it.
function Rules.view(state: State, _seat: number): any
	return {
		series = {
			mode = "balls",
			round = state.taken // 2 + 1,
			total = state.balls,
			wins = { 0, 0 },
			over = false,
			winner = 0,
		},
		hoop = table.clone(state.hoop),
		balls = state.balls,
		taken = state.taken,
		turn = state.turn,
		shots = { table.clone(state.shots[1]), table.clone(state.shots[2]) },
		score = table.clone(state.score),
		done = state.done,
	}
end

return Rules
