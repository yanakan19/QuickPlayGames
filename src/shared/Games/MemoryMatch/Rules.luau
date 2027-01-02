--!strict
-- Pairs on one board of face-down cards, taking turns. Two cards a go: a pair is
-- kept and earns another go. options.rounds is the number of pairs, not a count.
-- Action: { cell = 1..pairs*2 }, turning that card over.
-- `cards` never leaves this side: the view holds only what is face up.
local Check = require("../../Check")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type State = {
	pairs: number,
	cards: { number }, -- the symbol under each square
	owner: { number }, -- 0, or the seat that took the pair
	up: { number }, -- cards turned over this go (none or one)
	turn: number,
	score: { number },
	done: boolean,
	-- What has been shown, which is all a computer player may remember.
	shows: { number }, -- times each card has been face up
	when: { number }, -- the flip number of the latest
	flips: number,
	noise: number, -- what a computer player forgets
	busyUntil: number, -- match time until which cards are still moving
}

local SYMBOLS = 18
local USUAL = 10
local FLIP = 0.25
local PAIR = 0.5
local MISS = 1.5 -- both cards are read, then turn back

-- How many across for each number of pairs.
local COLUMNS: { [number]: number } = { [8] = 4, [10] = 4, [18] = 6 }

local Rules = { turnSeconds = 20, SYMBOLS = SYMBOLS, COLUMNS = COLUMNS, MISS = MISS }

function Rules.new(seed: number, first: number, options: Types.Options?): State
	local wanted = options and options.rounds
	local pairs: number = if wanted and COLUMNS[wanted] then wanted else USUAL
	local rng = Rng.new(seed)
	local symbols = {}
	for i = 1, SYMBOLS do
		symbols[i] = i
	end
	rng:shuffle(symbols)
	local cards = {}
	for i = 1, pairs do
		table.insert(cards, symbols[i])
		table.insert(cards, symbols[i])
	end
	rng:shuffle(cards)
	return {
		pairs = pairs,
		cards = cards,
		owner = table.create(pairs * 2, 0),
		up = {},
		turn = first,
		score = { 0, 0 },
		done = false,
		shows = table.create(pairs * 2, 0),
		when = table.create(pairs * 2, 0),
		flips = 0,
		noise = rng:int(1, 1000000),
		busyUntil = 0,
	}
end

function Rules.turn(state: State): number
	return state.turn
end

local function down(state: State, cell: number): boolean
	return state.owner[cell] == 0 and table.find(state.up, cell) == nil
end

function Rules.validate(state: State, seat: number, action: unknown, _now: number): boolean
	if state.done or state.turn ~= seat or type(action) ~= "table" then
		return false
	end
	local cell = (action :: any).cell
	return Check.int(cell, 1, state.pairs * 2) and down(state, cell)
end

function Rules.apply(state: State, seat: number, action: any, now: number): { Types.Event }
	local cell: number = action.cell
	local symbol = state.cards[cell]
	state.flips += 1
	state.shows[cell] += 1
	state.when[cell] = state.flips
	local events: { Types.Event } =
		{ { kind = "flip", seat = seat, cell = cell, symbol = symbol, pause = FLIP } }

	local first = state.up[1]
	if not first then
		state.up = { cell }
		state.busyUntil = now + FLIP
		return events
	end

	state.up = {}
	local cells = { first, cell }
	if state.cards[first] == symbol then
		state.owner[first], state.owner[cell] = seat, seat
		state.score[seat] += 1
		state.done = state.score[1] + state.score[2] == state.pairs
		state.busyUntil = now + FLIP + PAIR
		table.insert(events, { kind = "pair", seat = seat, cells = cells, pause = PAIR } :: Types.Event)
	else
		state.turn = 3 - seat
		state.busyUntil = now + FLIP + MISS
		table.insert(
			events,
			{
				kind = "miss",
				seat = seat,
				cells = cells,
				symbols = { state.cards[first], symbol },
				pause = MISS,
			} :: Types.Event
		)
	end
	return events
end

-- Any card that is face down, chosen from what both can see.
function Rules.timeout(state: State, _seat: number): any
	local open = {}
	for cell = 1, state.pairs * 2 do
		if down(state, cell) then
			table.insert(open, cell)
		end
	end
	return { cell = Rng.new(state.flips * 7919 + #open):pick(open) }
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	local a, b = state.score[1], state.score[2]
	local winner = if a == b then 0 elseif a > b then 1 else 2
	return { winner = winner, reason = "pairs", score = { a, b } }
end

function Rules.view(state: State, _seat: number): any
	local shown = table.create(state.pairs * 2, 0)
	for cell, symbol in state.cards do
		if not down(state, cell) then
			shown[cell] = symbol
		end
	end
	return {
		pairs = state.pairs,
		cards = shown,
		owner = table.clone(state.owner),
		up = table.clone(state.up),
		turn = state.turn,
		score = table.clone(state.score),
		done = state.done,
	}
end

return Rules
