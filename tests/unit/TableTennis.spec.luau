local t = require("./t")
local Rules = require("../../src/shared/Games/TableTennis/Rules")
local Cpu = require("../../src/shared/Games/TableTennis/Cpu")
local Rng = require("../../src/shared/Rng")

local function served()
	local state = Rules.new(1, 1)
	Rules.apply(state, 1, { n = state.n, x = 0.5 }, 1)
	return state
end

t.test("only the server serves, and it is served for them if they wait", function()
	local state = Rules.new(1, 1)
	t.ok(not Rules.validate(state, 2, { n = state.n, x = 0.5 }, 1))
	t.ok(Rules.validate(state, 1, { n = state.n, x = 0.5 }, 1))
	t.eq(#Rules.tick(state, Rules.SERVE_WAIT - 0.1), 0)
	t.eq(Rules.tick(state, Rules.SERVE_WAIT)[1].kind, "serve")
	t.eq(state.ball.to, 2)
end)

t.test("a swing on time and in place returns the ball", function()
	local state = served()
	local ball = state.ball
	local action = { n = state.n, x = ball.x, at = ball.at + 0.1 }
	t.ok(Rules.validate(state, 2, action, ball.at + 0.15))
	t.eq(Rules.apply(state, 2, action, ball.at + 0.15)[1].kind, "hit")
	t.eq(state.ball.to, 1)
	t.eq(state.ball.at, ball.at + 0.15 + Rules.flight(1, false), "timed from the server hearing of it")
end)

t.test("a slow connection still counts, but a swing cannot be dated at will", function()
	local state = served()
	local at = state.ball.at
	local action = { n = state.n, x = state.ball.x, at = at }
	t.ok(Rules.validate(state, 2, action, at + Rules.LATE - 0.05), "late message, swung on time")
	t.ok(not Rules.validate(state, 2, action, at + Rules.LATE + 0.05), "too old")
	t.ok(not Rules.validate(state, 2, action, at - Rules.AHEAD - 0.05), "from the future")
	t.eq(#Rules.tick(state, at + Rules.HIT + Rules.LATE - 0.05), 0, "a miss waits for it")
	t.eq(Rules.tick(state, at + Rules.HIT + Rules.LATE + 0.05)[1].kind, "point")
	t.eq(state.score[1], 1)
end)

t.test("too early, too late or out of reach loses the point, once", function()
	for _, case in { { -0.3, 0 }, { 0.3, 0 }, { 0, Rules.REACH + 0.05 } } do
		local state = served()
		local ball = state.ball
		local x = if ball.x > 0.5 then ball.x - case[2] else ball.x + case[2]
		local action = { n = state.n, x = x, at = ball.at + case[1] }
		t.eq(Rules.apply(state, 2, action, ball.at + case[1])[1].kind, "point")
		t.eq(state.score[1], 1)
		t.ok(not Rules.validate(state, 2, action, ball.at + case[1]), "no second go")
	end
end)

t.test("rubbish is refused without an error", function()
	local state = served()
	local at = state.ball.at
	for _, bad in
		{
			5,
			{},
			{ n = state.n },
			{ n = state.n, x = 0 / 0, at = at },
			{ n = state.n, x = 2, at = at },
			{ n = state.n, x = 0.5, at = "now" },
			{ n = state.n + 1, x = 0.5, at = at },
		}
	do
		t.ok(not Rules.validate(state, 2, bad, at))
	end
	t.ok(not Rules.validate(state, 1, { n = state.n, x = 0.5, at = at }, at), "not their ball")
end)

t.test("the computer plays whole games to the end at every level, and harder is better", function()
	local function game(one: string, two: string, seed: number): number
		local state = Rules.new(seed, 1 + seed % 2)
		local rngs = { Rng.new(seed), Rng.new(seed + 99) }
		local levels = { one, two }
		local now = 0
		local due: { any } = { nil, nil }
		for _ = 1, 40000 do
			for seat = 1, 2 do
				if due[seat] == nil then
					local wait, action = Cpu.next(state, seat, levels[seat], rngs[seat], now)
					due[seat] = { at = now + wait, action = action }
				end
				if now >= due[seat].at then
					local action = due[seat].action
					due[seat] = nil
					if action and Rules.validate(state, seat, action, now) then
						Rules.apply(state, seat, action, now)
					end
				end
			end
			Rules.tick(state, now)
			local result = Rules.result(state)
			if result then
				return result.winner
			end
			now += 0.05
		end
		error("the game did not end")
	end
	for _, level in { "easy", "medium", "hard" } do
		game(level, level, 5)
	end
	local won = 0
	for seed = 1, 20 do
		won += if game("hard", "easy", seed) == 1 then 1 else 0
	end
	t.ok(won >= 15, "hard won " .. won .. " of 20 against easy")
end)

t.test("nobody touching anything still ends the game", function()
	local state = Rules.new(3, 1)
	local now = 0
	while not Rules.result(state) do
		Rules.tick(state, now)
		now += 0.2
		assert(now < 600, "never ended")
	end
end)

t.done()
