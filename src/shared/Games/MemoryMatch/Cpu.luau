--!strict
-- Remembers a share of the cards that have been shown, and for a while only; the
-- level sets both. It reads a card's symbol only when it remembers seeing it.
local Rng = require("../../Rng")
local Rules = require("./Rules")

local Cpu = {}

-- share: how likely one sight of a card sticks. span: for how many flips.
local LEVELS: { [string]: { share: number, span: number } } = {
	easy = { share = 0.5, span = 9 },
	medium = { share = 0.65, span = 11 },
	hard = { share = 0.8, span = 16 },
}

local function remembers(state: Rules.State, cell: number, level: string): boolean
	local skill = LEVELS[level] or LEVELS.medium
	local shows = state.shows[cell]
	if shows == 0 or state.flips - state.when[cell] > skill.span then
		return false
	end
	-- The same answer however often it is asked, until the card is shown again.
	local rng = Rng.new(state.noise + cell * 7919 + shows * 104729)
	rng:float()
	return rng:float() < skill.share
end

function Cpu.next(state: Rules.State, _seat: number, level: string, rng: any, now: number): (number, any?)
	local first = state.up[1]
	local wait = rng:range(0.5, 1.1) + math.max(0, state.busyUntil - now)

	local open: { number } = {} -- face down, not remembered
	local all: { number } = {} -- face down
	local known: { [number]: number } = {} -- symbol -> a remembered card
	local pair: number? = nil
	for cell = 1, state.pairs * 2 do
		if state.owner[cell] ~= 0 or cell == first then
			continue
		end
		table.insert(all, cell)
		if remembers(state, cell, level) then
			local symbol = state.cards[cell]
			if first and symbol == state.cards[first] then
				return wait, { cell = cell }
			end
			pair = pair or known[symbol]
			known[symbol] = cell
		else
			table.insert(open, cell)
		end
	end
	if pair and not first then
		return wait, { cell = pair }
	end
	return wait, { cell = rng:pick(if #open > 0 then open else all) }
end

return Cpu
