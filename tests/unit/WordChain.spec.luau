local Cpu = require("../../src/shared/Games/WordChain/Cpu")
local Rules = require("../../src/shared/Games/WordChain/Rules")
local t = require("./t")

local function at(letter)
	local s = Rules.new(1, 1)
	s.letter = letter
	return s
end

t.test("last letter leads, no repeats, real words only", function()
	local s = at("a")
	t.ok(not Rules.validate(s, 1, { word = "zebra" }, 0))
	t.ok(not Rules.validate(s, 1, { word = "aqzx" }, 0))
	t.ok(not Rules.validate(s, 1, { word = "Apple" }, 0))
	t.ok(not Rules.validate(s, 2, { word = "apple" }, 0))
	t.ok(Rules.validate(s, 1, { word = "apple" }, 0))
	local events = Rules.apply(s, 1, { word = "apple" }, 0)
	t.ok(events[1].pause > 0.5)
	t.eq(s.letter, "e")
	t.ok(Rules.validate(s, 2, { word = "eagle" }, 0))
	s.used.eagle = true
	t.ok(not Rules.validate(s, 2, { word = "eagle" }, 0))
end)

t.test("profanity is never a word", function()
	for _, word in { "shit", "fuck", "bitch", "cunt", "piss", "porn", "whore", "slut", "rape" } do
		t.ok(not Rules.validate(at(string.sub(word, 1, 1)), 1, { word = word }, 0), word)
	end
end)

t.test("words get longer, passing costs lives", function()
	t.eq(Rules.shortest(0), 3)
	t.eq(Rules.shortest(10), 4)
	t.eq(Rules.shortest(20), 5)
	local s = at("a")
	for _ = 1, 3 do
		Rules.apply(s, 1, Rules.timeout(s, 1), 0)
		s.turn = 1
	end
	t.eq(Rules.result(s).winner, 2)
end)

t.test("hostile input and full matches", function()
	t.rejectsHostile(Rules, at("a"), 1)
	for _, level in { "easy", "medium", "hard" } do
		for seed = 1, 10 do
			t.ok(t.playout(Rules, Cpu, { level, "medium" }, seed))
		end
	end
end)

t.done()
