local Rng = require("../../src/shared/Rng")
local Cpu = require("../../src/shared/Games/ReactionDuel/Cpu")
local Rules = require("../../src/shared/Games/ReactionDuel/Rules")
local t = require("./t")

local function green(s: any, from: number): number
	local now = from
	while s.phase ~= "go" do
		now += 0.2
		Rules.tick(s, now)
	end
	return now
end

local function tap(s: any, seat: number, ms: number, now: number)
	t.ok(Rules.validate(s, seat, { round = s.round, ms = ms }, now), "refused")
	return Rules.apply(s, seat, { round = s.round, ms = ms }, now)
end

t.test("green comes after 1.5 to 5 seconds, differently each round, and is never sent", function()
	for seed = 1, 50 do
		local s = Rules.new(seed, 1, { rounds = 7 })
		t.eq(#s.delays, 7)
		for _, d in s.delays do
			t.ok(d >= 1.5 and d <= 5)
		end
		local view = Rules.view(s, 1)
		t.eq(view.delays, nil)
		t.eq(view.phaseAt, nil)
		t.serialisable(view)
	end
end)

t.test("the faster tap takes the round, theirs hidden until then", function()
	local s = Rules.new(1, 1)
	local g = green(s, 0)
	tap(s, 2, 250, g + 0.4)
	t.eq(Rules.view(s, 1).theirs, 0)
	t.ok(Rules.view(s, 1).theyTapped)
	tap(s, 1, 240, g + 0.5)
	t.eq(s.phase, "result")
	t.eq(s.wins, { 1, 0 })
	t.eq(Rules.view(s, 1).theirs, 250)
	t.eq(Rules.best(s, 2), 250)
end)

t.test("too soon loses at once, and so does under 100 ms", function()
	local s = Rules.new(1, 1)
	t.ok(Rules.validate(s, 1, { round = 1, early = true }, 0.5))
	Rules.apply(s, 1, { round = 1, early = true }, 0.5)
	t.eq(s.wins, { 0, 1 })
	Rules.tick(s, 3.1)
	t.eq(s.phase, "wait")
	local g = green(s, 3.1)
	tap(s, 2, 99, g + 0.3)
	t.eq(s.picks[2], -1)
	t.eq(s.wins, { 1, 1 })
	t.eq(Rules.best(s, 2), nil)
end)

t.test("impossible and hostile times are refused", function()
	local s = Rules.new(1, 1)
	t.rejectsHostile(Rules, s, 1)
	t.ok(not Rules.validate(s, 1, { round = 1, ms = 200 }, 1), "before green")
	local g = green(s, 0)
	for _, ms in { -1, 0 / 0, math.huge, 3001, 600, "200" :: any } do
		t.ok(not Rules.validate(s, 1, { round = 1, ms = ms }, g + 0.3), tostring(ms))
	end
	t.ok(not Rules.validate(s, 1, { round = 2, ms = 200 }, g + 0.3))
	t.ok(not Rules.validate(s, 3, { round = 1, ms = 200 }, g + 0.3))
	tap(s, 1, 200, g + 0.3)
	t.ok(not Rules.validate(s, 1, { round = 1, ms = 150 }, g + 0.4), "twice")
end)

t.test("a slow link costs nothing, holding a time back does", function()
	local s = Rules.new(1, 1)
	local g = green(s, 0)
	tap(s, 1, 220, g + 0.22 + 0.5) -- half a second there and back
	t.eq(s.picks[1], 220)
	tap(s, 2, 150, g + 2)
	t.eq(s.picks[2], 1200)
end)

t.test("no tap loses; nobody is a drawn round; the match ends", function()
	local s = Rules.new(3, 1, { rounds = 3 })
	local now = green(s, 0)
	tap(s, 2, 300, now + 0.4)
	while s.round == 1 do
		now += 0.2
		Rules.tick(s, now)
	end
	t.eq(s.wins, { 0, 1 })
	while not s.done do
		now += 0.2
		Rules.tick(s, now)
		t.ok(now < 60)
	end
	t.eq(Rules.result(s), { winner = 2, reason = "rounds", score = { 0, 1 } })
end)

t.test("first to three of five", function()
	local s = Rules.new(3, 1)
	local now = 0
	for round = 1, 3 do
		now = green(s, now)
		tap(s, 1, 200, now + 0.3)
		tap(s, 2, 300, now + 0.4)
		while s.round == round and not s.done do
			now += 0.2
			Rules.tick(s, now)
		end
	end
	t.eq(Rules.result(s), { winner = 1, reason = "rounds", score = { 3, 0 } })
end)

t.test("practice: five goes, the fastest kept", function()
	local s = Rules.new(3, 1, { solo = true, rounds = 7 })
	t.eq(s.total, 5)
	local now = 0
	for i, ms in { 300, 0, 210, 250, 400 } do
		if ms == 0 then
			Rules.apply(s, 1, { round = i, early = true }, now + 0.5)
			now += 0.5
		else
			now = green(s, now)
			t.ok(not Rules.validate(s, 2, { round = i, ms = ms }, now + 1))
			tap(s, 1, ms, now + ms / 1000 + 0.05)
			now += 1
		end
		while s.round == i and not s.done do
			now += 0.2
			Rules.tick(s, now)
		end
	end
	t.eq(Rules.result(s), { winner = 1, reason = "goes", score = { 210, 0 } })
	t.eq(Rules.best(s, 1), 210)
	t.eq(Rules.view(s, 1).times, { 300, -1, 210, 250, 400 })
end)

-- A sensible person: about 290 ms, sometimes slow, now and then too soon.
local function person(rng: any): number
	if rng:chance(0.03) then
		return -1
	end
	local ms = 290 + (rng:float() + rng:float() + rng:float() - 1.5) * 90
	if rng:chance(0.05) then
		ms += rng:range(50, 250)
	end
	return math.floor(ms)
end

t.test("CPU levels against a person", function()
	local rates = {}
	for _, level in { "easy", "medium", "hard" } do
		local rng = Rng.new(11)
		local score = 0
		local MATCHES = 200
		for match = 1, MATCHES do
			local s = Rules.new(match, 1)
			local now = 0
			while not s.done do
				now = green(s, now)
				local mine = person(rng)
				local wait, action = Cpu.next(s, 2, level, rng, now)
				if mine < 0 then
					Rules.apply(s, 1, { round = s.round, early = true }, now)
				else
					tap(s, 1, mine, now + mine / 1000)
					t.ok(Rules.validate(s, 2, action, now + wait))
					Rules.apply(s, 2, action, now + math.max(wait, mine / 1000))
				end
				local round = s.round
				while s.round == round and not s.done do
					now += 0.2
					Rules.tick(s, now)
				end
			end
			local winner = (Rules.result(s) :: any).winner
			score += if winner == 2 then 1 elseif winner == 0 then 0.5 else 0
		end
		rates[level] = score / MATCHES * 100
		print(`CPU {level} wins {rates[level]}%`)
	end
	t.ok(rates.easy > 12 and rates.easy < 38, "easy")
	t.ok(rates.medium > 38 and rates.medium < 63, "medium")
	t.ok(rates.hard > 63 and rates.hard < 88, "hard")
end)

t.done()
