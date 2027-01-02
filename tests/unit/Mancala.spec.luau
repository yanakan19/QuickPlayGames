--!strict
local t = require("./t")
local Rules = require("../../src/shared/Games/Mancala/Rules")
local Cpu = require("../../src/shared/Games/Mancala/Cpu")
local Rng = require("../../src/shared/Rng")

local function position(pits: { number }, turn: number?)
	local s = Rules.new(1, turn or 1)
	s.pits = pits
	return s
end

local function total(pits: { number }): number
	local n = 0
	for _, stones in pits do
		n += stones
	end
	return n
end

t.test("four stones a pit, none in the stores", function()
	local s = Rules.new(1, 2)
	t.eq(s.pits, { 4, 4, 4, 4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 0 })
	t.eq(Rules.turn(s), 2)
end)

t.test("ending in your store gives another turn", function()
	local s = Rules.new(1, 1)
	local events = Rules.apply(s, 1, { pit = 3 }, 0)
	t.eq(events[1].move.path, { 4, 5, 6, 7 })
	t.eq(s.pits[7], 1)
	t.eq(Rules.turn(s), 1)
	Rules.apply(s, 1, { pit = 1 }, 0)
	t.eq(Rules.turn(s), 2)
end)

t.test("seat 2 counts its own pits and skips the other store", function()
	local s = position({ 1, 1, 1, 1, 1, 1, 0, 1, 1, 1, 1, 1, 9, 0 }, 2)
	local events = Rules.apply(s, 2, { pit = 6 }, 0)
	t.eq(events[1].move.path, { 14, 1, 2, 3, 4, 5, 6, 8, 9 })
	t.eq(s.pits[7], 0)
end)

t.test("landing in your own empty pit captures the pit opposite", function()
	local s = position({ 1, 0, 1, 0, 0, 0, 0, 2, 2, 2, 2, 5, 2, 0 })
	local events = Rules.apply(s, 1, { pit = 1 }, 0)
	t.eq(events[1].move.captured, { pit = 2, opposite = 12, count = 6 })
	t.eq(s.pits[7], 6)
	t.eq(s.pits[2], 0)
	t.eq(s.pits[12], 0)
	t.eq(Rules.turn(s), 2)
end)

t.test("nothing opposite, nothing captured", function()
	local s = position({ 1, 0, 1, 0, 0, 0, 0, 2, 2, 2, 2, 0, 2, 0 })
	Rules.apply(s, 1, { pit = 1 }, 0)
	t.eq(s.pits[2], 1)
	t.eq(s.pits[7], 0)
end)

t.test("an empty row ends it and the rest go to their owner", function()
	local s = position({ 0, 0, 0, 0, 0, 1, 20, 1, 2, 3, 0, 0, 0, 21 })
	local events = Rules.apply(s, 1, { pit = 6 }, 0)
	t.eq(events[1].move.again, false)
	t.eq(s.pits, { 0, 0, 0, 0, 0, 0, 21, 0, 0, 0, 0, 0, 0, 27 })
	t.eq(Rules.result(s), { winner = 2, reason = "stones", score = { 21, 27 } })
	t.ok(not Rules.validate(s, 1, { pit = 1 }, 0))
end)

t.test("a capture that empties both rows still ends it", function()
	local s = position({ 0, 0, 0, 1, 0, 0, 20, 0, 0, 0, 0, 0, 0, 20 })
	s.pits[9] = 7
	Rules.apply(s, 1, { pit = 4 }, 0)
	t.ok(s.done)
	t.eq(total(s.pits), 48)
end)

t.test("level stores are a draw", function()
	local s = position({ 0, 0, 0, 0, 0, 1, 23, 0, 0, 0, 0, 0, 1, 23 })
	Rules.apply(s, 1, { pit = 6 }, 0)
	t.eq((Rules.result(s) :: any).winner, 0)
end)

t.test("bad moves are refused", function()
	local s = Rules.new(1, 1)
	t.rejectsHostile(Rules, s, 1)
	t.ok(not Rules.validate(s, 2, { pit = 1 }, 0), "out of turn")
	for _, pit in { 0, 7, 1.5, "1", 0 / 0 } :: { any } do
		t.ok(not Rules.validate(s, 1, { pit = pit }, 0))
	end
	s.pits[1] = 0
	t.ok(not Rules.validate(s, 1, { pit = 1 }, 0), "empty pit")
end)

t.test("whole games keep 48 stones, within the pause limit", function()
	for seed = 1, 100 do
		local s = Rules.new(seed, 1)
		local moves = 0
		while not s.done do
			local action = Rules.timeout(s, s.turn)
			t.eq(Rules.timeout(s, s.turn), action)
			t.ok(Rules.validate(s, s.turn, action, 0))
			local events = Rules.apply(s, s.turn, action, 0)
			t.ok(events[1].pause < 8, "too long to show")
			t.eq(total(s.pits), 48)
			moves += 1
			t.ok(moves < 400, "does not end")
		end
		t.serialisable(Rules.view(s, 2))
	end
end)

t.test("best of three is offered", function()
	local s = Rules.new(1, 1, { rounds = 3 })
	t.eq(Rules.view(s, 1).series.total, 3)
end)

-- A sensible person: takes another turn or a capture when there is one, and
-- otherwise tries not to leave the opponent a big capture.
local function person(s: any, seat: number, rng: any): any
	local best, choices = -math.huge, {}
	for pit = 1, 6 do
		if s.pits[Rules.index(seat, pit)] > 0 then
			local after = table.clone(s.pits)
			local move = Rules.sow(after, seat, pit)
			local value = if move.again then 10 else 0
			value += if move.captured then move.captured.count else 0
			if not move.again then
				local worst = 0
				for reply = 1, 6 do
					if after[Rules.index(3 - seat, reply)] > 0 then
						local back = Rules.sow(table.clone(after), 3 - seat, reply)
						worst = math.max(worst, if back.captured then back.captured.count else 0)
					end
				end
				value -= worst * 0.3
			end
			value += rng:range(0, 2)
			if value > best then
				best, choices = value, { pit }
			end
		end
	end
	return { pit = choices[1] }
end

local function rate(level: string, matches: number): number
	local won = 0
	for seed = 1, matches do
		local rng = Rng.new(seed * 101)
		local seat = 1 + seed % 2
		local s = Rules.new(seed, 1 + (seed // 2) % 2)
		while not s.done do
			local action
			if s.turn == seat then
				local _, chosen = Cpu.next(s, seat, level, rng, 0)
				action = chosen
			else
				action = person(s, s.turn, rng)
			end
			t.ok(Rules.validate(s, s.turn, action, 0))
			Rules.apply(s, s.turn, action, 0)
		end
		won += if s.winner == seat then 1 elseif s.winner == 0 then 0.5 else 0
	end
	return won / matches * 100
end

t.test("levels win about a quarter, half and three quarters", function()
	local n = 40
	local easy, medium, hard = rate("easy", n), rate("medium", n), rate("hard", n)
	print(`mancala vs a sensible player: easy {easy}%, medium {medium}%, hard {hard}%`)
	t.ok(easy > 10 and easy < 40, "easy " .. easy)
	t.ok(medium > 35 and medium < 65, "medium " .. medium)
	t.ok(hard > 60 and hard < 90, "hard " .. hard)
end)

t.done()
