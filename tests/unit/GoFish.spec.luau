local Cpu = require("../../src/shared/Games/GoFish/Cpu")
local Rules = require("../../src/shared/Games/GoFish/Rules")
local t = require("./t")

local function cards(state): number
	return #state.deck + #state.hands[1] + #state.hands[2] + 4 * (#state.books[1] + #state.books[2])
end

-- cards of a rank, by suit
local function card(rank: number, suit: number): number
	return (rank - 1) * 4 + suit
end

t.test("seven each", function()
	local state = Rules.new(4, 2)
	t.ok(#state.hands[1] == 7 or #state.books[1] > 0)
	t.eq(cards(state), 52)
	t.eq(state.turn, 2)
end)

t.test("asking takes all they have, and asks again", function()
	local state = Rules.new(1, 1)
	state.hands = { { card(5, 1), card(9, 1) }, { card(5, 2), card(5, 3), card(2, 1) } }
	state.deck = { card(3, 1) }
	local events = Rules.apply(state, 1, { rank = 5 }, 0)
	t.eq(events[1].count, 2)
	t.eq(state.turn, 1)
	t.eq(#state.hands[1], 4)
end)

t.test("go fish: the card is the drawer's secret unless it is the one asked for", function()
	local state = Rules.new(1, 1)
	state.hands = { { card(5, 1) }, { card(2, 1) } }
	state.deck = { card(3, 1), card(8, 1) }
	local events = Rules.apply(state, 1, { rank = 5 }, 0)
	for _, event in events do
		if event.kind == "draw" and event.card then
			t.eq(event.only, 1)
		end
	end
	t.eq(state.turn, 2)

	state.hands = { { card(5, 1) }, { card(2, 1) } }
	state.deck, state.turn = { card(5, 4) }, 1
	events = Rules.apply(state, 1, { rank = 5 }, 0)
	t.ok(events[1].again)
	t.eq(state.turn, 1)
end)

t.test("four make a set, and an empty hand is filled from the pond", function()
	local state = Rules.new(1, 1)
	state.hands = { { card(5, 1), card(5, 2), card(5, 3) }, { card(5, 4) } }
	state.deck = {}
	for rank = 6, 8 do
		table.insert(state.deck, card(rank, 1))
	end
	Rules.apply(state, 1, { rank = 5 }, 0)
	t.eq(state.books[1], { 5 })
	t.ok(#state.hands[1] + #state.hands[2] == 3 and #state.deck == 0)
	t.ok(#state.hands[state.turn] > 0, "whoever is to ask holds something")
end)

t.test("only what you hold may be asked, and their hand is never sent", function()
	local state = Rules.new(9, 1)
	t.rejectsHostile(Rules, state, 1)
	for rank = 1, 13 do
		local held = Rules.holds(state.hands[1], rank) > 0
		t.eq(Rules.validate(state, 1, { rank = rank }, 0), held)
		t.ok(not Rules.validate(state, 2, { rank = rank }, 0), "not their turn")
	end
	local view = Rules.view(state, 1)
	t.eq(view.theirs, #state.hands[2])
	t.eq(view.hands, nil)
	t.eq(view.known, nil)
	for _, each in view.hand do
		t.ok(table.find(state.hands[1], each) ~= nil)
	end
	t.ok(Rules.validate(state, 1, Rules.timeout(state, 1), 0))
end)

t.test("CPU games all end with thirteen sets and every card accounted for", function()
	for seed = 1, 200 do
		local result = t.playout(Rules, Cpu, { "medium", "hard" }, seed, nil, nil, function(state)
			t.eq(cards(state), 52)
		end)
		t.eq(result.score[1] + result.score[2], 13)
	end
end)

t.done()
