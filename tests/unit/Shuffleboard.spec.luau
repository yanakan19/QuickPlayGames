--!strict
local Cpu = require("../../src/shared/Games/Shuffleboard/Cpu")
local Physics = require("../../src/shared/Games/Shuffleboard/Physics")
local Rng = require("../../src/shared/Rng")
local Rules = require("../../src/shared/Games/Shuffleboard/Rules")
local t = require("./t")

local function throw(state: any, power: number?, dx: number?): any
	local shot = { n = state.thrown, x = 0, dx = dx or 0, dy = -1, power = power or 0.3 }
	local len = math.sqrt(shot.dx * shot.dx + 1)
	shot.dx, shot.dy = shot.dx / len, shot.dy / len
	t.ok(Rules.validate(state, state.turn, shot, 0), "refused")
	return Rules.apply(state, state.turn, shot, 0)[1]
end

t.test("zones: rings by distance, sides by the diagonals", function()
	t.eq(Physics.zone(0, -45), 1)
	t.eq(Physics.zone(45, 0), 2)
	t.eq(Physics.zone(0, 30), 3)
	t.eq(Physics.zone(-30, 0), 4)
	t.eq(Physics.zone(1, 10), 5)
	t.eq(Physics.zone(-10, 1), 6)
	t.eq(Physics.zone(0, 50.1), nil)
end)

