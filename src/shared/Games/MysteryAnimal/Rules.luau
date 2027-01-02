--!strict
-- Mystery Animal: both get the same animal and up to five clues, hard to easy, one
-- every four seconds. Eight names to pick from at any time.
-- Action: { round = current round, choice = 1..8 }
-- A wrong name locks you out until the next clue. Solo (practice): seat 1 alone.
local Check = require("../../Check")
local Rng = require("../../Rng")
local Types = require("../../Types")
local Animals = require("./Animals")

export type Animal = { name: string, clues: { string }, group: number, difficulty: number }
export type Round = { clues: { string }, choices: { string }, answer: number }
export type State = {
	rounds: { Round },
	round: number,
	phase: "ask" | "reveal",
	phaseAt: number,
	clue: number, -- how many clues are out
	picks: { number }, -- the last name picked, 0 = none
	wrong: { { number } }, -- names this seat has ruled out, this round
	locked: { number }, -- the clue at which the last wrong pick was made
	solved: { number }, -- the clue at which it was got, 0 = not
	gains: { number },
	score: { number },
	marks: { { boolean } },
	done: boolean,
	solo: boolean,
}

local Rules = {
	ROUNDS = 10,
	CHOICES = { 5, 10, 15 },
	CLUES = 5,
	EVERY = 4, -- seconds between clues
	ASK = 23, -- the last clue gets a little longer
	GRACE = 0.3,
	REVEAL = 3,
	NAMES = 8,
	POINTS = { 100, 80, 60, 40, 20 }, -- by the clue you got it on
}

-- Too alike for the clues to be fair side by side.
local TWINS = {
	{ "Frog", "Toad" },
	{ "Tortoise", "Sea Turtle" },
	{ "Seal", "Walrus" },
	{ "Butterfly", "Moth" },
	{ "Octopus", "Squid" },
	{ "Snake", "Cobra" },
	{ "Snake", "Rattlesnake" },
}

local animals: { Animal } = {}
local byName: { [string]: Animal } = {}
for group, difficulties in Animals do
	for difficulty, lines in difficulties do
		for _, line in lines do
			local parts = string.split(line, "|")
			local name = table.remove(parts, 1) :: string
			local animal = { name = name, clues = parts, group = group, difficulty = difficulty }
			table.insert(animals, animal)
			byName[name] = animal
		end
	end
end
Rules.animals = animals
Rules.byName = byName

local function twins(a: string, b: string): boolean
	for _, pair in TWINS do
		if (pair[1] == a and pair[2] == b) or (pair[1] == b and pair[2] == a) then
			return true
		end
	end
	return false
end

function Rules.new(seed: number, _first: number, options: Types.Options?): State
	local rng = Rng.new(seed)
	local wanted = options and (options :: any).rounds
	local total: number = if table.find(Rules.CHOICES, wanted) then wanted :: number else Rules.ROUNDS
	local split = if total == 5 then { 2, 2, 1 } elseif total == 15 then { 6, 5, 4 } else { 4, 3, 3 }
	local rounds: { Round } = {}
	for difficulty, count in split do
		local pool: { Animal } = {}
		for _, animal in animals do
			if animal.difficulty == difficulty then
				table.insert(pool, animal)
			end
		end
		rng:shuffle(pool)
		for i = 1, count do
			local animal = pool[i]
			local others: { string } = {}
			for _, other in animals do
				if other.group == animal.group and other ~= animal and not twins(animal.name, other.name) then
					table.insert(others, other.name)
				end
			end
			rng:shuffle(others)
			local choices: { string } = {}
			for j = 1, Rules.NAMES - 1 do
				choices[j] = others[j]
			end
			local answer = rng:int(1, Rules.NAMES)
			table.insert(choices, answer, animal.name)
			table.insert(rounds, { clues = animal.clues, choices = choices, answer = answer })
		end
	end
	return {
		rounds = rounds,
		round = 1,
		phase = "ask",
		phaseAt = 0,
		clue = 1,
		picks = { 0, 0 },
		wrong = { {}, {} },
		locked = { 0, 0 },
		solved = { 0, 0 },
		gains = { 0, 0 },
		score = { 0, 0 },
		marks = { {}, {} },
		done = false,
		solo = options ~= nil and options.solo == true,
	}
end

function Rules.turn(_state: State): number
	return 0
end

