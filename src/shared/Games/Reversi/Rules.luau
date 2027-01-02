--!strict
-- Reversi on 8 by 8. Cells are 1..64, left to right, top to bottom. A move traps
-- a line of the other player's discs between the new disc and one of your own,
-- and they turn over. A player with no move is passed over; when neither can
-- move, most discs wins.
-- Action: { cell = 1..64 }.
local Rounds = require("../../Rounds")
local Check = require("../../Check")
local Types = require("../../Types")

export type State = {
	cells: { number }, -- 0 empty, otherwise the seat
	turn: number,
	last: number, -- cell of the newest disc, 0 before the first
	passed: number, -- the seat passed over by the last move, 0 for none
	done: boolean,
}

local Rules = {
	turnSeconds = 30,
}

local CELLS = 64

-- For every cell, the lines leading away from it that are long enough to trap in.
local RAYS: { { { number } } } = {}
for cell = 1, CELLS do
	local x, y = (cell - 1) % 8, (cell - 1) // 8
	local rays = {}
	for dy = -1, 1 do
		for dx = -1, 1 do
			local ray = {}
			local i, j = x + dx, y + dy
			while (dx ~= 0 or dy ~= 0) and i >= 0 and i < 8 and j >= 0 and j < 8 do
				table.insert(ray, j * 8 + i + 1)
				i += dx
				j += dy
			end
			if #ray >= 2 then
				table.insert(rays, ray)
			end
		end
	end
	RAYS[cell] = rays
end

-- The discs `seat` would turn over by playing `cell`. Empty means not allowed.
function Rules.flips(cells: { number }, cell: number, seat: number): { number }
	local taken: { number } = {}
	if cells[cell] ~= 0 then
		return taken
	end
	local other = 3 - seat
	for _, ray in RAYS[cell] do
		local n = 1
		while n <= #ray and cells[ray[n]] == other do
			n += 1
		end
		if n > 1 and n <= #ray and cells[ray[n]] == seat then
			for i = 1, n - 1 do
				table.insert(taken, ray[i])
			end
		end
	end
	return taken
end

function Rules.moves(cells: { number }, seat: number): { number }
	local out: { number } = {}
	for cell = 1, CELLS do
		if cells[cell] == 0 and #Rules.flips(cells, cell, seat) > 0 then
			table.insert(out, cell)
		end
	end
	return out
end

function Rules.count(cells: { number }, seat: number): number
	local n = 0
	for cell = 1, CELLS do
		if cells[cell] == seat then
			n += 1
		end
	end
	return n
end

function Rules.new(_seed: number, first: number): State
	local cells = table.create(CELLS, 0)
	-- The usual cross in the middle: whoever starts has the up-right diagonal.
	cells[29], cells[36] = first, first
	cells[28], cells[37] = 3 - first, 3 - first
	return { cells = cells, turn = first, last = 0, passed = 0, done = false }
end

function Rules.turn(state: State): number
	return state.turn
end

function Rules.validate(state: State, seat: number, action: unknown, _now: number): boolean
	if state.done or state.turn ~= seat or type(action) ~= "table" then
		return false
	end
	local cell = (action :: any).cell
	return Check.int(cell, 1, CELLS) and #Rules.flips(state.cells, cell, seat) > 0
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	local cell: number = action.cell
	local flips = Rules.flips(state.cells, cell, seat)
	state.cells[cell] = seat
	for _, other in flips do
		state.cells[other] = seat
	end
	state.last = cell
	state.passed = 0
	local other = 3 - seat
	if #Rules.moves(state.cells, other) > 0 then
		state.turn = other
	elseif #Rules.moves(state.cells, seat) > 0 then
		state.passed = other
		state.turn = seat
	else
		state.done = true
		state.turn = other
	end
	-- The pause covers the ripple the view plays, and the note about a pass.
	local events: { Types.Event } = {
		{ kind = "place", seat = seat, cell = cell, flips = flips, pause = 1 },
	}
	if state.passed ~= 0 then
		table.insert(events, { kind = "pass", seat = other, pause = 1.2 } :: Types.Event)
	end
	return events
end

-- A player who runs out of time gets the first legal square, not the best one.
function Rules.timeout(state: State, seat: number): any
	return { cell = Rules.moves(state.cells, seat)[1] }
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	local a, b = Rules.count(state.cells, 1), Rules.count(state.cells, 2)
	return { winner = if a == b then 0 elseif a > b then 1 else 2, reason = "discs", score = { a, b } }
end

function Rules.view(state: State, _seat: number): any
	return {
		cells = table.clone(state.cells),
		turn = state.turn,
		last = state.last,
		passed = state.passed,
		done = state.done,
		score = { Rules.count(state.cells, 1), Rules.count(state.cells, 2) },
	}
end

return Rounds.wrap(Rules, { choices = { 1, 3 }, usual = 1 })
