--!strict
-- The grid, the pieces and what a layout on it is worth. Pieces are cut from a small
-- crossword of everyday words, so a high-scoring layout always exists.
local Rng = require("../../Rng")
local Dictionary = require("../../Words/Dictionary")
local Unspellable = require("../../Words/Unspellable")
local Common = require("../Anagrams/Common")

export type Piece = { text: string, down: boolean } -- 2 or 3 letters, never turned
export type Spot = { number } -- { column, row } of the first letter, from 1
export type Word = { word: string, points: number }
export type Deal = { pieces: { Piece }, start: { Spot }, solution: { Spot } }

local Board = {}

Board.COLS = 8
Board.ROWS = 8
local COLS, ROWS = Board.COLS, Board.ROWS

local POINTS = { [3] = 300, [4] = 600, [5] = 1200, [6] = 2000, [7] = 3200, [8] = 5000 }
-- Two letters only ever come from one piece: they score nothing but spoil nothing.
local TWO: { [string]: boolean } = {}
for word in
	string.gmatch(
		"am an as at be by do go ha he hi if in is it me my no of oh on or ox so to up us we",
		"%a+"
	)
do
	TWO[word :: string] = true
end

local function rude(word: string): boolean
	local code = 0
	for i = 1, #word do
		code = code * 27 + string.byte(word, i) - 96
	end
	return Unspellable[code] == true
end

function Board.isWord(word: string): boolean
	if #word == 2 then
		return TWO[word] == true
	end
	return not rude(word) and Dictionary.has(word)
end

