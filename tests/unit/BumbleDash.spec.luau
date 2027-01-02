local Cpu = require("../../src/shared/Games/BumbleDash/Cpu")
local Rules = require("../../src/shared/Games/BumbleDash/Rules")
local t = require("./t")

t.test("every gap is on screen and wide enough for the bee", function()
	for seed = 1, 300 do
		for i = 1, 90 do
			local top, bottom = Rules.gap(seed, i)
			t.ok(top > 10 and bottom < Rules.GROUND - 10, `gap {top} {bottom}`)
			t.ok(bottom - top >= 44)
		end
	end
end)

t.test("left alone it hovers, then falls to the ground", function()
	local state = Rules.new(1, 1, { solo = true })
	Rules.tick(state, Rules.HOVER + 0.5)
	t.ok(not state.players[1].out)
	Rules.tick(state, 5)
	t.ok(state.players[1].out)
	t.eq(Rules.result(state).score[1], 0)
	t.eq(Rules.best(state, 1), nil)
end)

t.test("the screen and the server judge the same flight", function()
	local mine, theirs = Rules.new(4, 1), Rules.new(4, 1)
	local now = 0
	while not mine.players[1].out and now < 30 do
		now += 1 / 30
		local _, action = Cpu.next(mine, 1, "hard", nil, now)
		if action then
			t.ok(Rules.validate(mine, 1, action, now))
			Rules.apply(mine, 1, action, now)
			t.ok(Rules.validate(theirs, 1, action, now + 0.2), "the server hears it later")
			Rules.apply(theirs, 1, action, now + 0.2)
		end
		Rules.advance(mine.players[1], mine.seed, now)
		Rules.tick(theirs, now)
	end
	Rules.tick(theirs, now + 0.6)
	t.eq(theirs.players[1].passed, mine.players[1].passed)
	t.eq(theirs.players[1].out, mine.players[1].out)
	t.ok(mine.players[1].passed >= 3, "got " .. mine.players[1].passed)
end)

t.test("stale, early, hurried and hostile flaps are refused", function()
	local state = Rules.new(1, 1)
	t.rejectsHostile(Rules, state, 1)
	t.ok(not Rules.validate(state, 1, { at = 1 }, 2), "too old")
	t.ok(not Rules.validate(state, 1, { at = 2 }, 1), "from the future")
	t.ok(Rules.validate(state, 1, { at = 1 }, 1))
	Rules.apply(state, 1, { at = 1 }, 1)
	t.ok(not Rules.validate(state, 1, { at = 1.02 }, 1.02), "too soon")
	t.ok(not Rules.validate(Rules.new(1, 1, { solo = true }), 2, { at = 1 }, 1))
end)

t.test("harder computers fly further", function()
	local total = { easy = 0, medium = 0, hard = 0 }
	for seed = 1, 30 do
		for _, level in { "easy", "medium", "hard" } do
			local state = Rules.new(seed * 17, 1, { solo = true })
			local now = 0
			while not Rules.result(state) do
				now += 1 / 30
				local _, action = Cpu.next(state, 1, level, nil, now)
				if action and Rules.validate(state, 1, action, now) then
					Rules.apply(state, 1, action, now)
				end
				Rules.advance(state.players[1], state.seed, now)
				if now >= Rules.duration then
					Rules.finish(state, now)
				end
			end
			total[level] += state.players[1].passed
		end
	end
	print(total.easy / 30, total.medium / 30, total.hard / 30)
	t.ok(total.easy < total.medium and total.medium < total.hard)
end)

t.done()
