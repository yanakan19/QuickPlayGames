--!strict
-- Snakes and Ladders, 1 to 100. Both start off the board. A six rolls again.
-- Exact finish: a roll that would pass 100 is not moved. First onto 100 wins.
-- Action: { roll = true }
local Rng = require("../../Rng")
local Types = require("../../Types")

export type State = {
	s: number, -- random generator position
	at: { number }, -- 0 = not on the board yet
	turn: number,
	die: number, -- the last roll, 0 before any
	rolls: number,
	winner: number?,
}

local Rules = {
	turnSeconds = 15,
	LAST = 100,
	CAP = 400, -- rolls, so that a match always ends
	-- foot to top
	LADDERS = {
		[1] = 38,
		[4] = 14,
		[9] = 31,
		[21] = 42,
		[28] = 84,
		[36] = 44,
		[51] = 67,
		[71] = 91,
		[80] = 100,
	} :: {
		[number]: number,
	},
	-- head to tail
	SNAKES = {
		[16] = 6,
		[47] = 26,
		[49] = 11,
		[56] = 53,
		[62] = 19,
		[64] = 60,
		[87] = 24,
		[93] = 73,
		[95] = 75,
		[98] = 78,
	} :: {
		[number]: number,
	},
	-- seconds of the animation: the die, each square, and a snake or ladder
	DIE = 0.7,
	HOP = 0.16,
	SLIDE = 0.8,
}

function Rules.new(seed: number, first: number, _options: Types.Options?): State
	return { s = Rng.new(seed).s, at = { 0, 0 }, turn = first, die = 0, rolls = 0, winner = nil }
end

function Rules.turn(state: State): number
	return if state.winner then 0 else state.turn
end

function Rules.validate(state: State, seat: number, action: unknown, _now: number): boolean
	return not state.winner
		and state.turn == seat
		and type(action) == "table"
		and (action :: any).roll == true
end

function Rules.apply(state: State, seat: number, _action: any, _now: number): { Types.Event }
	local rng = Rng.new(0)
	rng.s = state.s
	local die = rng:int(1, 6)
	state.s = rng.s
	state.die = die
	state.rolls += 1
	local from = state.at[seat]
	local to = if from + die > Rules.LAST then from else from + die
	local final = Rules.LADDERS[to] or Rules.SNAKES[to] or to
	if to == from then
		final = from
	end
	state.at[seat] = final
	if final == Rules.LAST then
		state.winner = seat
	elseif state.rolls >= Rules.CAP then
		local a, b = state.at[1], state.at[2]
		state.winner = if a == b then 0 elseif a > b then 1 else 2
	elseif die ~= 6 then
		state.turn = 3 - seat
	end
	local pause = Rules.DIE + (to - from) * Rules.HOP + (if final ~= to then Rules.SLIDE else 0)
	return { { kind = "roll", seat = seat, die = die, from = from, to = to, final = final, pause = pause } }
end

function Rules.timeout(_state: State, _seat: number): any
	return { roll = true }
end

function Rules.result(state: State): Types.Result?
	local winner = state.winner
	if winner == nil then
		return nil
	end
	return { winner = winner, reason = "finish" }
end

function Rules.view(state: State, _seat: number): any
	return { at = table.clone(state.at), turn = Rules.turn(state), die = state.die, winner = state.winner }
end

return Rules
