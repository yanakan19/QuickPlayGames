local Cpu = require("../../src/shared/Games/SnakesAndLadders/Cpu")
local Rules = require("../../src/shared/Games/SnakesAndLadders/Rules")
local t = require("./t")

local function roll(s, seat)
	t.ok(Rules.validate(s, seat, { roll = true }, 0))
	return Rules.apply(s, seat, { roll = true }, 0)[1]
end

t.test("moves, ladders, snakes, sixes", function()
	local seen = {}
	for seed = 1, 300 do
		local s = Rules.new(seed * 7919113, 1)
		s.at = { 10, 0 }
		local e = roll(s, 1)
		t.eq(e.to, 10 + e.die)
		t.eq(s.at[1], Rules.LADDERS[e.to] or Rules.SNAKES[e.to] or e.to)
		t.eq(s.turn, if e.die == 6 then 1 else 2)
		t.ok(e.pause >= Rules.DIE + e.die * Rules.HOP)
		seen[e.die] = true
		if e.to == 16 then
			t.eq(s.at[1], 6)
		end
	end
	for die = 1, 6 do
		t.ok(seen[die])
	end
end)

t.test("exact finish", function()
	for seed = 1, 100 do
		local s = Rules.new(seed, 1)
		s.at = { 97, 0 }
		local e = roll(s, 1)
		if e.die == 3 then
			t.eq(Rules.result(s).winner, 1)
		elseif e.die > 3 then
			t.eq(s.at[1], 97)
			t.eq(e.final, 97)
		end
	end
end)

t.test("no snake or ladder chains", function()
	for _, map in { Rules.LADDERS, Rules.SNAKES } do
		for from, to in map do
			t.ok(not Rules.LADDERS[to] and not Rules.SNAKES[to], "chain at " .. from)
		end
	end
	for foot, top in Rules.LADDERS do
		t.ok(top > foot and not Rules.SNAKES[foot])
	end
	for head, tail in Rules.SNAKES do
		t.ok(tail < head)
	end
end)

t.test("hostile input and full matches", function()
	t.rejectsHostile(Rules, Rules.new(1, 1), 1)
	for _, level in { "easy", "medium", "hard" } do
		for seed = 1, 20 do
			t.ok(t.playout(Rules, Cpu, { level, level }, seed))
		end
	end
end)

t.done()
