local Cpu = require("../../src/shared/Games/Basketball/Cpu")
local Rules = require("../../src/shared/Games/Basketball/Rules")
local Rng = require("../../src/shared/Rng")
local t = require("./t")

local function perfect(s)
	return { n = s.taken, aim = s.hoop.x, power = Rules.need(s.hoop.far) }
end

t.test("moves: hostile input, turns and the number of the ball", function()
	local s = Rules.new(3, 1)
	t.rejectsHostile(Rules, s, 1)
	t.ok(Rules.validate(s, 1, perfect(s), 1))
	t.ok(not Rules.validate(s, 2, perfect(s), 1), "not their turn")
	for _, bad in { { n = 1 }, { aim = 2 }, { aim = 0 / 0 }, { power = -0.1 }, { power = "1" } } do
		local move = perfect(s)
		for k, v in bad do
			move[k] = v
		end
		t.ok(not Rules.validate(s, 1, move, 1))
	end
end)

t.test("judging: in, short, long, wide, off the board", function()
	local hoop = { x = 0.3, far = 0.5 }
	local need = Rules.need(0.5)
	t.eq((Rules.judge(hoop, 0.3, need)), "swish")
	t.eq((Rules.judge(hoop, 0.3 + Rules.RIM * 0.9, need)), "in")
	t.eq((Rules.judge(hoop, 0.3, need + Rules.DEEP * 1.6)), "board")
	t.eq((Rules.judge(hoop, 0.3, need - Rules.DEEP * 1.5)), "rim")
	t.eq((Rules.judge(hoop, 0.3, need - 0.3)), "short")
	t.eq((Rules.judge(hoop, 0.3, need + 0.3)), "long")
	t.eq((Rules.judge(hoop, -0.5, need)), "left")
	t.eq((Rules.judge(hoop, 0.9, need)), "right")
end)

t.test("a game: same hoop for both, it moves, a level game goes on", function()
	local s = Rules.new(9, 2, { rounds = 5 })
	local seen = {}
	while not s.done do
		local hoop = s.hoop
		Rules.apply(s, s.turn, perfect(s), 1)
		t.eq(s.turn, if s.done then 0 else 1)
		t.ok(s.hoop == hoop, "same hoop for the second of a pair")
		Rules.apply(s, s.turn, perfect(s), 1)
		table.insert(seen, hoop.far)
	end
	t.eq(#seen, 5 + Rules.EXTRA)
	t.eq(Rules.result(s), { winner = 0, reason = "baskets", score = { 15, 15 } })
	t.ok(seen[8] > seen[1])
	local v = Rules.view(s, 1)
	t.eq(v.seed, nil)
	t.serialisable(v)
	s = Rules.new(9, 1, { rounds = 5 })
	for i = 1, 10 do
		Rules.apply(s, s.turn, if s.turn == 1 then perfect(s) else Rules.timeout(s, 2), 1)
	end
	t.eq(Rules.result(s), { winner = 1, reason = "baskets", score = { 5, 0 } })
end)

t.test("the computer: legal, better by level", function()
	local rate = {}
	for _, level in { "easy", "medium", "hard" } do
		local made, shots, wins = 0, 0, 0
		for seed = 1, 200 do
			local s = Rules.new(seed, 1 + seed % 2)
			local rng = Rng.new(seed)
			while not s.done do
				local seat = s.turn
				-- seat 1 stands in for an ordinary player
				local _, action = Cpu.next(s, seat, if seat == 1 then "medium" else level, rng, 0)
				t.ok(Rules.validate(s, seat, action, 1))
				Rules.apply(s, seat, action, 1)
			end
			made += s.score[2]
			shots += #s.shots[2]
			wins += if s.winner == 2 then 1 elseif s.winner == 0 then 0.5 else 0
		end
		rate[level] = wins / 2
		print(`{level}: makes {made * 100 // shots}%, wins {wins / 2}%`)
	end
	t.ok(rate.easy < rate.medium and rate.medium < rate.hard)
end)

t.done()
