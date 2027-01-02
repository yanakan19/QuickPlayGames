--!strict
-- Sees only what a player sees (its own view) and the public word list.
-- Sometimes it thinks of the words that would fit and picks the likeliest letter;
-- otherwise it goes by the common letters of English. Levels differ in how often
-- it does which, and in how fast it taps.
local Rounds = require("../../Rounds")
local Types = require("../../Types")
local Rules = require("./Rules")
local Words = require("./Words")

local Cpu = {}

local COMMON = "eaiortnslcudpmhgbfywkvxzjq"

type Level = {
	tap: number, -- seconds a letter
	read: number, -- and more on a new word
	wit: number, -- how often it thinks of fitting words
}

local LEVELS: { [string]: Level } = {
	easy = { tap = 1.52, read = 1.5, wit = 0.31 },
	medium = { tap = 1.57, read = 1.55, wit = 0.4 },
	hard = { tap = 1.38, read = 1.3, wit = 0.445 },
}

-- The letter found in most of the words that still fit, or nil if none fit.
local function likeliest(view: any): string?
	local tried = view.hit .. view.wrong
	local shape = "^"
		.. string.gsub(view.pattern, "_", if tried == "" then "%%a" else "[^" .. tried .. "]")
		.. "$"
	local counts: { [string]: number } = {}
	for _, entry in Words do
		local word = entry.word
		if entry.hint == view.hint and string.find(word, shape) then
			if view.wrong == "" or not string.find(word, "[" .. view.wrong .. "]") then
				for letter in string.gmatch(COMMON, ".") do
					if string.find(word, letter, 1, true) then
						counts[letter] = (counts[letter] or 0) + 1
					end
				end
			end
		end
	end
	local best, most = nil :: string?, 0
	for letter in string.gmatch(COMMON, ".") do
		local count = counts[letter] or 0
		if count > most and not string.find(tried, letter, 1, true) then
			best, most = letter, count
		end
	end
	return best
end

local function usual(view: any, rng: any): string
	local tried = view.hit .. view.wrong
	local next: { string } = {}
	for letter in string.gmatch(COMMON, ".") do
		if not string.find(tried, letter, 1, true) then
			table.insert(next, letter)
			if #next == 3 then
				break
			end
		end
	end
	return rng:pick(next)
end

function Cpu.next(
	state: Rules.State,
	seat: number,
	level: Types.Level,
	rng: any,
	_now: number
): (number, any?)
	if state.done then
		return 1, nil
	end
	local view = Rules.view(state, seat)
	local how = LEVELS[level]
	local letter = if rng:chance(how.wit) then likeliest(view) else nil
	local wait = how.tap * rng:range(0.7, 1.3)
	if view.hit == "" and view.wrong == "" then
		wait += how.read
	end
	return wait, { letter = letter or usual(view, rng), word = view.number }
end

return Rounds.cpu(Cpu)
