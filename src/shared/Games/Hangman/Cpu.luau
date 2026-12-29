--!strict
-- Sees only its own view and the public word list. Sometimes it thinks of the
-- words that fit and picks the likeliest letter; otherwise it goes by the common
-- letters of English. Levels differ in how often, and in how fast they tap.
local Rounds = require("../../Rounds")
local Rules = require("./Rules")
local Words = require("../WordRescue/Words")

local Cpu = {}

local COMMON = "eaiortnslcudpmhgbfywkvxzjq"

local LEVELS: { [string]: { tap: number, wit: number } } = {
	easy = { tap = 2.6, wit = 0.1 },
	medium = { tap = 2.2, wit = 0.4 },
	hard = { tap = 1.8, wit = 0.85 },
}

local function likeliest(view: any): string?
	local tried = view.hit .. view.wrong
	local shape = "^" .. string.gsub(view.pattern, "_", "[^" .. tried .. "]") .. "$"
	if tried == "" then
		shape = "^" .. string.gsub(view.pattern, "_", "%%a") .. "$"
	end
	local counts: { [string]: number } = {}
	for _, entry in Words do
		if entry.hint == view.hint and string.find(entry.word, shape) then
			for letter in string.gmatch(entry.word, "%a") do
				if not string.find(tried, letter, 1, true) then
					counts[letter] = (counts[letter] or 0) + 1
				end
			end
		end
	end
	local best: string?, most = nil, 0
	for letter in string.gmatch(COMMON, ".") do
		if (counts[letter] or 0) > most then
			best, most = letter, counts[letter]
		end
	end
	return best
end

function Cpu.next(state: any, seat: number, level: string, rng: any, _now: number): (number, any?)
	local view = (Rules :: any).view(state, seat)
	if view.done or view.solved or view.left <= 0 then
		return 0.3, nil
	end
	local skill = LEVELS[level] or LEVELS.medium
	local letter: string? = if rng:chance(skill.wit) then likeliest(view) else nil
	if not letter then
		local open = {}
		for each in string.gmatch(COMMON, ".") do
			if not string.find(view.hit .. view.wrong, each, 1, true) then
				table.insert(open, each)
			end
		end
		letter = open[rng:int(1, math.min(#open, 4))]
	end
	return skill.tap * rng:range(0.75, 1.25), { letter = letter }
end

return (Rounds.cpu(Cpu) :: any) :: typeof(Cpu)
