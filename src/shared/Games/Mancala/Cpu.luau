--!strict
--!native
-- easy and medium mostly play the obvious move (go again, capture) and sometimes
-- look ahead; hard searches several turns deep and rarely slips.
local Rounds = require("../../Rounds")
local Breathe = require("../../Breathe")
local Rules = require("./Rules")

local Cpu = {}

-- How often each level plays the searched move, and how far it searches.
local LEVELS: { [string]: { depth: number, smart: number, obvious: number } } = {
	easy = { depth = 2, smart = 0.18, obvious = 0.6 },
	medium = { depth = 3, smart = 0.45, obvious = 0.9 },
	hard = { depth = 5, smart = 0.6, obvious = 1 },
}
local NODE_BUDGET = 12000
local NODES_PER_FRAME = 600

local function open(pits: { number }, seat: number): { number }
	local list = {}
	for pit = 1, Rules.PITS do
		if pits[Rules.index(seat, pit)] > 0 then
			table.insert(list, pit)
		end
	end
	return list
end

-- The move anyone spots: finish in the store (nearest first), else the biggest
-- capture, else any.
local function obvious(pits: { number }, seat: number, rng: any): number
	local moves = open(pits, seat)
	for i = #moves, 1, -1 do
		local pit = moves[i]
		if pits[Rules.index(seat, pit)] == 7 - pit then
			return pit
		end
	end
	local best, choice = 0, nil :: number?
	for _, pit in moves do
		local move = Rules.sow(table.clone(pits), seat, pit)
		if move.captured and move.captured.count > best then
			best, choice = move.captured.count, pit
		end
	end
	return choice or rng:pick(moves)
end

local nodes = 0

-- Value for `seat`, who is to move. Going again keeps the same side searching.
local function search(pits: { number }, seat: number, depth: number, alpha: number, beta: number): number
	local mine, theirs = pits[Rules.store(seat)], pits[Rules.store(3 - seat)]
	if depth <= 0 or nodes > NODE_BUDGET then
		local own = 0
		local base = (seat - 1) * 7
		for i = base + 1, base + Rules.PITS do
			own += pits[i]
		end
		return mine - theirs + own * 0.1
	end
	nodes += 1
	if nodes % NODES_PER_FRAME == 0 then
		Breathe()
	end
	local best = -math.huge
	-- Nearest the store first: those most often give another go.
	for pit = Rules.PITS, 1, -1 do
		if pits[Rules.index(seat, pit)] > 0 then
			local after = table.clone(pits)
			local move = Rules.sow(after, seat, pit)
			local value: number
			if move.over then
				local diff = after[Rules.store(seat)] - after[Rules.store(3 - seat)]
				value = diff + (if diff > 0 then 100 elseif diff < 0 then -100 else 0)
			elseif move.again then
				value = search(after, seat, depth - 1, alpha, beta)
			else
				value = -search(after, 3 - seat, depth - 1, -beta, -alpha)
			end
			if value > best then
				best = value
				alpha = math.max(alpha, value)
				if alpha >= beta then
					break
				end
			end
		end
	end
	return best
end

local function deepest(pits: { number }, seat: number, depth: number, rng: any): number
	local best, choices = -math.huge, {}
	for _, pit in open(pits, seat) do
		nodes = 0
		local after = table.clone(pits)
		local move = Rules.sow(after, seat, pit)
		local value: number
		if move.over then
			local diff = after[Rules.store(seat)] - after[Rules.store(3 - seat)]
			value = diff + (if diff > 0 then 100 elseif diff < 0 then -100 else 0)
		elseif move.again then
			value = search(after, seat, depth - 1, -math.huge, math.huge)
		else
			value = -search(after, 3 - seat, depth - 1, -math.huge, math.huge)
		end
		if value > best then
			best, choices = value, { pit }
		elseif value == best then
			table.insert(choices, pit)
		end
	end
	return rng:pick(choices)
end

function Cpu.next(state: Rules.State, seat: number, level: string, rng: any, _now: number): (number, any?)
	if state.done or state.turn ~= seat then
		return 0.3, nil
	end
	local how = LEVELS[level] or LEVELS.medium
	local pits = state.pits
	local wait = rng:range(0.5, 1.1)
	local roll = rng:range(0, 1)
	local pit: number
	if roll < how.smart then
		pit = deepest(pits, seat, how.depth, rng)
	elseif roll < how.obvious then
		pit = obvious(pits, seat, rng)
	else
		pit = rng:pick(open(pits, seat))
	end
	return wait, { pit = pit }
end

return Rounds.cpu(Cpu)
