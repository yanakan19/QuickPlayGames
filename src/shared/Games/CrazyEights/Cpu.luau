--!strict
-- Looks only at its own hand. Easy plays any card that fits; Medium keeps its
-- eights back; Hard also steers to the suit it holds most of and sheds high cards,
-- switching to its eights sooner when the player is nearly out.
local Rules = require("./Rules")

local Cpu = {}

local function most(hand: { number }, without: number): number
	local counts = { 0, 0, 0, 0 }
	for _, card in hand do
		if card ~= without and Rules.rank(card) ~= Rules.WILD then
			counts[Rules.suit(card)] += 1
		end
	end
	local best = 1
	for suit = 2, 4 do
		if counts[suit] > counts[best] then
			best = suit
		end
	end
	return best
end

function Cpu.next(state: Rules.State, seat: number, level: string, rng: any, _now: number): (number, any?)
	if Rules.turn(state) ~= seat then
		return 0.2, nil
	end
	local wait = rng:range(0.6, 1.1)
	local hand = state.hands[seat]
	local can = Rules.playable(hand, Rules.top(state), state.suit)
	if #can == 0 then
		return wait, { draw = true }
	end
	local card: number
	if level == "easy" then
		card = rng:pick(can)
	else
		local best = -math.huge
		for _, option in can do
			local rank, suit = Rules.rank(option), Rules.suit(option)
			local score = rng:float()
			if rank == Rules.WILD then
				local urgent = level == "hard" and #state.hands[3 - seat] <= 2
				score += if urgent then 100 else -100
			elseif level == "hard" then
				for _, other in hand do
					if other ~= option and Rules.suit(other) == suit then
						score += 4
					end
				end
				score += math.min(rank, 10) / 2
			end
			if score > best then
				best, card = score, option
			end
		end
	end
	local suit: number? = nil
	if Rules.rank(card) == Rules.WILD then
		suit = if level == "easy" then rng:int(1, 4) else most(hand, card)
	end
	return wait, { play = card, suit = suit }
end

return Cpu