function Board.points(word: string): number
	return POINTS[#word] or 0
end

-- The cell of a piece's i-th letter, counted row by row from 1.
function Board.cell(piece: Piece, spot: Spot, i: number): number
	local col = spot[1] + (if piece.down then 0 else i - 1)
	local row = spot[2] + (if piece.down then i - 1 else 0)
	return (row - 1) * COLS + col
end

-- Which piece is on each cell, leaving out piece `without`.
function Board.owners(pieces: { Piece }, at: { Spot }, without: number?): { [number]: number }
	local owner: { [number]: number } = {}
	for p, piece in pieces do
		if p ~= without then
			for i = 1, #piece.text do
				owner[Board.cell(piece, at[p], i)] = p
			end
		end
	end
	return owner
end

-- Is this on the grid and clear of every other piece?
function Board.fits(pieces: { Piece }, at: { Spot }, p: number, col: number, row: number): boolean
	local piece = pieces[p]
	local length = #piece.text
	local wide = if piece.down then 1 else length
	local tall = if piece.down then length else 1
	if col < 1 or row < 1 or col + wide - 1 > COLS or row + tall - 1 > ROWS then
		return false
	end
	local owner = Board.owners(pieces, at, p)
	for i = 1, length do
		if owner[Board.cell(piece, { col, row }, i)] then
			return false
		end
	end
	return true
end

-- What a layout is worth. A line of letters scores when it is a word, joins two or
-- more pieces, and no line crossing it is a non-word. `good` and `wrong` are cells.
function Board.score(
	pieces: { Piece },
	at: { Spot }
): (number, { Word }, { [number]: boolean }, { [number]: boolean })
	local owner = Board.owners(pieces, at)
	local letter: { [number]: string } = {}
	for p, piece in pieces do
		for i = 1, #piece.text do
			letter[Board.cell(piece, at[p], i)] = string.sub(piece.text, i, i)
		end
	end

	type Line = { word: string, cells: { number }, joined: boolean, ok: boolean }
	local lines: { Line } = {}
	local function scan(count: number, length: number, step: number, first: (number) -> number)
		for n = 1, count do
			local cells: { number } = {}
			for k = 0, length do
				local cell = first(n) + k * step
				if k < length and letter[cell] then
					table.insert(cells, cell)
				else
					if #cells >= 2 then
						local word, joined = "", false
						for _, each in cells do
							word ..= letter[each]
							joined = joined or owner[each] ~= owner[cells[1]]
						end
						table.insert(
							lines,
							{ word = word, cells = cells, joined = joined, ok = Board.isWord(word) }
						)
					end
					cells = {}
				end
			end
		end
	end
	scan(ROWS, COLS, 1, function(row)
		return (row - 1) * COLS + 1
	end)
	scan(COLS, ROWS, COLS, function(col)
		return col
	end)

	local broken: { [number]: boolean } = {}
	local joined: { [number]: boolean } = {}
	for _, line in lines do
		for _, cell in line.cells do
			broken[cell] = broken[cell] or not line.ok
			joined[cell] = joined[cell] or line.joined
		end
	end

	local total = 0
	local words: { Word } = {}
	local good: { [number]: boolean } = {}
	local wrong: { [number]: boolean } = {}
	for _, line in lines do
		if not line.ok then
			-- A lone unused piece is not a mistake; one in another word's way is.
			local matters = line.joined
			for _, cell in line.cells do
				matters = matters or joined[cell]
			end
			if matters then
				for _, cell in line.cells do
					wrong[cell] = true
				end
			end
		elseif line.joined then
			local clean = true
			for _, cell in line.cells do
				clean = clean and not broken[cell]
			end
			if clean then
				local points = Board.points(line.word)
				total += points
				table.insert(words, { word = line.word, points = points })
				for _, cell in line.cells do
					good[cell] = true
				end
			end
		end
	end
	return total, words, good, wrong
end

-- Dealing -------------------------------------------------------------------

local function usable(text: string): boolean
	return not rude(text)
end

local sources: { string } = {}
for word in string.gmatch(Common, "%a+") do
	local text = word :: string
	if #text >= 4 and #text <= 6 and Board.isWord(text) then
		table.insert(sources, text)
	end
end

local longer: { string } = {}
for _, word in sources do
	if #word >= 5 then
		table.insert(longer, word)
	end
end

-- Letter positions where `across` and `down` share a letter, `down` at a row in `rows`.
local function crossings(across: string, down: string, rows: (number) -> boolean): { { number } }
	local out: { { number } } = {}
	for k = 1, #down do
		if rows(k) then
			for i = 1, #across do
				if string.byte(across, i) == string.byte(down, k) then
					table.insert(out, { i, k })
				end
			end
		end
	end
	return out
end

-- A stretch of 2 to 6 letters as pieces of 2 or 3.
local function cut(length: number, rng: Rng.Rng): { number }
	if length == 4 then
		return { 2, 2 }
	elseif length == 5 then
		return if rng:chance(0.5) then { 2, 3 } else { 3, 2 }
	elseif length == 6 then
		return { 3, 3 }
	end
	return { length }
end

local function cross(rng: Rng.Rng): ({ Piece }?, { Spot }, { string })
	local down = rng:pick(longer)
	local top, bottom, extra = rng:pick(sources), rng:pick(sources), rng:pick(sources)
	local used = { down, top, bottom, extra }
	for i = 1, #used do
		if table.find(used, used[i]) ~= i then
			return nil, {}, {}
		end
	end
	-- The top word sits on the down word's first letter or leaves two or more above it.
	local first = crossings(top, down, function(k)
		return k == 1 or (k >= 3 and k <= #down - 3)
	end)
	if #first == 0 then
		return nil, {}, {}
	end
	local one = rng:pick(first)
	local second = crossings(bottom, down, function(k)
		return k - one[2] >= 3 and #down - k ~= 1
	end)
	if #second == 0 then
		return nil, {}, {}
	end
	local two = rng:pick(second)

	local low = math.min(1 - one[1], 1 - two[1])
	local high = math.max(#top - one[1], #bottom - two[1])
	if high - low + 1 > COLS then
		return nil, {}, {}
	end
	local column = rng:int(1 - low, COLS - high)

	local pieces: { Piece } = {}
	local spots: { Spot } = {}
	local fine = true
	local function add(word: string, from: number, length: number, isDown: boolean, col: number, row: number)
		local text = string.sub(word, from, from + length - 1)
		fine = fine and usable(text)
		table.insert(pieces, { text = text, down = isDown })
		table.insert(spots, { col, row })
	end
	local function lay(word: string, col: number, row: number)
		local from = 0
		for _, length in cut(#word, rng) do
			add(word, from + 1, length, false, col + from, row)
			from += length
		end
	end
	lay(top, column + 1 - one[1], one[2])
	lay(bottom, column + 1 - two[1], two[2])
	-- What is left of the down word above, between and below the two crossings.
	for _, stretch in { { 1, one[2] - 1 }, { one[2] + 1, two[2] - 1 }, { two[2] + 1, #down } } do
		local from = stretch[1]
		if stretch[2] >= from then
			for _, length in cut(stretch[2] - from + 1, rng) do
				add(down, from, length, true, column, from)
				from += length
			end
		end
	end
	lay(extra, rng:int(1, COLS - #extra + 1), ROWS)
	return if fine then pieces else nil, spots, used
end

-- Scattered so that no two pieces touch side by side.
local function scatter(pieces: { Piece }, rng: Rng.Rng): { Spot }?
	local taken: { [number]: boolean } = {}
	local at: { Spot } = {}
	for p, piece in pieces do
		local length = #piece.text
		local placed = false
		for _ = 1, 60 do
			local col = rng:int(1, COLS - (if piece.down then 0 else length - 1))
			local row = rng:int(1, ROWS - (if piece.down then length - 1 else 0))
			local clear = true
			for i = 1, length do
				clear = clear and not taken[Board.cell(piece, { col, row }, i)]
			end
			if clear then
				at[p] = { col, row }
				for i = 1, length do
					local cell = Board.cell(piece, at[p], i)
					local x = (cell - 1) % COLS
					taken[cell] = true
					taken[cell - COLS] = true
					taken[cell + COLS] = true
					if x > 0 then
						taken[cell - 1] = true
					end
					if x < COLS - 1 then
						taken[cell + 1] = true
					end
				end
				placed = true
				break
			end
		end
		if not placed then
			return nil
		end
	end
	return at
end

function Board.generate(rng: Rng.Rng): Deal
	while true do
		local pieces, solution = cross(rng)
		if pieces then
			-- Mixed up, so the order of the list says nothing about the answer.
			local order: { number } = {}
			for i = 1, #pieces do
				order[i] = i
			end
			rng:shuffle(order)
			local mixed, spots = {}, {}
			for i, from in order do
				mixed[i], spots[i] = pieces[from], solution[from]
			end
			for _ = 1, 20 do
				local start = scatter(mixed, rng)
				if start then
					return { pieces = mixed, start = start, solution = spots }
				end
			end
		end
	end
end

return Board
