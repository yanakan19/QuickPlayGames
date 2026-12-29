--!strict
-- Knows only its own hand and what has been said out loud. The better levels
-- remember what you asked for, and ask for it back.
local Types = require("../../Types")
local Rules = require("./Rules")

local Cpu = {}

local MEMORY = { easy = 0.15, medium = 0.6, hard = 1 }

function Cpu.next(
	state: Rules.State,
	seat: number,
	level: Types.Level,
	rng: any,
	_now: number
): (number, any?)
	if state.over or state.turn ~= seat then
		return 0.3, nil
	end
	local hand = state.hands[seat]
	local ranks = {}
	for _, card in hand do
		local rank = Rules.rank(card)
		if not table.find(ranks, rank) then
			table.insert(ranks, rank)
		end
	end
	table.sort(ranks)
	local wait = rng:range(0.8, 1.5)
	if #ranks == 0 then
		return wait, nil
	end
	local known = {}
	for _, rank in ranks do
		if table.find(state.known[3 - seat], rank) then
			table.insert(known, rank)
		end
	end
	if #known > 0 and rng:float() < MEMORY[level] then
		return wait, { rank = known[rng:int(1, #known)] }
	end
	if level == "easy" then
		return wait, { rank = ranks[rng:int(1, #ranks)] }
	end
	-- the rank held most of, not always the same one among equals
	rng:shuffle(ranks)
	local best, most = ranks[1], 0
	for _, rank in ranks do
		local n = Rules.holds(hand, rank)
		if n > most then
			best, most = rank, n
		end
	end
	return wait, { rank = best }
end

return Cpu
