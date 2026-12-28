--!strict
-- Joins pieces that are still unused into a word and slides them to a clear row or
-- column, one piece at a time. It works from the pieces on the grid only, never from
-- the crossword they were cut from. Stronger levels are quicker and use more pieces.
local Breathe = require("../../Breathe")
local Rounds = require("../../Rounds")
local Types = require("../../Types")
local Board = require("./Board")
local Rules = require("./Rules")

local Cpu = {}

-- pace: seconds of thought per word. most: pieces in one word.
local LEVELS: { [string]: { pace: number, most: number } } = {
	easy = { pace = 34, most = 2 },
	medium = { pace = 22, most = 2 },
	hard = { pace = 9, most = 3 },
}

type Move = { piece: number, col: number, row: number }
-- What it is in the middle of doing, per game and seat.
local plans: { [any]: { [number]: { Move } } } = setmetatable({}, { __mode = "k" }) :: any

local COLS, ROWS = Board.COLS, Board.ROWS

type Set = { [number]: boolean }

-- The cells of a stretch and every cell beside it.
local function around(piece: Board.Piece, spot: Board.Spot, length: number, out: Set)
	for i = 0, length - 1 do
		local col = spot[1] + (if piece.down then 0 else i)
		local row = spot[2] + (if piece.down then i else 0)
		for _, step in { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local x, y = col + step[1], row + step[2]
			if x >= 1 and x <= COLS and y >= 1 and y <= ROWS then
				out[(y - 1) * COLS + x] = true
			end
		end
	end
end

-- Somewhere to put a piece that is in the way: off `keep`, touching nothing if it can.
local function park(pieces: { Board.Piece }, at: { Board.Spot }, p: number, keep: Set): Board.Spot?
	local piece = pieces[p]
	local owner = Board.owners(pieces, at, p)
	for _, apart in { true, false } do
		for row = ROWS, 1, -1 do
			for col = 1, COLS do
				if Board.fits(pieces, at, p, col, row) then
					local near: Set = {}
					around(piece, { col, row }, #piece.text, near)
					local clear = true
					for i = 1, #piece.text do
						clear = clear and not keep[Board.cell(piece, { col, row }, i)]
					end
					if apart then
						for cell in near do
							clear = clear and owner[cell] == nil
						end
					end
					if clear then
						return { col, row }
					end
				end
			end
		end
	end
	return nil
end

-- The moves that spell `chosen` in a row (or column) clear of the finished words.
local function lay(
	state: Rules.State,
	seat: number,
	chosen: { number },
	length: number,
	fixed: Set
): { Move }?
	local pieces = state.pieces
	local first = pieces[chosen[1]]
	local down = first.down
	for row = 1, ROWS - (if down then length - 1 else 0) do
		for col = 1, COLS - (if down then 0 else length - 1) do
			local keep: Set = {}
			around(first, { col, row }, length, keep)
			local owner = Board.owners(pieces, state.at[seat])
			local clear = true
			for cell in keep do
				clear = clear and not (owner[cell] and fixed[owner[cell]])
			end
			if clear then
				local at = table.clone(state.at[seat])
				local moves: { Move } = {}
				local function move(p: number, spot: Board.Spot)
					at[p] = spot
					table.insert(moves, { piece = p, col = spot[1], row = spot[2] })
				end
				for p, piece in pieces do
					local inWay = false
					for i = 1, #piece.text do
						inWay = inWay or keep[Board.cell(piece, at[p], i)] == true
					end
					if inWay then
						local spot = park(pieces, at, p, keep)
						if not spot then
							return nil
						end
						move(p, spot)
					end
				end
				local along = 0
				for _, p in chosen do
					move(p, { col + (if down then 0 else along), row + (if down then along else 0) })
					along += #pieces[p].text
				end
				return moves
			end
		end
	end
	return nil
end

local function plan(state: Rules.State, seat: number, most: number, rng: any): { Move }
	local at = state.at[seat]
	local _, _, good = Board.score(state.pieces, at)
	local fixed: Set = {} -- pieces already in a word
	local idle: { number } = {}
	for p, piece in state.pieces do
		if good[Board.cell(piece, at[p], 1)] then
			fixed[p] = true
		else
			table.insert(idle, p)
		end
	end

	local found: { { pieces: { number }, length: number, worth: number } } = {}
	local chosen: { number } = {}
	local function grow(text: string, down: boolean)
		if #chosen >= 2 and Board.isWord(text) then
			-- Longer words are picked far more often.
			table.insert(
				found,
				{ pieces = table.clone(chosen), length = #text, worth = Board.points(text) ^ 2 }
			)
		end
		if #chosen == most then
			return
		end
		for _, p in idle do
			local piece = state.pieces[p]
			local longest = if piece.down then ROWS else COLS
			if piece.down == down and not table.find(chosen, p) and #text + #piece.text <= longest then
				table.insert(chosen, p)
				grow(text .. piece.text, down)
				table.remove(chosen)
			end
		end
	end
	grow("", false)
	Breathe()
	grow("", true)

	while #found > 0 do
		local total = 0
		for _, each in found do
			total += each.worth
		end
		local roll, pick = rng:float() * total, #found
		for i, each in found do
			roll -= each.worth
			if roll < 0 then
				pick = i
				break
			end
		end
		local word = table.remove(found, pick) :: any
		local moves = lay(state, seat, word.pieces, word.length, fixed)
		if moves then
			return moves
		end
		Breathe()
	end
	return {}
end

function Cpu.next(
	state: Rules.State,
	seat: number,
	level: Types.Level,
	rng: any,
	_now: number
): (number, any?)
	local skill = LEVELS[level]
	local mine = plans[state.pieces]
	if not mine then
		mine = {}
		plans[state.pieces] = mine
	end
	local queue = mine[seat]
	if queue and queue[1] then
		local move = table.remove(queue, 1) :: Move
		if Board.fits(state.pieces, state.at[seat], move.piece, move.col, move.row) then
			return 1.2, move
		end
	end
	mine[seat] = plan(state, seat, skill.most, rng)
	-- Thinking time is for a new word; the pieces then follow one a second.
	return skill.pace * rng:range(0.6, 1.4), table.remove(mine[seat], 1)
end

return Rounds.cpu(Cpu)
