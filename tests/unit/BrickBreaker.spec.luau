local Cpu = require("../../src/shared/Games/BrickBreaker/Cpu")
local Rules = require("../../src/shared/Games/BrickBreaker/Rules")
local t = require("./t")

t.test("both get the same wall, the same from either side", function()
	for seed = 1, 500 do
		local state = Rules.new(seed, 1)
		t.eq(state.players[1].wall, state.players[2].wall)
		local standing = 0
		for i, brick in state.players[1].wall do
			local col = (i - 1) % Rules.COLS
			t.eq(brick, state.players[1].wall[i - col + Rules.COLS - 1 - col])
			standing += if brick then 1 else 0
		end
		t.eq(standing, state.total)
		t.ok(standing >= 24)
	end
end)

t.test("every flight comes back down, inside the field", function()
	for seed = 1, 100 do
		local state = Rules.new(seed, 1)
		for _ = 1, 8 do
			local flight = Rules.flight(state.players[1], state.total)
			t.ok(flight.time > 0.3 and flight.time < 20, "flight " .. flight.time)
			for _, point in flight.path do
				t.ok(point.x >= 0 and point.x <= Rules.W and point.y >= 0 and point.y <= Rules.H)
			end
			Rules.land(state.players[1], seed, state.total, math.clamp(flight.x + 6, 12, 88))
		end
	end
end)

t.test("a catch keeps the pace, a miss waits, and hits are counted as they happen", function()
	local state = Rules.new(3, 1)
	local down = Rules.down(state, 1)
	local x = math.clamp(Rules.flight(state.players[1], state.total).x, 12, 88)
	t.ok(not Rules.validate(state, 1, { n = 0, x = x }, down - 1), "too soon")
	t.ok(not Rules.validate(state, 1, { n = 0, x = x }, down + 1), "too late")
	t.ok(not Rules.validate(state, 1, { n = 1, x = x }, down), "not this landing")
	t.ok(Rules.validate(state, 1, { n = 0, x = x }, down))
	Rules.tick(state, down - 0.01)
	local struck = state.players[1].broken
	t.ok(struck > 0)
	Rules.apply(state, 1, { n = 0, x = x }, down)
	t.eq(state.players[1].t0, down)
	t.eq(state.players[1].broken, struck)
	-- nothing heard: the next ball is served a little later
	local second = Rules.down(state, 1)
	Rules.tick(state, second + 0.7)
	t.eq(state.players[1].n, 2)
	t.ok(state.players[1].t0 > second + 1)
end)

t.test("a paddle cannot leap", function()
	local state = Rules.new(5, 1)
	local down = Rules.down(state, 1)
	state.players[1].seen = down - 0.05
	state.players[1].paddle = 12
	t.ok(not Rules.validate(state, 1, { n = 0, x = 80 }, down))
	t.ok(Rules.validate(state, 1, { n = 0, x = 20 }, down))
end)

t.test("rubbish is refused", function()
	local state = Rules.new(2, 1)
	t.rejectsHostile(Rules, state, 1)
	for _, action in { { n = 0, x = 0 / 0 }, { n = 0, x = "50" }, { n = 0, x = 500 } } :: { any } do
		t.ok(not Rules.validate(state, 1, action, Rules.down(state, 1)))
	end
end)

t.test("CPU games finish, and hard beats easy", function()
	local wins = 0
	for seed = 1, 12 do
		local result = t.playout(Rules, Cpu, { "easy", "hard" }, seed * 31)
		wins += if result.winner == 2 then 1 else 0
	end
	t.ok(wins >= 10, "hard won " .. wins)
end)

t.test("practice: no ball is served to the empty seat", function()
	local state = Rules.new(3, 1, { solo = true })
	for now = 1, 60 do
		Rules.tick(state, now)
	end
	t.ok(state.players[1].n > 0)
	t.eq(state.players[2].n, 0)
	t.ok(not Rules.result(state))
end)

t.done()
