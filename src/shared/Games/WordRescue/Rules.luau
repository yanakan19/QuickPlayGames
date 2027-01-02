--!strict
-- Word Rescue: both players work through the same hidden words, one letter at a
-- time. A wrong letter pops one of six balloons; solved or out of balloons, the
-- next word comes up.
-- Action: { letter = "a", word = n }. `word` is the number of the word on screen,
-- so a late tap never lands on the next one.
--
-- When the two minutes are up: most words solved, then fewest wrong letters.
-- Practice keeps the number of words solved.
local Rounds = require("../../Rounds")
local Rng = require("../../Rng")
local Types = require("../../Types")
local Words = require("./Words")

export type Seat = {
	at: number, -- which word of the series
	hit: string, -- letters tried that are in it
	wrong: string, -- letters tried that are not
	solved: number,
	slips: number, -- wrong letters over all words
	missed: { string },
}

export type State = {
	order: { number }, -- places in Words, the same for both
	seats: { Seat },
	done: boolean,
	solo: boolean,
}

local BALLOONS = 6

local Rules = { duration = 120, BALLOONS = BALLOONS }

local function seatOf(): Seat
	return { at = 1, hit = "", wrong = "", solved = 0, slips = 0, missed = {} }
end

function Rules.new(seed: number, _first: number, options: Types.Options?): State
	local order = {}
	for i = 1, #Words do
		order[i] = i
	end
	return {
		order = Rng.new(seed):shuffle(order),
		seats = { seatOf(), seatOf() },
		done = false,
		solo = options ~= nil and options.solo == true,
	}
end

function Rules.turn(_state: State): number
	return 0
end

local function entry(state: State, seat: number): Words.Entry
	return Words[state.order[(state.seats[seat].at - 1) % #state.order + 1]]
end

-- The word with "_" for every letter not yet found.
local function pattern(word: string, hit: string): string
	return (
		string.gsub(word, "%a", function(letter: string): string
			return if string.find(hit, letter, 1, true) then letter else "_"
		end)
	)
end

function Rules.validate(state: State, seat: number, action: unknown, _now: number): boolean
	if state.done or (seat ~= 1 and seat ~= 2) or (state.solo and seat ~= 1) or type(action) ~= "table" then
		return false
	end
	local sent = action :: any
	local letter, mine = sent.letter, state.seats[seat]
	if sent.word ~= mine.at or type(letter) ~= "string" or string.find(letter, "^[A-Za-z]$") == nil then
		return false
	end
	letter = string.lower(letter)
	return string.find(mine.hit .. mine.wrong, letter, 1, true) == nil
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	local mine = state.seats[seat]
	local letter = string.lower(action.letter)
	local word = entry(state, seat).word
	local n = mine.at
	local hit = string.find(word, letter, 1, true) ~= nil
	if hit then
		mine.hit ..= letter
	else
		mine.wrong ..= letter
		mine.slips += 1
	end
	local shown = pattern(word, mine.hit)
	local left = BALLOONS - #mine.wrong
	local events: { Types.Event } = {
		{
			kind = "letter",
			seat = seat,
			only = seat,
			n = n,
			letter = letter,
			hit = hit,
			pattern = shown,
			left = left,
		},
	}
	local solved = shown == word
	if solved then
		mine.solved += 1
		table.insert(events, { kind = "solved", seat = seat, only = seat, n = n, word = word } :: Types.Event)
	elseif left <= 0 then
		table.insert(mine.missed, word)
		-- In a match the other player may still be on it, so it stays hidden.
		local told = if state.solo then word else nil
		table.insert(events, { kind = "lost", seat = seat, only = seat, n = n, word = told } :: Types.Event)
	end
	if solved or left <= 0 then
		mine.at += 1
		mine.hit, mine.wrong = "", ""
	end
	if not state.solo then
		table.insert(
			events,
			{
				kind = "progress",
				seat = seat,
				only = 3 - seat,
				left = BALLOONS - #mine.wrong,
				solved = mine.solved,
			} :: Types.Event
		)
	end
	return events
end

function Rules.finish(state: State, _now: number): { Types.Event }
	state.done = true
	return { { kind = "time" } }
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	local a, b = state.seats[1], state.seats[2]
	local score = { a.solved, b.solved }
	if state.solo then
		return { winner = 1, reason = "time", score = { a.solved, 0 } }
	elseif a.solved ~= b.solved then
		return { winner = if a.solved > b.solved then 1 else 2, reason = "most words", score = score }
	elseif a.slips ~= b.slips then
		return { winner = if a.slips < b.slips then 1 else 2, reason = "fewest wrong", score = score }
	end
	return { winner = 0, reason = "dead heat", score = score }
end

function Rules.best(state: State, seat: number): number?
	return state.seats[seat].solved
end

-- The hint, the letters found so far and the wrong ones. Hidden letters leave
-- the server only when the match is over (or, alone, once a word is lost).
function Rules.view(state: State, seat: number): any
	local mine, other = state.seats[seat], state.seats[3 - seat]
	local now = entry(state, seat)
	local missed: { string }? = nil
	if state.done then
		-- the word in hand was not solved either
		local all = table.clone(mine.missed)
		table.insert(all, now.word)
		missed = all
	end
	return {
		number = mine.at,
		hint = now.hint,
		pattern = pattern(now.word, mine.hit),
		hit = mine.hit,
		wrong = mine.wrong,
		left = BALLOONS - #mine.wrong,
		theirLeft = if state.solo then nil else BALLOONS - #other.wrong,
		missed = missed,
		done = state.done,
		solo = if state.solo then true else nil,
		score = { state.seats[1].solved, state.seats[2].solved },
	}
end

return Rounds.wrap(Rules, { choices = { 1, 3 }, usual = 1 })
