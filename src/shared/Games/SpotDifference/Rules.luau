--!strict
-- Spot the Difference, as a race: both look at the same two pictures, and each
-- difference belongs to whoever taps it first. Three of the five wins. A wrong
-- tap costs a short wait.
-- Action: { cell = the cell of either picture that was tapped }.
local Check = require("../../Check")
local Types = require("../../Types")
local Scene = require("./Scene")

export type Found = { cell: number, seat: number }
export type State = {
	seed: number,
	over: boolean,
	pair: Scene.Pair,
	found: { Found },
	lock: { number }, -- match time each may tap again
}

local Rules = { duration = 90, WAIT = 1.5, NEEDED = 3 }

function Rules.new(seed: number, _first: number, _options: Types.Options?): State
	return { seed = seed, over = false, pair = Scene.make(seed), found = {}, lock = { 0, 0 } }
end

function Rules.turn(_state: State): number
	return 0
end

function Rules.count(found: { Found }, seat: number): number
	local n = 0
	for _, each in found do
		if each.seat == seat then
			n += 1
		end
	end
	return n
end

local function taken(state: State, cell: number): boolean
	for _, each in state.found do
		if each.cell == cell then
			return true
		end
	end
	return false
end

function Rules.validate(state: State, seat: number, action: unknown, now: number): boolean
	if state.over or type(action) ~= "table" or now < state.lock[seat] then
		return false
	end
	local cell = (action :: any).cell
	return Check.number(cell, 1, Scene.COLS * Scene.ROWS)
		and cell % 1 == 0
		and not taken(state, cell :: number)
end

function Rules.apply(state: State, seat: number, action: any, now: number): { Types.Event }
	local cell: number = action.cell
	if not table.find(state.pair.answers, cell) then
		state.lock[seat] = now + Rules.WAIT
		return { { kind = "wrong", seat = seat, cell = cell, only = seat } }
	end
	table.insert(state.found, { cell = cell, seat = seat })
	if Rules.count(state.found, seat) >= Rules.NEEDED then
		state.over = true
	end
	return { { kind = "found", seat = seat, cell = cell } }
end

function Rules.finish(state: State, _now: number): { Types.Event }
	state.over = true
	return { { kind = "time" } }
end

function Rules.result(state: State): Types.Result?
	if not state.over then
		return nil
	end
	local a, b = Rules.count(state.found, 1), Rules.count(state.found, 2)
	local winner = if a > b then 1 elseif b > a then 2 else 0
	return { winner = winner, reason = if winner == 0 then "equal" else "found", score = { a, b } }
end

-- The pictures, and what has been found. Where the rest are is only told at the end.
function Rules.view(state: State, seat: number): any
	local found = {}
	for i, each in state.found do
		found[i] = table.clone(each)
	end
	return {
		over = state.over,
		a = state.pair.a,
		b = state.pair.b,
		total = #state.pair.answers,
		found = found,
		lock = state.lock[seat],
		answers = if state.over then table.clone(state.pair.answers) else nil,
		score = { Rules.count(state.found, 1), Rules.count(state.found, 2) },
	}
end

return Rules
