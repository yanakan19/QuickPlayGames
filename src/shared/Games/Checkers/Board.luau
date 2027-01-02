--!strict
-- The 8x8 board: a1 = 1, h8 = 64, played on the dark squares (a1 is dark).
-- 1 is a man and 2 a king of the side that moves up; -1 and -2 move down.
local Board = {}

export type Hop = { from: number, to: number, over: number? }
export type Turn = { hops: { Hop }, board: { number }, takes: boolean }

type Line = { step: number, jump: number? }
-- For each square the four diagonals: two upward first, then two downward.
local LINES: { { Line | false } } = {}
for square = 1, 64 do
	local file, rank = (square - 1) % 8, (square - 1) // 8
	local lines: { Line | false } = table.create(4, false)
	for i, d in { { -1, 1 }, { 1, 1 }, { -1, -1 }, { 1, -1 } } do
		local function at(far: number): number?
			local f, r = file + d[1] * far, rank + d[2] * far
			return if f >= 0 and f < 8 and r >= 0 and r < 8 then r * 8 + f + 1 else nil
		end
		local step = at(1)
		lines[i] = if step then { step = step, jump = at(2) } else false
	end
	LINES[square] = lines
end

function Board.name(square: number): string
	local file = (square - 1) % 8
	return string.sub("abcdefgh", file + 1, file + 1) .. tostring((square - 1) // 8 + 1)
end

function Board.start(): { number }
	local board = table.create(64, 0)
	for square = 1, 64 do
		local file, rank = (square - 1) % 8, (square - 1) // 8
		if (file + rank) % 2 == 0 then
			board[square] = if rank < 3 then 1 elseif rank > 4 then -1 else 0
		end
	end
	return board
end

local function dirs(piece: number): (number, number)
	if piece == 1 then
		return 1, 2
	elseif piece == -1 then
		return 3, 4
	end
	return 1, 4
end

local function jumps(board: { number }, from: number, out: { Hop })
	local piece = board[from]
	local first, last = dirs(piece)
	for i = first, last do
		local line = LINES[from][i]
		if line and line.jump and board[line.step] * piece < 0 and board[line.jump] == 0 then
			table.insert(out, { from = from, to = line.jump, over = line.step })
		end
	end
end

-- The single steps or jumps `side` (1 or -1) may make now. `chain` is the square
-- of a piece in the middle of a run of jumps, else 0. Jumping is compulsory.
function Board.hops(board: { number }, side: number, chain: number): { Hop }
	local out: { Hop } = {}
	if chain > 0 then
		jumps(board, chain, out)
		return out
	end
	for from = 1, 64 do
		if board[from] * side > 0 then
			jumps(board, from, out)
		end
	end
	if #out > 0 then
		return out
	end
	for from = 1, 64 do
		local piece = board[from]
		if piece * side > 0 then
			local first, last = dirs(piece)
			for i = first, last do
				local line = LINES[from][i]
				if line and board[line.step] == 0 then
					table.insert(out, { from = from, to = line.step })
				end
			end
		end
	end
	return out
end

-- Makes a legal hop. Returns whether it crowned, and whether the same piece
-- must jump again (never right after being crowned).
function Board.make(board: { number }, hop: Hop): (boolean, boolean)
	local piece = board[hop.from]
	board[hop.from] = 0
	local far = if piece > 0 then hop.to > 56 else hop.to <= 8
	local crowned = math.abs(piece) == 1 and far
	board[hop.to] = if crowned then piece * 2 else piece
	if not hop.over then
		return crowned, false
	end
	board[hop.over] = 0
	if crowned then
		return true, false
	end
	local more: { Hop } = {}
	jumps(board, hop.to, more)
	return false, #more > 0
end

-- Every whole turn open to `side`, a run of jumps counting as one.
function Board.turns(board: { number }, side: number, chain: number): { Turn }
	local out: { Turn } = {}
	local function follow(from: { number }, hops: { Hop }, done: { Hop })
		for _, hop in hops do
			local after = table.clone(from)
			local _, again = Board.make(after, hop)
			local path = table.clone(done)
			table.insert(path, hop)
			if again then
				follow(after, Board.hops(after, side, hop.to), path)
			else
				table.insert(out, { hops = path, board = after, takes = hop.over ~= nil })
			end
		end
	end
	follow(board, Board.hops(board, side, chain), {})
	return out
end

function Board.key(board: { number }, side: number): string
	local parts = table.create(33, "")
	local n = 0
	for square = 1, 64 do
		local file, rank = (square - 1) % 8, (square - 1) // 8
		if (file + rank) % 2 == 0 then
			n += 1
			parts[n] = string.char(67 + board[square])
		end
	end
	parts[33] = if side > 0 then "+" else "-"
	return table.concat(parts)
end

return Board
