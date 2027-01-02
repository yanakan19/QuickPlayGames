--!strict
-- Hangman, drawn as a flower: both players guess the same hidden word at once, and
-- each wrong letter drops one of six petals. Solving beats not solving; then the
-- fewest wrong letters; then the faster solve. With nobody solving, the most
-- letters found wins. Words are Word Rescue's everyday list, with its hints.
-- Action: { letter = "a" }
local Rounds = require("../../Rounds")
local Rng = require("../../Rng")
local Types = require("../../Types")
local Words = require("../WordRescue/Words")

export type Seat = {
	hit: string, -- letters tried that are in the word
	wrong: string,
	solvedAt: number, -- -1 until solved
}

export type State = { pick: number, seats: { Seat }, done: boolean }

local PETALS = 6

local Rules = { duration = 90, PETALS = PETALS }

function Rules.new(seed: number, _first: number, _options: Types.Options?): State
	return {
		pick = Rng.new(seed):int(1, #Words),
		seats = { { hit = "", wrong = "", solvedAt = -1 }, { hit = "", wrong = "", solvedAt = -1 } },
		done = false,
	}
end

function Rules.turn(_state: State): number
	return 0
end

function Rules.word(state: State): string
	return Words[state.pick].word
end

local function pattern(word: string, hit: string): string
	return (
		string.gsub(word, "%a", function(letter: string): string
			return if string.find(hit, letter, 1, true) then letter else "_"
		end)
	)
end

-- How many of the word's places are filled in.
local function found(word: string, hit: string): number
	local _, hidden = string.gsub(pattern(word, hit), "_", "")
	return #word - hidden
end

local function out(mine: Seat): boolean
	return mine.solvedAt >= 0 or #mine.wrong >= PETALS
end

function Rules.validate(state: State, seat: number, action: unknown, _now: number): boolean
	if state.done or (seat ~= 1 and seat ~= 2) or type(action) ~= "table" then
		return false
	end
	local letter, mine = (action :: any).letter, state.seats[seat]
	if type(letter) ~= "string" or string.find(letter, "^[a-z]$") == nil or out(mine) then
		return false
	end
	return string.find(mine.hit .. mine.wrong, letter, 1, true) == nil
end

-- Over when both have finished, or the one who solved can no longer be matched.
local function decided(state: State): boolean
	local a, b = state.seats[1], state.seats[2]
	if out(a) and out(b) then
		return true
	end
	for _, pair in { { a, b }, { b, a } } do
		local solver, other = pair[1], pair[2]
		if solver.solvedAt >= 0 and #other.wrong >= #solver.wrong then
			return true
		end
	end
	return false
end

function Rules.apply(state: State, seat: number, action: any, now: number): { Types.Event }
	local mine, word = state.seats[seat], Rules.word(state)
	local letter: string = action.letter
	local hit = string.find(word, letter, 1, true) ~= nil
	if hit then
		mine.hit ..= letter
		if pattern(word, mine.hit) == word then
			mine.solvedAt = now
		end
	else
		mine.wrong ..= letter
	end
	state.done = decided(state)
	return {
		{ kind = "letter", seat = seat, only = seat, letter = letter, hit = hit },
		{ kind = "progress", seat = seat, only = 3 - seat, hit = hit },
	}
end

function Rules.finish(state: State, _now: number): { Types.Event }
	state.done = true
	return {}
end

function Rules.winner(state: State): number
	local a, b = state.seats[1], state.seats[2]
	local word = Rules.word(state)
	local function better(x: number, y: number, low: boolean): number?
		if x == y then
			return nil
		end
		return if (x < y) == low then 1 else 2
	end
	if a.solvedAt >= 0 or b.solvedAt >= 0 then
		if a.solvedAt < 0 then
			return 2
		elseif b.solvedAt < 0 then
			return 1
		end
		return better(#a.wrong, #b.wrong, true) or better(a.solvedAt, b.solvedAt, true) or 0
	end
	return better(found(word, a.hit), found(word, b.hit), false) or better(#a.wrong, #b.wrong, true) or 0
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	return { winner = Rules.winner(state), reason = "word" }
end

-- The other player's letters stay theirs: only how many places and petals.
function Rules.view(state: State, seat: number): any
	local mine, theirs, word = state.seats[seat], state.seats[3 - seat], Rules.word(state)
	return {
		hint = Words[state.pick].hint,
		pattern = pattern(word, mine.hit),
		hit = mine.hit,
		wrong = mine.wrong,
		left = PETALS - #mine.wrong,
		solved = mine.solvedAt >= 0,
		theirLeft = PETALS - #theirs.wrong,
		theirFound = found(word, theirs.hit),
		theirSolved = theirs.solvedAt >= 0,
		word = if state.done then word else nil,
		done = state.done,
	}
end

return Rounds.wrap(Rules, { choices = { 1, 3, 5 }, usual = 3 })
