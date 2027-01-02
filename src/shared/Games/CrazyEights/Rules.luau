--!strict
-- Crazy Eights. Seven cards each. Play a card with the top card's suit or number;
-- an eight goes on anything and names the next suit. With nothing to play you
-- draw one: if it fits you may play it, otherwise the turn passes. First out wins.
-- Action: { play = card, suit = 1..4 (eights only) } or { draw = true }
--
-- A card is 1..52: thirteen ranks in each of four suits.
local Rng = require("../../Rng")
local Types = require("../../Types")

export type State = {
	s: number, -- random generator position, for reshuffles
	deck: { number }, -- face down, next card last
	pile: { number }, -- face up, top card last
	hands: { { number } },
	suit: number, -- the suit to follow
	turn: number,
	moves: number,
	passes: number, -- turns in a row with nothing to do
	winner: number?,
}

local Rules = {
	turnSeconds = 25,
	HAND = 7,
	WILD = 8,
	CAP = 200, -- moves, so that a match always ends
	RANKS = { "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K" },
	SUITS = { "circle", "square", "triangle", "star" },
	-- how long the card takes to fly, which the next turn waits for
	PLAY_PAUSE = 0.7,
	DRAW_PAUSE = 0.6,
}

function Rules.rank(card: number): number
	return (card - 1) % 13 + 1
end

function Rules.suit(card: number): number
	return (card - 1) // 13 + 1
end

function Rules.fits(card: number, top: number, suit: number): boolean
	local rank = Rules.rank(card)
	return rank == Rules.WILD or Rules.suit(card) == suit or rank == Rules.rank(top)
end

function Rules.playable(hand: { number }, top: number, suit: number): { number }
	local out = {}
	for _, card in hand do
		if Rules.fits(card, top, suit) then
			table.insert(out, card)
		end
	end
	return out
end

function Rules.new(seed: number, first: number, _options: Types.Options?): State
	local rng = Rng.new(seed)
	local deck = {}
	for card = 1, 52 do
		deck[card] = card
	end
	rng:shuffle(deck)
	local hands = { {}, {} }
	for _ = 1, Rules.HAND do
		for seat = 1, 2 do
			table.insert(hands[seat], table.remove(deck) :: number)
		end
	end
	-- The first card turned up is never an eight.
	local at = #deck
	while Rules.rank(deck[at]) == Rules.WILD do
		at -= 1
	end
	local top = table.remove(deck, at) :: number
	return {
		s = rng.s,
		deck = deck,
		pile = { top },
		hands = hands,
		suit = Rules.suit(top),
		turn = first,
		moves = 0,
		passes = 0,
		winner = nil,
	}
end

function Rules.turn(state: State): number
	return if state.winner then 0 else state.turn
end

function Rules.top(state: State): number
	return state.pile[#state.pile]
end

local function stuck(state: State, seat: number): boolean
	return #Rules.playable(state.hands[seat], Rules.top(state), state.suit) == 0
end

function Rules.validate(state: State, seat: number, action: unknown, _now: number): boolean
	if state.winner or state.turn ~= seat or type(action) ~= "table" then
		return false
	end
	local sent = action :: any
	if sent.draw ~= nil then
		return sent.draw == true and sent.play == nil and stuck(state, seat)
	end
	local card = sent.play
	if type(card) ~= "number" or not table.find(state.hands[seat], card) then
		return false
	end
	if not Rules.fits(card, Rules.top(state), state.suit) then
		return false
	end
	if Rules.rank(card) == Rules.WILD then
		local suit = sent.suit
		return suit == 1 or suit == 2 or suit == 3 or suit == 4
	end
	return true
end

-- Cards left, then their points, decide a match that runs too long.
local function points(hand: { number }): number
	local sum = 0
	for _, card in hand do
		local rank = Rules.rank(card)
		sum += if rank == Rules.WILD then 50 else math.min(rank, 10)
	end
	return sum
end

local function settle(state: State)
	if state.moves < Rules.CAP and state.passes < 4 then
		return
	end
	local a, b = points(state.hands[1]), points(state.hands[2])
	state.winner = if a == b then 0 elseif a < b then 1 else 2
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	state.moves += 1
	local hand = state.hands[seat]
	local events: { Types.Event } = {}
	if action.play then
		local card: number = action.play
		table.remove(hand, table.find(hand, card) :: number)
		table.insert(state.pile, card)
		state.suit = if Rules.rank(card) == Rules.WILD then action.suit else Rules.suit(card)
		state.passes = 0
		events[1] = { kind = "play", seat = seat, card = card, suit = state.suit, pause = Rules.PLAY_PAUSE }
		if #hand == 0 then
			state.winner = seat
			return events
		end
		state.turn = 3 - seat
		settle(state)
		return events
	end
	-- The deck ran out: all but the top card are shuffled back.
	if #state.deck == 0 and #state.pile > 1 then
		local rng = Rng.new(0)
		rng.s = state.s
		local top = table.remove(state.pile) :: number
		state.deck = rng:shuffle(state.pile)
		state.pile = { top }
		state.s = rng.s
		table.insert(events, { kind = "shuffle" } :: Types.Event)
	end
	local card = table.remove(state.deck)
	if card then
		table.insert(hand, card)
		state.passes = 0
		table.insert(events, { kind = "draw", seat = seat, pause = Rules.DRAW_PAUSE } :: Types.Event)
		if not Rules.fits(card, Rules.top(state), state.suit) then
			state.turn = 3 - seat
		end
	else
		state.passes += 1
		state.turn = 3 - seat
		table.insert(events, { kind = "pass", seat = seat } :: Types.Event)
	end
	settle(state)
	return events
end

function Rules.timeout(state: State, seat: number): any
	local can = Rules.playable(state.hands[seat], Rules.top(state), state.suit)
	if #can == 0 then
		return { draw = true }
	end
	return { play = can[1], suit = if Rules.rank(can[1]) == Rules.WILD then state.suit else nil }
end

function Rules.result(state: State): Types.Result?
	local winner = state.winner
	if not winner then
		return nil
	end
	return {
		winner = winner,
		reason = if #state.hands[1] == 0 or #state.hands[2] == 0 then "out" else "points",
	}
end

-- The other hand is only ever a count, and the deck only its size.
function Rules.view(state: State, seat: number): any
	return {
		hand = table.clone(state.hands[seat]),
		theirCount = #state.hands[3 - seat],
		top = Rules.top(state),
		suit = state.suit,
		deckCount = #state.deck,
		turn = Rules.turn(state),
		winner = state.winner,
	}
end

return Rules
