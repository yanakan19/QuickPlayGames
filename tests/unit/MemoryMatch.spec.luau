local Cpu = require("../../src/shared/Games/MemoryMatch/Cpu")
local Rng = require("../../src/shared/Rng")
local Rules = require("../../src/shared/Games/MemoryMatch/Rules")
local t = require("./t")

-- The two cards of a pair, and two that do not match.
local function pairOf(s, cell): number
	for other, symbol in s.cards do
		if other ~= cell and symbol == s.cards[cell] then
			return other
		end
	end
	error("no pair")
end

local function wrongFor(s, cell): number
	for other, symbol in s.cards do
		if symbol ~= s.cards[cell] and s.owner[other] == 0 then
			return other
		end
	end
	error("all match")
end

local function flip(s, cell)
	local seat = s.turn
	t.ok(Rules.validate(s, seat, { cell = cell }, 0), "illegal " .. cell)
	return Rules.apply(s, seat, { cell = cell }, 0)
end

t.test("every size deals each symbol twice", function()
	for pairs, columns in Rules.COLUMNS do
		for seed = 1, 20 do
			local s = Rules.new(seed, 1, { rounds = pairs })
			t.eq(#s.cards, pairs * 2)
			t.eq(#s.cards % columns, 0)
			local count = {}
			for _, symbol in s.cards do
				t.ok(symbol >= 1 and symbol <= Rules.SYMBOLS)
				count[symbol] = (count[symbol] or 0) + 1
			end
			for _, n in count do
				t.eq(n, 2)
			end
		end
	end
	t.eq(Rules.new(1, 1).pairs, 10)
	t.eq(Rules.new(1, 1, { rounds = 7 }).pairs, 10)
end)

t.test("a pair scores and goes again, a miss passes and turns back", function()
	local s = Rules.new(3, 1)
	flip(s, 1)
	t.eq(s.turn, 1)
	local events = flip(s, pairOf(s, 1))
	t.eq(events[2].kind, "pair")
	t.eq(s.score, { 1, 0 })
	t.eq(s.turn, 1)

	local a = if s.owner[2] == 0 then 2 else 3
	flip(s, a)
	events = flip(s, wrongFor(s, a))
	t.eq(events[2].kind, "miss")
	t.eq(s.turn, 2)
	t.eq(s.up, {})
	t.eq(Rules.view(s, 1).cards[a], 0)
end)

t.test("the view and events never show a face-down card", function()
	local s = Rules.new(5, 1, { rounds = 18 })
	for _, value in Rules.view(s, 1).cards do
		t.eq(value, 0)
	end
	local events = flip(s, 4)
	for seat = 1, 2 do
		local view = Rules.view(s, seat)
		for cell, value in view.cards do
			t.eq(value, if cell == 4 then s.cards[4] else 0)
		end
		t.eq(view.noise, nil)
	end
	t.eq(events[1].symbol, s.cards[4])
	t.serialisable(events)
	t.serialisable(Rules.view(s, 2))
end)

t.test("rejects bad moves", function()
	local s = Rules.new(1, 1)
	t.rejectsHostile(Rules, s, 1)
	t.ok(not Rules.validate(s, 2, { cell = 1 }, 0), "out of turn")
	for _, cell in { 0, 21, 1.5, "1", 0 / 0, math.huge } do
		t.ok(not Rules.validate(s, 1, { cell = cell }, 0))
	end
	flip(s, 1)
	t.ok(not Rules.validate(s, 1, { cell = 1 }, 0), "already up")
	flip(s, pairOf(s, 1))
	t.ok(not Rules.validate(s, 1, { cell = 1 }, 0), "already taken")
end)

t.test("the clock turns a face-down card without looking", function()
	local s = Rules.new(1, 1)
	local other = Rules.new(2, 1)
	t.eq(Rules.timeout(s, 1), Rules.timeout(other, 1))
	local moves = 0
	while not s.done do
		flip(s, Rules.timeout(s, s.turn).cell)
		moves += 1
		t.ok(moves < 5000)
	end
end)

t.test("most pairs wins, level is a draw", function()
	local s = Rules.new(1, 1, { rounds = 8 })
	for cell = 1, 16 do
		if s.owner[cell] == 0 then
			t.eq(Rules.result(s), nil)
			flip(s, cell)
			flip(s, pairOf(s, cell))
		end
	end
	t.eq(Rules.result(s), { winner = 1, reason = "pairs", score = { 8, 0 } })
	s.score = { 4, 4 }
	t.eq((Rules.result(s) :: any).winner, 0)
end)

-- A player of middling memory: most cards it has just seen, few old ones.
local SIMULATED = { share = 0.65, span = 12 }
local function person(s, memory, rng)
	local first = s.up[1]
	local open, all, known, pair = {}, {}, {}, nil
	for cell = 1, s.pairs * 2 do
		if s.owner[cell] == 0 and cell ~= first then
			table.insert(all, cell)
			local seen = memory[cell]
			if seen and s.flips - seen.at <= SIMULATED.span then
				if first and seen.symbol == s.cards[first] then
					return cell
				end
				pair = pair or known[seen.symbol]
				known[seen.symbol] = cell
			else
				table.insert(open, cell)
			end
		end
	end
	if pair and not first then
		return pair
	end
	return rng:pick(if #open > 0 then open else all)
end

local function rate(level: string, pairs: number, matches: number): number
	local points = 0
	for seed = 1, matches do
		local rng = Rng.new(seed * 31 + 5)
		local s = Rules.new(seed, 1 + seed % 2, { rounds = pairs })
		local memory = {}
		while not s.done do
			local seat = s.turn
			local cell
			if seat == 1 then
				local _, action = Cpu.next(s, 1, level, rng, 0)
				cell = action.cell
			else
				cell = person(s, memory, rng)
			end
			t.ok(Rules.validate(s, seat, { cell = cell }, 0), "illegal")
			Rules.apply(s, seat, { cell = cell }, 0)
			-- What the person takes in, its own cards and the other's.
			if rng:chance(SIMULATED.share) then
				memory[cell] = { symbol = s.cards[cell], at = s.flips }
			else
				memory[cell] = nil
			end
		end
		local winner = (Rules.result(s) :: any).winner
		points += if winner == 1 then 1 elseif winner == 0 then 0.5 else 0
	end
	return points / matches * 100
end

t.test("levels sit near a quarter, a half and three quarters", function()
	for level, want in { easy = 25, medium = 50, hard = 75 } do
		local got = rate(level, 10, 200)
		print(`memory {level}: {got}%  (8 pairs {rate(level, 8, 200)}, 18 pairs {rate(level, 18, 200)})`)
		t.ok(math.abs(got - want) <= 12, level .. " wins " .. got)
	end
end)

t.done()
