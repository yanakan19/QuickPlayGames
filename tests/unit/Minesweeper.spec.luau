local Board = require("../../src/shared/Games/Minesweeper/Board")
local Cpu = require("../../src/shared/Games/Minesweeper/Cpu")
local Rng = require("../../src/shared/Rng")
local Rules = require("../../src/shared/Games/Minesweeper/Rules")
local t = require("./t")

local SIZES = { 9, 12, 15 }

local function hidden(seen: { number }): number
	local n = 0
	for _, value in seen do
		n += if value == Board.HIDDEN then 1 else 0
	end
	return n
end

t.test("every field comes from the seed, opens the same and needs no guess", function()
	for _, rows in SIZES do
		local started, thrown, least, most = os.clock(), 0, math.huge, 0
		for seed = 1, 60 do
			local mines, seen, lost = Board.generate(seed, rows)
			thrown += lost
			local count = 0
			for i = 1, Board.COLS * rows do
				count += if mines[i] then 1 else 0
				if seen[i] ~= Board.HIDDEN then
					t.ok(not mines[i], "a mine lies open")
					local near = 0
					for _, j in Board.near(rows)[i] do
						near += if mines[j] then 1 else 0
					end
					t.eq(seen[i], near)
				end
			end
			t.eq(count, Board.MINES[rows])
			local open = Board.COLS * rows - hidden(seen)
			least, most = math.min(least, open), math.max(most, open)
			t.ok(open >= 9, "a small opening")
			t.ok(Board.solvable(mines, rows, seen), "needs a guess")
		end
		print(
			`9x{rows}: {(os.clock() - started) * 1000 / 60} ms, {thrown / 60} thrown, open {least} to {most}`
		)
		local mines, seen = Board.generate(5, rows)
		local again, same = Board.generate(5, rows)
		t.eq(mines, again)
		t.eq(seen, same)
	end
end)

t.test("the solver is never wrong", function()
	for _, rows in SIZES do
		for seed = 100, 130 do
			local mines, seen = Board.generate(seed, rows)
			local marked = {}
			while true do
				local safe, mined = Board.deduce(seen, rows, marked)
				if #safe == 0 and #mined == 0 then
					break
				end
				for _, i in mined do
					t.ok(mines[i], "called a safe square a mine")
					marked[i] = true
				end
				for _, i in safe do
					t.ok(not mines[i], "called a mine safe")
					Board.open(mines, rows, seen, i)
				end
			end
			t.eq(hidden(seen), Board.MINES[rows])
		end
	end
end)

local function find(state: Rules.State, mined: boolean): number
	for i, value in state.seen[1] do
		if value == Board.HIDDEN and (state.mines[i] == true) == mined then
			return i
		end
	end
	error("none")
end

t.test("moves: hostile, a mine freezes, the same square twice", function()
	local state = Rules.new(3, 1)
	t.rejectsHostile(Rules, state, 1)
	for _, bad in { { open = 0 }, { open = 82 }, { open = 2.5 }, { open = 0 / 0 } } :: { any } do
		t.ok(not Rules.validate(state, 1, bad, 1))
	end
	local mine = find(state, true)
	t.ok(Rules.validate(state, 1, { open = mine }, 1))
	t.eq(Rules.apply(state, 1, { open = mine }, 1)[1].kind, "boom")
	local next_ = find(state, false)
	t.ok(not Rules.validate(state, 1, { open = next_ }, 10.9), "moved while frozen")
	t.ok(Rules.validate(state, 2, { open = next_ }, 2), "the other is not frozen")
	t.ok(Rules.validate(state, 1, { open = next_ }, 11))
	t.ok(not Rules.validate(state, 1, { open = mine }, 20), "a shown mine again")
	Rules.apply(state, 1, { open = next_ }, 11)
	t.ok(not Rules.validate(state, 1, { open = next_ }, 12), "open already")
	t.ok(not Rules.validate(state, 1, { open = find(state, false) }, 241), "after time")
end)

t.test("the view holds no mines and nothing of the other's field", function()
	local state = Rules.new(7, 1, { rounds = 12 })
	Rules.apply(state, 2, { open = find(state, false) }, 1)
	Rules.apply(state, 2, { open = find(state, true) }, 1)
	local view = Rules.view(state, 1)
	t.serialisable(view)
	t.eq(view.rows, 12)
	t.eq(view.mines, 18)
	t.eq(view.cells, state.seen[1])
	t.eq(view.seed, nil)
	t.ok(type(view.mines) == "number")
	t.eq(view.score[1], 0)
	t.ok(view.score[2] > 0)
end)

