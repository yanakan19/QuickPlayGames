--!strict
-- Answers from the everyday word lists only, so it never plays an obscure word.
-- Easy often gets stuck and likes short words; Hard rarely does, and ends on
-- letters that are awkward to follow.
local Answers = require("../WordGuess/Answers")
local Dictionary = require("../../Words/Dictionary")
local Words = require("../WordRescue/Words")
local Rules = require("./Rules")

local Cpu = {}

local HARD_ENDS: { [string]: number } = { x = 9, y = 5, k = 5, f = 4, g = 3, h = 3, w = 3 }

local LEVELS: { [string]: { stuck: number, wait: number } } = {
	easy = { stuck = 0.14, wait = 4 },
	medium = { stuck = 0.06, wait = 3 },
	hard = { stuck = 0.015, wait = 2.2 },
}

local common: { [string]: { string } }? = nil

local function byLetter(): { [string]: { string } }
	if common then
		return common
	end
	local made: { [string]: { string } } = {}
	local seen: { [string]: boolean } = {}
	local function add(word: string)
		if not seen[word] and Dictionary.has(word) then
			seen[word] = true
			local letter = string.sub(word, 1, 1)
			made[letter] = made[letter] or {}
			table.insert(made[letter], word)
		end
	end
	for _, entry in Words do
		add(entry.word)
	end
	for _, word in Answers do
		add(word)
	end
	common = made
	return made
end

function Cpu.next(state: Rules.State, seat: number, level: string, rng: any, _now: number): (number, any?)
	if Rules.turn(state) ~= seat then
		return 0.2, nil
	end
	local skill = LEVELS[level] or LEVELS.medium
	local wait = skill.wait * rng:range(0.6, 1.3)
	local can = {}
	for _, word in byLetter()[state.letter] or {} do
		if Rules.refusal(word, state.letter, #state.words, state.used) == nil then
			table.insert(can, word)
		end
	end
	if #can == 0 or (#state.words > 4 and rng:chance(skill.stuck)) then
		return wait + 1, { pass = true }
	end
	local word: string = rng:pick(can)
	if level == "hard" then
		for _ = 1, 8 do
			local other: string = rng:pick(can)
			if (HARD_ENDS[string.sub(other, -1)] or 0) > (HARD_ENDS[string.sub(word, -1)] or 0) then
				word = other
			end
		end
	end
	return wait, { word = word }
end

return Cpu