t.test("the board: facing zones match, one inner pair is 10, new each round", function()
	local seen = {}
	for round = 1, 40 do
		local zones = Rules.layout(9, round)
		t.eq(#zones, 6)
		t.ok((zones[5] == 10) ~= (zones[6] == 10))
		for i = 1, 4 do
			t.ok(zones[i] >= 2 and zones[i] <= 7)
		end
		seen[table.concat(zones, " ")] = true
	end
	local n = 0
	for _ in seen do
		n += 1
	end
	t.ok(n > 20)
end)

t.test("a throw slides as far as its power says, short and long fall off", function()
	local s = Rules.new(1, 1)
	throw(s, Physics.powerFor(Physics.LINE))
	t.eq(#s.pucks, 1)
	t.ok(math.abs(s.pucks[1].y) < 1.5, "stops in the middle: " .. s.pucks[1].y)
	s = Rules.new(1, 1)
	throw(s, 0)
	t.eq(#s.pucks, 0)
	s = Rules.new(1, 1)
	throw(s, 1)
	t.eq(#s.pucks, 0)
end)

t.test("seat 2 throws from the far side; pucks knock each other", function()
	local s = Rules.new(1, 2)
	throw(s, Physics.powerFor(30))
	t.ok(s.pucks[1].y < -25, "from the top")
	local before = s.pucks[1].y
	throw(s, Physics.powerFor(Physics.LINE + 45))
	t.ok(#s.pucks >= 1 and (s.pucks[1].seat ~= 2 or s.pucks[1].y ~= before), "moved")
end)

t.test("turns alternate, the round scores, the one behind throws last", function()
	local s = Rules.new(3, 1)
	local order = {}
	local tally
	for i = 1, 8 do
		table.insert(order, s.turn)
		t.eq(Rules.left(s)[s.turn] > 0, true)
		local event = throw(s, if s.turn == 2 then Physics.powerFor(45) else 0)
		tally = event.tally
	end
	t.eq(order, { 1, 2, 1, 2, 1, 2, 1, 2 })
	t.ok(tally)
	t.eq(tally.points[1], 0)
	t.ok(tally.points[2] > 0)
	t.eq(s.score, tally.points)
	t.eq(s.round, 2)
	t.eq(s.turn, 2, "the leader starts, so seat 1 throws last")
	t.eq(s.pucks, {})
	t.eq(Rules.left(s), { 4, 4 })
end)

t.test("first to the target; both past it, the higher wins; level plays on", function()
	for _, case in { { 25, 24, 0, 1 }, { 50, 60, 55, 1 }, { 75, 90, 90, 0 } } do
		local s = Rules.new(1, 1, { rounds = case[1] })
		t.eq(s.target, case[1])
		s.score = { case[2], case[3] }
		s.thrown = 7
		s.turn = 2
		s.zones = { 2, 2, 2, 2, 10, 10 }
		s.pucks = if case[4] == 0 then {} else { { x = 1, y = 40, seat = 1 } }
		throw(s, 0)
		t.eq(s.winner, case[4])
		t.eq(s.done, case[4] ~= 0)
	end
	t.eq(Rules.new(1, 1, { rounds = 33 }).target, 50)
end)

t.test("a cheater's throws are refused", function()
	local s = Rules.new(1, 1)
	t.rejectsHostile(Rules, s, 1)
	local good = { n = 0, x = 0, dx = 0, dy = -1, power = 0.5 }
	t.ok(Rules.validate(s, 1, good, 0))
	t.ok(not Rules.validate(s, 2, good, 0), "out of turn")
	for key, values in
		{
			n = { 1, -1, 0.5 },
			x = { 60, -60, 0 / 0, math.huge },
			dx = { 0 / 0, 2 },
			dy = { 1, 0, 0 / 0, -0.5 },
			power = { -0.1, 1.1, 0 / 0 },
		}
	do
		for _, value in values do
			local bad: any = table.clone(good)
			bad[key] = value
			t.ok(not Rules.validate(s, 1, bad, 0), key .. " " .. tostring(value))
		end
	end
	s.done = true
	t.ok(not Rules.validate(s, 1, good, 0))
end)

t.test("the view holds no seed and survives sending", function()
	local s = Rules.new(5, 1)
	local event = throw(s, 0.4)
	local view = Rules.view(s, 2)
	t.eq(view.seed, nil)
	t.serialisable(view)
	t.serialisable(event)
end)

t.test("timeout is legal", function()
	local s = Rules.new(1, 2)
	t.ok(Rules.validate(s, 2, Rules.timeout(s, 2), 0))
end)

-- A sensible person: goes for a 10 with room beside it, and is a fair shot.
local PERSON = 9.5
local function person(state: any, seat: number, rng: any): any
	local ten = if state.zones[5] == 10 then { { 0, -13 }, { 0, 13 } } else { { -13, 0 }, { 13, 0 } }
	local side = if seat == 1 then 1 else -1
	local best, room = ten[1], -1
	for _, spot in ten do
		local near = 1000
		for _, puck in state.pucks do
			near = math.min(near, math.abs(puck.x * side - spot[1]) + math.abs(puck.y * side - spot[2]))
		end
		if near > room then
			best, room = spot, near
		end
	end
	local function bell()
		return (rng:float() + rng:float() + rng:float() + rng:float() - 2) * 1.732
	end
	local dx, dy, power = Cpu.throw(0, best[1] + bell() * PERSON, best[2] + bell() * PERSON, 0)
	return { n = state.thrown, x = 0, dx = dx, dy = dy, power = power }
end

local MATCHES = 40
for _, level in { "easy", "medium", "hard" } do
	t.test("CPU " .. level .. " against a sensible player", function()
		local rng = Rng.new(77)
		local wins, rounds = 0, 0
		for seed = 1, MATCHES do
			local s = Rules.new(seed, 1 + seed % 2)
			while not s.done do
				local shot
				if s.turn == 1 then
					shot = person(s, 1, rng)
				else
					local _, chosen = Cpu.next(s, 2, level :: any, rng, 0)
					shot = chosen
				end
				t.ok(Rules.validate(s, s.turn, shot, 0), "illegal")
				Rules.apply(s, s.turn, shot, 0)
			end
			wins += if s.winner == 2 then 1 elseif s.winner == 0 then 0.5 else 0
			rounds += s.round
		end
		local share = wins / MATCHES
		print(`{level}: CPU wins {math.floor(share * 100 + 0.5)}%, {rounds / MATCHES} rounds a match`)
		local goal = if level == "easy" then 0.25 elseif level == "medium" then 0.5 else 0.75
		t.ok(math.abs(share - goal) < 0.2, "off target")
	end)
end

t.done()
