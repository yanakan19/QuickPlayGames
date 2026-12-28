--!strict
-- The field, and a solver that sees only what a player sees. A field is kept
-- only if it can be cleared from the opening without a single guess.
local Breathe = require("../../Breathe")
local Rng = require("../../Rng")

local Board = {}

Board.COLS = 9
Board.MINES = { [9] = 10, [12] = 18, [15] = 28 } :: { [number]: number } -- by rows

-- What a player sees in a square. 0 to 8 are open squares.
Board.HIDDEN = -1
Board.MINE = 9

local NEAR: { [number]: { { number } } } = {}

-- The squares touching each square, for a field of this many rows.
function Board.near(rows: number): { { number } }
	local known = NEAR[rows]
	if known then
		return known
	end
	local out = {}
	for i = 1, Board.COLS * rows do
		local x, y = (i - 1) % Board.COLS, (i - 1) // Board.COLS
		local list = {}
		for dy = -1, 1 do
			for dx = -1, 1 do
				local a, b = x + dx, y + dy
				if (dx ~= 0 or dy ~= 0) and a >= 0 and a < Board.COLS and b >= 0 and b < rows then
					table.insert(list, b * Board.COLS + a + 1)
				end
			end
		end
		out[i] = list
	end
	NEAR[rows] = out
	return out
end

-- Opens a safe square into `seen`, spreading over empty ground. Returns what it opened.
function Board.open(mines: { boolean }, rows: number, seen: { number }, from: number): { number }
	local near = Board.near(rows)
	local opened = {}
	local queue = { from }
	while #queue > 0 do
		local i = table.remove(queue) :: number
		if seen[i] == Board.HIDDEN then
			local count = 0
			for _, j in near[i] do
				count += if mines[j] then 1 else 0
			end
			seen[i] = count
			table.insert(opened, i)
			if count == 0 then
				for _, j in near[i] do
					table.insert(queue, j)
				end
			end
		end
	end
	return opened
end

type Clue = { cells: { number }, has: { [number]: boolean }, need: number }

-- One round of reasoning: squares that must be safe, and squares that must be
-- mines. `marked` holds mines already worked out.
function Board.deduce(seen: { number }, rows: number, marked: { [number]: boolean }): ({ number }, { number })
	local near = Board.near(rows)
	local safe: { [number]: boolean }, mined: { [number]: boolean } = {}, {}
	local clues: { Clue } = {}
	local unknown, found = {}, 0
	for i, value in seen do
		if value == Board.MINE or marked[i] then
			found += 1
		elseif value == Board.HIDDEN then
			table.insert(unknown, i)
		else
			local cells, has, need = {}, {}, value
			for _, j in near[i] do
				if seen[j] == Board.MINE or marked[j] then
					need -= 1
				elseif seen[j] == Board.HIDDEN then
					table.insert(cells, j)
					has[j] = true
				end
			end
			if #cells > 0 then
				table.insert(clues, { cells = cells, has = has, need = need })
			end
		end
	end
	local function all(cells: { number }, into: { [number]: boolean })
		for _, j in cells do
			into[j] = true
		end
	end
	for _, clue in clues do
		if clue.need == 0 then
			all(clue.cells, safe)
		elseif clue.need == #clue.cells then
			all(clue.cells, mined)
		end
	end
	-- Two numbers that share squares: if one needs as many more mines as it has
	-- squares of its own, those are all mines and the other's own are safe.
	if next(safe) == nil and next(mined) == nil then
		for _, a in clues do
			for _, b in clues do
				if a ~= b then
					local own = {}
					for _, j in a.cells do
						if not b.has[j] then
							table.insert(own, j)
						end
					end
					if #own < #a.cells and a.need - b.need == #own then
						all(own, mined)
						for _, j in b.cells do
							if not a.has[j] then
								safe[j] = true
							end
						end
					end
				end
			end
		end
	end
	-- Counting the mines that are left.
	local left = (Board.MINES[rows] or 0) - found
	if next(safe) == nil and next(mined) == nil then
		if left == 0 then
			all(unknown, safe)
		elseif left == #unknown then
			all(unknown, mined)
		end
	end
	local a, b = {}, {}
	for _, j in unknown do
		if safe[j] then
			table.insert(a, j)
		elseif mined[j] then
			table.insert(b, j)
		end
	end
	return a, b
end

-- Whether reasoning alone clears the field from what is already open.
function Board.solvable(mines: { boolean }, rows: number, start: { number }): boolean
	local seen = table.clone(start)
	local marked: { [number]: boolean } = {}
	local left = Board.COLS * rows - Board.MINES[rows]
	for _, value in seen do
		left -= if value ~= Board.HIDDEN then 1 else 0
	end
	while left > 0 do
		local safe, mined = Board.deduce(seen, rows, marked)
		if #safe == 0 and #mined == 0 then
			return false
		end
		for _, i in mined do
			marked[i] = true
		end
		for _, i in safe do
			left -= #Board.open(mines, rows, seen, i)
		end
	end
	return true
end

-- The mines, and what both players see at the start. The third result is how
-- many fields were thrown away.
function Board.generate(seed: number, rows: number): ({ boolean }, { number }, number)
	local rng = Rng.new(seed)
	local size = Board.COLS * rows
	local near = Board.near(rows)
	local thrown = 0
	while true do
		-- The opening is somewhere round the middle.
		local x, y = rng:int(2, Board.COLS - 3), rng:int(2, rows - 3)
		local start = y * Board.COLS + x + 1
		local kept: { [number]: boolean } = { [start] = true }
		for _, j in near[start] do
			kept[j] = true
		end
		local places = {}
		for i = 1, size do
			if not kept[i] then
				table.insert(places, i)
			end
		end
		rng:shuffle(places)
		local mines = table.create(size, false)
		for n = 1, Board.MINES[rows] do
			mines[places[n]] = true
		end
		local seen = table.create(size, Board.HIDDEN)
		local opened = #Board.open(mines, rows, seen, start)
		-- Not so big an opening that little is left to race for.
		if opened <= (size - Board.MINES[rows]) * 0.4 and Board.solvable(mines, rows, seen) then
			return mines, seen, thrown
		end
		thrown += 1
		if thrown % 8 == 0 then
			Breathe()
		end
	end
end

return Board
