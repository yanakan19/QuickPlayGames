--!strict
-- easy: the biggest grab, often a random square. medium: judges each square by
-- where it is. hard: looks ahead, with corners and freedom to move counting, and
-- plays the last few squares out. The whole board is public.
local Rounds = require("../../Rounds")
local Breathe = require("../../Breathe")
local Rules = require("./Rules")

local Cpu = {}

local DEPTH = 3
local ENDGAME = 7 -- empty squares left at which the game is played out

-- Chances of a careless move at each level, set against the player in the spec.
local CARELESS = { easy = 0.3, medium = 0.28, hard = 0.65 }

local QUARTER = {
	{ 100, -20, 10, 5 },
	{ -20, -40, -2, -2 },
	{ 10, -2, 2, 1 },
	{ 5, -2, 1, 1 },
}
local WEIGHT: { number } = {}
local CORNER: { number } = {} -- the nearest corner of each cell
for cell = 1, 64 do
	local x, y = (cell - 1) % 8, (cell - 1) // 8
	WEIGHT[cell] = QUARTER[math.min(y, 7 - y) + 1][math.min(x, 7 - x) + 1]
	CORNER[cell] = (if y < 4 then 0 else 56) + (if x < 4 then 1 else 8)
end
Cpu.WEIGHT = WEIGHT

-- What a square is worth: the squares round a corner only hurt while it is empty.
local function worth(cells: { number }, cell: number): number
	local weight = WEIGHT[cell]
	if weight < 0 and cells[CORNER[cell]] ~= 0 then
		return 2
	end
	return weight
end
Cpu.worth = worth

local function evaluate(cells: { number }, me: number): number
	local score = 0
	for cell = 1, 64 do
		local who = cells[cell]
		if who ~= 0 then
			score += if who == me then worth(cells, cell) else -worth(cells, cell)
		end
	end
	return score + 8 * (#Rules.moves(cells, me) - #Rules.moves(cells, 3 - me))
end

local nodes = 0

-- Best value for `seat` to move, looking `depth` moves on. Changes `cells` and
-- puts them back.
local function search(cells: { number }, seat: number, depth: number, alpha: number, beta: number): number
	nodes += 1
	if nodes % 60 == 0 then
		Breathe()
	end
	if depth == 0 then
		return evaluate(cells, seat)
	end
	local moves = Rules.moves(cells, seat)
	if #moves == 0 then
		if #Rules.moves(cells, 3 - seat) == 0 then
			return 1000 * (Rules.count(cells, seat) - Rules.count(cells, 3 - seat))
		end
		return -search(cells, 3 - seat, depth - 1, -beta, -alpha)
	end
	for _, cell in moves do
		local flips = Rules.flips(cells, cell, seat)
		cells[cell] = seat
		for _, other in flips do
			cells[other] = seat
		end
		local score = -search(cells, 3 - seat, depth - 1, -beta, -alpha)
		cells[cell] = 0
		for _, other in flips do
			cells[other] = 3 - seat
		end
		if score > alpha then
			alpha = score
			if alpha >= beta then
				break
			end
		end
	end
	return alpha
end

function Cpu.next(state: Rules.State, seat: number, level: string, rng: any, _now: number): (number, any?)
	-- Long enough for the discs of the last move to finish turning.
	local wait = rng:range(0.9, 1.4)
	local cells = table.clone(state.cells)
	local moves = Rules.moves(cells, seat)
	if #moves == 0 then
		return wait, nil
	end
	local careless = rng:chance(CARELESS[level] or CARELESS.medium)
	if careless and level ~= "hard" then
		return wait, { cell = rng:pick(moves) }
	end

	local empty = Rules.count(cells, 0)
	local best, choices = -math.huge, {}
	for _, cell in moves do
		local score: number
		if level == "hard" and not careless then
			local flips = Rules.flips(cells, cell, seat)
			cells[cell] = seat
			for _, other in flips do
				cells[other] = seat
			end
			local depth = if empty <= ENDGAME then empty else DEPTH - 1
			score = -search(cells, 3 - seat, depth, -math.huge, math.huge)
			cells[cell] = 0
			for _, other in flips do
				cells[other] = 3 - seat
			end
			Breathe()
		elseif level == "easy" then
			score = #Rules.flips(cells, cell, seat)
		else
			score = worth(cells, cell) + #Rules.flips(cells, cell, seat)
		end
		if score > best then
			best, choices = score, { cell }
		elseif score == best then
			table.insert(choices, cell)
		end
	end
	return wait, { cell = rng:pick(choices) }
end

return Rounds.cpu(Cpu)
