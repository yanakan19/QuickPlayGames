local Cpu = require("../../src/shared/Games/Reversi/Cpu")
local Rng = require("../../src/shared/Rng")
local Rules = require("../../src/shared/Games/Reversi/Rules")
local t = require("./t")

local function empty()
	return table.create(64, 0)
end

t.test("the start: a cross, two each, four squares for whoever begins", function()
	for first = 1, 2 do
		local s = Rules.new(1, first)
		t.eq(Rules.view(s, 1).score, { 2, 2 })
		t.eq(s.turn, first)
		t.eq(#Rules.moves(s.cells, first), 4)
	end
	t.eq(Rules.moves(Rules.new(1, 1).cells, 1), { 20, 27, 38, 45 })
end)

t.test("a move turns every trapped line, and only closed ones", function()
	local cells = empty()
	cells[2], cells[3] = 2, 1 -- along the top
	cells[9], cells[17] = 2, 1 -- down the side
	cells[10], cells[19] = 2, 2 -- a diagonal nobody closes
	local flips = Rules.flips(cells, 1, 1)
	table.sort(flips)
	t.eq(flips, { 2, 9 })
	t.eq(Rules.flips(cells, 2, 1), {}, "taken square")
	-- Lines do not wrap round an edge.
	cells = empty()
	cells[9], cells[10] = 2, 1
	t.eq(Rules.flips(cells, 8, 1), {})
end)

t.test("no move means a pass, and nobody able ends the game", function()
	local s = Rules.new(1, 1)
	s.cells = empty()
	s.cells[1], s.cells[2] = 1, 2
	s.cells[57], s.cells[58] = 1, 2
	local events = Rules.apply(s, 1, { cell = 3 }, 0)
	t.eq(events[2].kind, "pass")
	t.eq(events[2].seat, 2)
	t.eq(s.turn, 1)
	t.eq(Rules.view(s, 2).passed, 2)
	t.ok(not Rules.result(s))
	events = Rules.apply(s, 1, { cell = 59 }, 0)
	t.eq(#events, 1)
	t.eq(Rules.result(s), { winner = 1, reason = "discs", score = { 6, 0 } })
end)

t.test("rejects hostile input, closed squares and the wrong turn", function()
	local s = Rules.new(2, 1)
	t.rejectsHostile(Rules, s, 1)
	for _, bad in { 0, 65, 20.5, 0 / 0, "20", 1, 28 } do
		t.ok(not Rules.validate(s, 1, { cell = bad }, 0), "accepted " .. tostring(bad))
	end
	t.ok(not Rules.validate(s, 2, { cell = 20 }, 0), "not their turn")
	t.ok(Rules.validate(s, 1, Rules.timeout(s, 1), 0))
	t.serialisable(Rules.view(s, 2))
end)

-- A sensible person: likes corners, keeps off the squares beside an empty one,
-- otherwise takes a good grab, and is not always paying attention.
local function person(s, rng)
	local moves = Rules.moves(s.cells, s.turn)
	if rng:chance(0.25) then
		return { cell = rng:pick(moves) }
	end
	local best, chosen = -math.huge, nil
	for _, cell in moves do
		local score = Cpu.worth(s.cells, cell) / 4 + #Rules.flips(s.cells, cell, s.turn) + rng:range(0, 4)
		if score > best then
			best, chosen = score, cell
		end
	end
	return { cell = chosen }
end

t.test("CPU levels win about a quarter, half and three quarters", function()
	local games = tonumber(os and os.getenv and os.getenv("GAMES")) or 40
	for _, row in { { "easy", 0.08, 0.42 }, { "medium", 0.32, 0.68 }, { "hard", 0.6, 0.92 } } do
		local level = row[1]
		local rng = Rng.new(31)
		local points = 0
		for seed = 1, games do
			local seat = 1 + seed % 2
			local s = Rules.new(seed, 1 + (seed // 2) % 2)
			local moves = 0
			while not Rules.result(s) do
				local action
				if s.turn == seat then
					local _, chosen = Cpu.next(s, seat, level, rng, 0)
					action = chosen
				else
					action = person(s, rng)
				end
				t.ok(Rules.validate(s, s.turn, action, 0), "illegal move")
				Rules.apply(s, s.turn, action, 0)
				moves += 1
				t.ok(moves <= 60, "never ended")
			end
			local winner = Rules.result(s).winner
			points += if winner == seat then 1 elseif winner == 0 then 0.5 else 0
		end
		print(`{level}: {points / games}`)
		t.ok(points / games >= row[2] and points / games <= row[3], level .. " is off: " .. points / games)
	end
end)

t.done()