t.test("clearing wins, else the most at time, and level is a draw", function()
	local state = Rules.new(1, 1)
	for i = 1, 81 do
		if Rules.validate(state, 2, { open = i }, 3) and not state.mines[i] then
			Rules.apply(state, 2, { open = i }, 3)
		end
	end
	t.eq(Rules.result(state), { winner = 2, reason = "field cleared", score = { 0, 100 } })

	state = Rules.new(2, 1)
	Rules.finish(state, 240)
	t.eq(Rules.result(state), { winner = 0, reason = "most cleared", score = { 0, 0 } })
	state = Rules.new(2, 1)
	Rules.apply(state, 1, { open = find(state, false) }, 2)
	Rules.finish(state, 240)
	t.eq((Rules.result(state) :: any).winner, 1)
end)

-- A sensible person: a few seconds a square, quicker some days than others,
-- and now and then a slip onto a mine.
local function person(state: Rules.State, seat: number, rng: any, mood: number, now: number): (number, any?)
	if now < state.frozen[seat] then
		return state.frozen[seat] - now + 0.5, nil
	end
	local _, action = Cpu.next(state, seat, "medium", Rng.new(rng:int(1, 1000000)), now)
	if rng:chance(0.015) then
		for i, value in state.seen[seat] do
			if value == Board.HIDDEN and state.mines[i] then
				action = { open = i }
				break
			end
		end
	end
	return 2.75 * mood * rng:range(0.5, 1.5), action
end

local function match(level: string, rows: number, seed: number): (number, number, number)
	local rng = Rng.new(seed * 31 + 5)
	local state = Rules.new(seed, 1, { rounds = rows })
	local mood = rng:range(0.6, 1.4)
	local wake, queued = { 0, 0 }, {} :: { any }
	local now = 0
	while not Rules.result(state) do
		for seat = 1, 2 do
			if now >= wake[seat] and not Rules.result(state) then
				if queued[seat] and Rules.validate(state, seat, queued[seat], now) then
					Rules.apply(state, seat, queued[seat], now)
				end
				queued[seat] = nil
				if not Rules.result(state) then
					local wait, action
					if seat == 1 then
						wait, action = Cpu.next(state, seat, level :: any, rng, now)
					else
						wait, action = person(state, seat, rng, mood, now)
					end
					wake[seat], queued[seat] = now + wait, action
				end
			end
		end
		now = math.min(wake[1], wake[2])
		if now >= Rules.duration and not Rules.result(state) then
			now = Rules.duration
			Rules.finish(state, now)
		end
	end
	local result = Rules.result(state) :: any
	local points = if result.winner == 1 then 1 elseif result.winner == 0 then 0.5 else 0
	return points, now, if result.reason == "field cleared" then 1 else 0
end

t.test("the levels against a sensible person", function()
	local matches = tonumber((os.getenv and os.getenv("MATCHES")) or "") or 200
	for _, level in { "easy", "medium", "hard" } do
		local line = level .. ":"
		for _, rows in SIZES do
			local won, seconds, cleared = 0, 0, 0
			for seed = 1, matches do
				local points, took, all = match(level, rows, seed)
				won += points
				seconds += took
				cleared += all
			end
			local rate = won * 100 / matches
			line ..= `  9x{rows} {math.floor(rate)}% ({math.floor(seconds / matches)}s, {math.floor(
				cleared * 100 / matches
			)}% cleared)`
			local target = if level == "easy" then 25 elseif level == "medium" then 50 else 75
			t.ok(math.abs(rate - target) <= 20, `{level} {rows}: {rate}`)
		end
		print(line)
	end
end)

t.test("practice keeps the time it took to clear", function()
	local state = Rules.new(9, 1, { solo = true })
	for i, mine in state.mines do
		if not mine and Rules.validate(state, 1, { open = i }, 30) then
			Rules.apply(state, 1, { open = i }, 30)
		end
	end
	t.eq((Rules :: any).best(state, 1), 30)
	t.eq((Rules.result(state) :: any).winner, 0)
end)

t.done()
