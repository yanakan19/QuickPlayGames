local Cpu = require("../../src/shared/Games/TowerClimb/Cpu")
local Rules = require("../../src/shared/Games/TowerClimb/Rules")
local Rng = require("../../src/shared/Rng")
local t = require("./t")

local function move(s, at)
	Rules.apply(s, s.turn, if at then { n = s.actions, at = at } else { n = s.actions, rest = true }, 1)
end

t.test("moves: hostile input, turns, resting on nothing", function()
	local s = Rules.new(3, 1)
	t.rejectsHostile(Rules, s, 1)
	t.ok(Rules.validate(s, 1, { n = 0, at = 0 }, 1))
	t.ok(not Rules.validate(s, 2, { n = 0, at = 0 }, 1), "not their turn")
	t.ok(not Rules.validate(s, 1, { n = 0, rest = true }, 1), "nothing to keep")
	for _, bad in { { n = 1, at = 0 }, { n = 0, at = 2 }, { n = 0, at = 0 / 0 }, { n = 0, at = "0" } } do
		t.ok(not Rules.validate(s, 1, bad, 1))
	end
end)

t.test("climbing, resting and falling back", function()
	local s = Rules.new(1, 1)
	move(s, 0)
	t.eq(s.height[1], 2)
	move(s, Rules.zone(1) * 0.9)
	t.eq(s.height[1], 3)
	move(s, nil)
	t.eq(s.turn, 2)
	t.eq(s.safe[1], 3)
	move(s, 1)
	t.eq(s.turn, 1)
	move(s, 0)
	move(s, 1)
	t.eq(s.height, { 3, 0 }, "back to the safe ledge")
	t.ok(Rules.zone(3) < Rules.zone(0))
	t.serialisable(Rules.view(s, 1))
end)

t.test("the top: the other gets one turn after the starter", function()
	local s = Rules.new(1, 1, { rounds = 10 })
	for _ = 1, 5 do
		move(s, 0)
	end
	t.eq(s.turn, 2)
	t.ok(not s.done)
	move(s, 1)
	t.eq(Rules.result(s), { winner = 1, reason = "top", score = { 10, 0 } })
	s = Rules.new(1, 1, { rounds = 10 })
	for _ = 1, 10 do
		move(s, 0)
	end
	t.eq(Rules.result(s).winner, 0)
	s = Rules.new(1, 2, { rounds = 10 })
	move(s, 1)
	for _ = 1, 5 do
		move(s, 0)
	end
	t.eq(Rules.result(s).winner, 1, "the second to start wins at once")
end)

t.test("the computer: legal, better by level", function()
	local wins = {}
	for _, level in { "easy", "medium", "hard" } do
		local won = 0
		for seed = 1, 200 do
			local s = Rules.new(seed, 1 + seed % 2)
			local rng = Rng.new(seed)
			while not s.done do
				local seat = s.turn
				local _, action = Cpu.next(s, seat, if seat == 1 then "medium" else level, rng, 0)
				t.ok(Rules.validate(s, seat, action, 1))
				Rules.apply(s, seat, action, 1)
			end
			won += if s.winner == 2 then 1 elseif s.winner == 0 then 0.5 else 0
		end
		wins[level] = won / 2
		print(`{level}: wins {won / 2}%`)
	end
	t.ok(wins.easy < wins.medium and wins.medium < wins.hard)
end)

t.done()
