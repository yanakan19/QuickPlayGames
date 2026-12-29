--!strict
-- Word Chain: take turns; each word starts with the last letter of the one before,
-- and none is used twice. Three lives each: running out of time, or passing, costs
-- one and a fresh letter is given. The words get longer as the chain grows.
-- Action: { word = "apple" } or { pass = true }
--
-- Only words in the game's dictionary (which has no profanity) are accepted, and
-- nothing else a player types is ever shown to the other.
local Dictionary = require("../../Words/Dictionary")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type State = {
	s: number,
	turn: number,
	letter: string, -- the next word starts with this
	words: { string }, -- accepted, oldest first
	by: { number }, -- who played each
	used: { [string]: boolean },
	lives: { number },
	moves: number,
	winner: number?,
}

local Rules = { turnSeconds = 20, LIVES = 3, LONGEST = 8, CAP = 60 }

local STARTS = "abcdefghilmnoprstw"

local function letterOf(state: State): string
	local rng = Rng.new(0)
	rng.s = state.s
	local at = rng:int(1, #STARTS)
	state.s = rng.s
	return string.sub(STARTS, at, at)
end

function Rules.new(seed: number, first: number, _options: Types.Options?): State
	local state: State = {
		s = Rng.new(seed).s,
		turn = first,
		letter = "",
		words = {},
		by = {},
		used = {},
		lives = { Rules.LIVES, Rules.LIVES },
		moves = 0,
		winner = nil,
	}
	state.letter = letterOf(state)
	return state
end

function Rules.turn(state: State): number
	return if state.winner then 0 else state.turn
end

-- The fewest letters a word may have now.
function Rules.shortest(count: number): number
	return if count >= 20 then 5 elseif count >= 10 then 4 else 3
end

-- Why `word` cannot be played, or nil if it can. `used` holds the words played.
function Rules.refusal(word: string, letter: string, count: number, used: { [string]: boolean }): string?
	if string.sub(word, 1, 1) ~= letter then
		return "Start with " .. string.upper(letter)
	elseif #word < Rules.shortest(count) then
		return "At least " .. Rules.shortest(count) .. " letters"
	elseif #word > Rules.LONGEST then
		return "Too long"
	elseif used[word] then
		return "Already used"
	elseif not Dictionary.has(word) then
		return "Not in the word list"
	end
	return nil
end

function Rules.validate(state: State, seat: number, action: unknown, _now: number): boolean
	if state.winner or state.turn ~= seat or type(action) ~= "table" then
		return false
	end
	local sent = action :: any
	if sent.pass ~= nil then
		return sent.pass == true and sent.word == nil
	end
	local word = sent.word
	return type(word) == "string"
		and string.find(word, "^[a-z]+$") ~= nil
		and Rules.refusal(word, state.letter, #state.words, state.used) == nil
end

local function settle(state: State)
	if state.winner or state.moves < Rules.CAP then
		return
	end
	local a, b = state.lives[1], state.lives[2]
	if a == b then
		a, b = 0, 0
		for i, word in state.words do
			if state.by[i] == 1 then
				a += #word
			else
				b += #word
			end
		end
	end
	state.winner = if a == b then 0 elseif a > b then 1 else 2
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	state.moves += 1
	state.turn = 3 - seat
	local event: any
	if action.pass then
		state.lives[seat] -= 1
		if state.lives[seat] <= 0 then
			state.winner = 3 - seat
		else
			state.letter = letterOf(state)
		end
		event = { kind = "pass", seat = seat, pause = 0.8 }
	else
		local word: string = action.word
		table.insert(state.words, word)
		table.insert(state.by, seat)
		state.used[word] = true
		state.letter = string.sub(word, -1)
		event = { kind = "word", seat = seat, word = word, pause = 0.5 + 0.08 * #word }
	end
	settle(state)
	return { event }
end

function Rules.timeout(_state: State, _seat: number): any
	return { pass = true }
end

function Rules.result(state: State): Types.Result?
	local winner = state.winner
	if winner == nil then
		return nil
	end
	local out = state.lives[1] <= 0 or state.lives[2] <= 0
	return { winner = winner, reason = if out then "lives" else "length" }
end

function Rules.view(state: State, _seat: number): any
	return {
		turn = Rules.turn(state),
		letter = state.letter,
		words = table.clone(state.words),
		by = table.clone(state.by),
		lives = table.clone(state.lives),
		winner = state.winner,
	}
end

return Rules
