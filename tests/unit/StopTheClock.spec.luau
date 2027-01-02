local Cpu = require("../../src/shared/Games/StopTheClock/Cpu")
local Rules = require("../../src/shared/Games/StopTheClock/Rules")
local t = require("./t")

local function running(seed)
	local s = Rules.new(seed, 1)
	Rules.tick(s, Rules.READY)
	t.eq(s.phase, "run")
	return s
end

t.test("closest wins, and the other stop stays hidden", function()
	local s = running(1)
	local at = s.target
	Rules.apply(s, 1, { round = 1, at = at }, Rules.READY + at + 0.1)
	t.eq(s.stops[1], at)
	t.eq(Rules.view(s, 2).theirs, -1)
	t.ok(not Rules.validate(s, 1, { round = 1, at = at }, Rules.READY + at + 0.2), "one press")
	Rules.apply(s, 2, { round = 1, at = at + 0.5 }, Rules.READY + at + 0.5)
	t.eq(s.phase, "reveal")
	t.eq(s.winner, 1)
	t.eq(Rules.view(s, 2).theirs, at)
end)

t.test("a claimed time is only believed within the lag allowed", function()
	local s = running(2)
	-- honest, over a slow line
	Rules.apply(s, 1, { round = 1, at = 5 }, Rules.READY + 5.3)
	t.eq(s.stops[1], 5)
	-- far behind the server, or ahead of it: the server's reading counts
	Rules.apply(s, 2, { round = 1, at = s.target }, Rules.READY + s.target + 2)
	t.eq(s.stops[2], math.round((s.target + 2) * 100) / 100)
end)

t.test("never pressing loses the round", function()
	local s = running(3)
	Rules.apply(s, 2, { round = 1, at = 1 }, Rules.READY + 1)
	Rules.tick(s, Rules.READY + s.target + Rules.OVER)
	t.eq(s.winner, 2)
end)

t.test("hostile input and full matches", function()
	t.rejectsHostile(Rules, running(1), 1)
	for _, level in { "easy", "medium", "hard" } do
		for seed = 1, 10 do
			t.ok(t.playout(Rules, Cpu, { level, "medium" }, seed))
		end
	end
	local hard = 0
	for seed = 1, 100 do
		local result = t.playout(Rules, Cpu, { "hard", "easy" }, seed)
		hard += if result.winner == 1 then 1 else 0
	end
	t.ok(hard > 75, "hard won only " .. hard)
end)

t.test("practice: one stopper plays every round for points", function()
	local state = Rules.new(5, 1, { solo = true })
	local now = 0
	for round = 1, state.total do
		now += Rules.READY
		Rules.tick(state, now)
		local at = state.target
		Rules.apply(state, 1, { round = round, at = at }, now + at)
		t.eq(state.phase, "reveal")
		now += at + Rules.REVEAL
		Rules.tick(state, now)
	end
	t.eq((Rules.result(state) :: any).score[1], 500)
end)

t.done()