function Rules.validate(state: State, seat: number, action: unknown, now: number): boolean
	if state.done or (state.solo and seat ~= 1) or state.phase ~= "ask" or type(action) ~= "table" then
		return false
	end
	local round, choice = (action :: any).round, (action :: any).choice
	return round == state.round
		and Check.int(choice, 1, Rules.NAMES)
		and state.solved[seat] == 0
		and state.locked[seat] < state.clue
		and table.find(state.wrong[seat], choice) == nil
		and now - state.phaseAt <= Rules.ASK + Rules.GRACE
end

-- Nothing more this seat can do this round.
local function finished(state: State, seat: number): boolean
	return state.solved[seat] > 0 or state.locked[seat] >= Rules.CLUES
end

-- Scores only move here, so a score can never give away a pick early.
local function reveal(state: State, now: number): Types.Event
	for seat = 1, 2 do
		local at = state.solved[seat]
		state.gains[seat] = if at > 0 then Rules.POINTS[at] else 0
		state.score[seat] += state.gains[seat]
		state.marks[seat][state.round] = at > 0
	end
	state.phase = "reveal"
	state.phaseAt = now
	return { kind = "reveal" }
end

function Rules.apply(state: State, seat: number, action: any, now: number): { Types.Event }
	local choice: number = action.choice
	state.picks[seat] = choice
	local events: { Types.Event } = {}
	if choice == state.rounds[state.round].answer then
		state.solved[seat] = state.clue
		table.insert(events, { kind = "solved", seat = seat } :: Types.Event)
	else
		state.locked[seat] = state.clue
		table.insert(state.wrong[seat], choice)
		-- The other player never hears of a wrong name.
		table.insert(events, { kind = "wrong", seat = seat, only = seat } :: Types.Event)
	end
	if finished(state, seat) and (state.solo or finished(state, 3 - seat)) then
		table.insert(events, reveal(state, now))
	end
	return events
end

function Rules.tick(state: State, now: number): { Types.Event }
	if state.done then
		return {}
	end
	local since = now - state.phaseAt
	if state.phase == "ask" then
		if since > Rules.ASK + Rules.GRACE then
			return { reveal(state, now) }
		end
		local clue = math.min(Rules.CLUES, math.floor(since / Rules.EVERY) + 1)
		if clue > state.clue then
			-- One at a time, however late the tick.
			state.clue += 1
			return { { kind = "clue" } }
		end
		return {}
	end
	if since < Rules.REVEAL then
		return {}
	end
	if state.round >= #state.rounds then
		state.done = true
		return { { kind = "done" } }
	end
	state.round += 1
	state.phase = "ask"
	state.phaseAt = now
	state.clue = 1
	state.picks = { 0, 0 }
	state.wrong = { {}, {} }
	state.locked = { 0, 0 }
	state.solved = { 0, 0 }
	state.gains = { 0, 0 }
	return { { kind = "round" } }
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	local a, b = state.score[1], state.score[2]
	local winner = if state.solo then 1 elseif a == b then 0 elseif a > b then 1 else 2
	return { winner = winner, reason = "animals", score = { a, b } }
end

function Rules.best(state: State, seat: number): number?
	-- Only the usual length compares fairly.
	local usual = #state.rounds == Rules.ROUNDS
	return if usual and state.score[seat] > 0 then state.score[seat] else nil
end

function Rules.view(state: State, seat: number): any
	local round = state.rounds[state.round]
	local shown = state.phase == "reveal"
	local right = { 0, 0 }
	for s = 1, 2 do
		for _, mark in state.marks[s] do
			right[s] += if mark then 1 else 0
		end
	end
	local clues = {}
	-- Clues still to come stay on the server until the answer is out.
	for i = 1, if shown then Rules.CLUES else state.clue do
		clues[i] = round.clues[i]
	end
	return {
		round = state.round,
		rounds = #state.rounds,
		series = {
			mode = "questions",
			round = state.round,
			total = #state.rounds,
			wins = right,
			over = false,
			winner = 0,
		},
		phase = state.phase,
		phaseAt = state.phaseAt,
		clue = state.clue,
		clues = clues,
		pick = state.picks[seat],
		choices = table.clone(round.choices),
		wrong = table.clone(state.wrong[seat]),
		locked = state.locked[seat] >= state.clue,
		solved = state.solved[seat],
		opponentSolved = state.solved[3 - seat] > 0,
		score = table.clone(state.score),
		reveal = if shown
			then {
				answer = round.answer,
				picks = table.clone(state.picks),
				solved = table.clone(state.solved),
				gains = table.clone(state.gains),
			}
			else nil,
		done = state.done,
		solo = if state.solo then true else nil,
	}
end

return Rules
