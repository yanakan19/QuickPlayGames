local Cpu = require("../../src/shared/Games/Hangman/Cpu")
local Rules = require("../../src/shared/Games/Hangman/Rules")
local Words = require("../../src/shared/Games/WordRescue/Words")
local t = require("./t")

local function one()
	return Rules.new(5, 1, { rounds = 1 })
end

local function send(s, seat, letter, now)
	t.ok(Rules.validate(s, seat, { letter = letter }, now), "refused " .. letter)
	return Rules.apply(s, seat, { letter = letter }, now)
end

local function split(word)
	local good, bad = {}, {}
	for c in string.gmatch("abcdefghijklmnopqrstuvwxyz", ".") do
		if not string.find(word, c, 1, true) then
			table.insert(bad, c)
		end
	end
	for c in string.gmatch(word, ".") do
		if not table.find(good, c) then
			table.insert(good, c)
		end
	end
	return good, bad
end

t.test("fewer wrong letters beats a faster solve", function()
	local s = one()
	local good, bad = split(Words[s.pick].word)
	send(s, 1, bad[1], 1)
	for _, c in good do
		send(s, 1, c, 2)
	end
	t.eq(Rules.result(s), nil, "they can still do better")
	for _, c in good do
		send(s, 2, c, 30)
	end
	t.eq(Rules.result(s).winner, 2)
end)

t.test("ends once the solver cannot be matched; petals run out at six", function()
	local s = one()
	local good = split(Words[s.pick].word)
	for _, c in good do
		send(s, 1, c, 2)
	end
	t.eq(Rules.result(s).winner, 1)
	s = one()
	local _, bad = split(Words[s.pick].word)
	for i = 1, 6 do
		send(s, 1, bad[i], 1)
	end
	t.ok(not Rules.validate(s, 1, { letter = bad[7] }, 1))
end)

t.test("the word and their letters are never sent early", function()
	local s = one()
	local good = split(Words[s.pick].word)
	local events = send(s, 2, good[1], 1)
	for _, e in events do
		t.ok(e.only == 1 and e.letter == nil or e.only == 2)
	end
	local view = Rules.view(s, 1)
	t.ok(view.word == nil and view.hit == "" and view.theirFound >= 1)
	t.serialisable(view, "view")
	t.rejectsHostile(Rules, s, 1)
end)

t.test("every word suits the screen", function()
	for _, entry in Words do
		t.ok(#entry.word <= 9 and string.find(entry.word, "^%l+$"), entry.word)
	end
end)

t.test("full matches", function()
	for _, level in { "easy", "medium", "hard" } do
		for seed = 1, 10 do
			t.ok(t.playout(Rules, Cpu, { level, "medium" }, seed))
			t.ok(t.playout(Rules, Cpu, { level, "medium" }, seed, nil, { rounds = 1 }))
		end
	end
end)

t.done()
