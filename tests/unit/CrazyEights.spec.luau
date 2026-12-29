local Cpu = require("../../src/shared/Games/CrazyEights/Cpu")
local Rules = require("../../src/shared/Games/CrazyEights/Rules")
local t = require("./t")

-- circles 1-13, squares 14-26, triangles 27-39, stars 40-52
local function dealt(mine, theirs, top)
	local s = Rules.new(1, 1)
	s.hands = { mine, theirs }
	s.pile = { top }
	s.suit = Rules.suit(top)
	return s
end

t.test("seven each, and the other hand is never shown", function()
	local s = Rules.new(3, 1)
	local view = Rules.view(s, 1)
	t.eq(#view.hand, 7)
	t.eq(view.theirCount, 7)
	t.ok(view.deck == nil and view.hands == nil)
	t.ok(Rules.rank(view.top) ~= 8)
	t.serialisable(view, "view")
	t.rejectsHostile(Rules, s, 1)
end)

t.test("suit or number, eights wild with a chosen suit", function()
	local s = dealt({ 3, 14 + 4, 8, 27 + 5 }, { 40, 41 }, 5) -- 5 of circles
	t.ok(Rules.validate(s, 1, { play = 3 }, 0))
	t.ok(Rules.validate(s, 1, { play = 18 }, 0), "same number")
	t.ok(not Rules.validate(s, 1, { play = 32 }, 0))
	t.ok(not Rules.validate(s, 1, { play = 8 }, 0), "an eight needs a suit")
	t.ok(not Rules.validate(s, 1, { play = 8, suit = 5 }, 0))
	t.ok(not Rules.validate(s, 1, { draw = true }, 0), "not stuck")
	t.ok(not Rules.validate(s, 2, { play = 40 }, 0), "not their turn")
	local events = Rules.apply(s, 1, { play = 8, suit = 4 }, 0)
	t.eq(events[1].kind, "play")
	t.ok(events[1].pause > 0)
	t.eq(s.suit, 4)
	t.ok(Rules.validate(s, 2, { play = 40 }, 0))
end)

t.test("drawing when stuck", function()
	local s = dealt({ 27 + 5 }, { 40 }, 5)
	s.deck = { 2, 45 } -- 45 does not fit, 2 does
	t.ok(Rules.validate(s, 1, { draw = true }, 0))
	Rules.apply(s, 1, { draw = true }, 0)
	t.eq(s.turn, 2, "a card that does not fit passes the turn")
	s.turn = 1
	s.hands[1] = { 32 }
	Rules.apply(s, 1, { draw = true }, 0)
	t.eq(s.turn, 1, "a card that fits may be played")
	t.ok(Rules.validate(s, 1, { play = 2 }, 0))
	-- an empty deck takes back the pile
	s.turn, s.hands[1], s.deck, s.pile = 1, { 32 }, {}, { 44, 45, 5 }
	Rules.apply(s, 1, { draw = true }, 0)
	t.eq(#s.pile, 1)
	t.eq(#s.deck, 1)
end)

t.test("first out wins, and timeout plays a legal move", function()
	local s = dealt({ 3 }, { 40 }, 5)
	t.ok(Rules.validate(s, 1, Rules.timeout(s, 1), 0))
	Rules.apply(s, 1, { play = 3 }, 0)
	t.eq(Rules.result(s).winner, 1)
end)

t.test("every level finishes", function()
	for _, level in { "easy", "medium", "hard" } do
		for seed = 1, 30 do
			t.ok(t.playout(Rules, Cpu, { level, "medium" }, seed))
		end
	end
end)

t.done()
