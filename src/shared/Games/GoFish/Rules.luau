--!strict
-- Go Fish. Ask for a rank you hold: you get every one they have and ask again,
-- or you go fishing, and ask again only if you draw what you asked for. Four of a
-- rank make a set; the most sets when all thirteen are made wins.
-- A card is 1..52: ranks 1 (ace) to 13, four suits of each.
-- Action: { rank = 1..13 }.
local Check = require("../../Check")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type State = {
	deck: { number }, -- the pond; the last card is drawn next
	hands: { { number } },
	books: { { number } }, -- ranks each has made
	known: { { number } }, -- ranks each has shown they hold: what was said out loud
	turn: number,
	over: boolean,
}

local Rules = { turnSeconds = 25, HAND = 7, REFILL = 5 }

function Rules.rank(card: number): number
	return (card - 1) // 4 + 1
end

local function holds(hand: { number }, rank: number): number
	local n = 0
	for _, card in hand do
		if Rules.rank(card) == rank then
			n += 1
		end
	end
	return n
end
Rules.holds = holds

local function forget(state: State, seat: number, rank: number)
	local at = table.find(state.known[seat], rank)
	if at then
		table.remove(state.known[seat], at)
	end
end

-- Put down any four of a rank.
local function books(state: State, seat: number, events: { Types.Event })
	local hand = state.hands[seat]
	for rank = 1, 13 do
		if holds(hand, rank) == 4 then
			for i = #hand, 1, -1 do
				if Rules.rank(hand[i]) == rank then
					table.remove(hand, i)
				end
			end
			table.insert(state.books[seat], rank)
			forget(state, seat, rank)
			table.insert(events, { kind = "book", seat = seat, rank = rank, pause = 0.7 } :: Types.Event)
		end
	end
end

local function draw(state: State, seat: number): number?
	local card = table.remove(state.deck)
	if card then
		table.insert(state.hands[seat], card)
	end
	return card
end

-- Empty hands take from the pond; a player with nothing to ask with is passed over.
local function settle(state: State, events: { Types.Event })
	for seat = 1, 2 do
		while #state.hands[seat] == 0 and #state.deck > 0 do
			local drawn = 0
			while drawn < Rules.REFILL and draw(state, seat) do
				drawn += 1
			end
			table.insert(events, { kind = "refill", seat = seat, count = drawn, pause = 0.8 } :: Types.Event)
			books(state, seat, events)
		end
	end
	if #state.books[1] + #state.books[2] >= 13 then
		state.over = true
	elseif #state.hands[state.turn] == 0 then
		state.turn = 3 - state.turn
	end
end

function Rules.new(seed: number, first: number, _options: Types.Options?): State
	local deck = {}
	for card = 1, 52 do
		deck[card] = card
	end
	Rng.new(seed):shuffle(deck)
	local state: State = {
		deck = deck,
		hands = { {}, {} },
		books = { {}, {} },
		known = { {}, {} },
		turn = first,
		over = false,
	}
	for _ = 1, Rules.HAND do
		draw(state, 1)
		draw(state, 2)
	end
	for seat = 1, 2 do
		books(state, seat, {})
	end
	return state
end

function Rules.turn(state: State): number
	return state.turn
end

function Rules.validate(state: State, seat: number, action: unknown, _now: number): boolean
	if state.over or state.turn ~= seat or type(action) ~= "table" then
		return false
	end
	local rank = (action :: any).rank
	return Check.number(rank, 1, 13) and rank % 1 == 0 and holds(state.hands[seat], rank :: number) > 0
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	local rank: number = action.rank
	local other = 3 - seat
	local mine, theirs = state.hands[seat], state.hands[other]
	local given = {}
	for i = #theirs, 1, -1 do
		if Rules.rank(theirs[i]) == rank then
			local card = table.remove(theirs, i) :: number
			table.insert(mine, card)
			table.insert(given, card)
		end
	end
	if not table.find(state.known[seat], rank) then
		table.insert(state.known[seat], rank)
	end
	forget(state, other, rank)

	local ask: Types.Event = { kind = "ask", seat = seat, rank = rank, count = #given, pause = 2.2 }
	local events: { Types.Event } = { ask }
	if #given == 0 then
		local card = draw(state, seat)
		ask.fished = card ~= nil
		ask.again = card ~= nil and Rules.rank(card) == rank
		if card then
			-- only the one who drew sees it, unless it is the one asked for
			if ask.again then
				table.insert(events, { kind = "draw", seat = seat, card = card } :: Types.Event)
			else
				table.insert(events, { kind = "draw", seat = seat, card = card, only = seat } :: Types.Event)
				table.insert(events, { kind = "draw", seat = seat, only = other } :: Types.Event)
			end
		end
	else
		ask.again = true
	end
	books(state, seat, events)
	if not ask.again then
		state.turn = other
	end
	settle(state, events)
	return events
end

function Rules.timeout(state: State, seat: number): any
	local best, most = 1, 0
	for rank = 1, 13 do
		local n = holds(state.hands[seat], rank)
		if n > most then
			best, most = rank, n
		end
	end
	return { rank = best }
end

function Rules.result(state: State): Types.Result?
	if not state.over then
		return nil
	end
	local a, b = #state.books[1], #state.books[2]
	local winner = if a > b then 1 elseif b > a then 2 else 0
	return { winner = winner, reason = "sets", score = { a, b } }
end

function Rules.view(state: State, seat: number): any
	local hand = table.clone(state.hands[seat])
	table.sort(hand)
	return {
		hand = hand,
		theirs = #state.hands[3 - seat],
		pond = #state.deck,
		books = { table.clone(state.books[1]), table.clone(state.books[2]) },
		turn = state.turn,
		over = state.over,
		score = { #state.books[1], #state.books[2] },
	}
end

return Rules
