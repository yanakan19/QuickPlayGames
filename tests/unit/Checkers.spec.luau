local Board = require("../../src/shared/Games/Checkers/Board")
local Cpu = require("../../src/shared/Games/Checkers/Cpu")
local Rules = require("../../src/shared/Games/Checkers/Rules")
local Search = require("../../src/shared/Games/Checkers/Search")
local Rng = require("../../src/shared/Rng")
local t = require("./t")

local function sq(name)
	return (tonumber(string.sub(name, 2, 2)) - 1) * 8 + string.find("abcdefgh", string.sub(name, 1, 1))
end

local function move(text)
	return { from = sq(string.sub(text, 1, 2)), to = sq(string.sub(text, 3, 4)) }
end

-- A game set up from lists of squares; capital K suffix makes a king.
local function at(up, down, turn)
	local state = Rules.new(1, 1)
	state.board = table.create(64, 0)
	for sign, list in { [1] = up, [2] = down } do
		for _, name in list do
			local king = string.sub(name, 3) == "K"
			state.board[sq(name)] = (if sign == 1 then 1 else -1) * (if king then 2 else 1)
		end
	end
	state.turn = turn or 1
	state.keys = {}
	return state
end

local function play(state, text)
	local seat = state.turn
	t.ok(Rules.validate(state, seat, move(text), 0), "illegal " .. text)
	return Rules.apply(state, seat, move(text), 0)
end

t.test("opening moves, and rubbish is refused", function()
	local state = Rules.new(1, 2)
	t.eq(#Board.hops(state.board, 1, 0), 7)
	t.eq(state.turn, 2, "whoever starts moves up")
	t.ok(Rules.validate(state, 2, move("c3d4"), 0))
	t.ok(not Rules.validate(state, 1, move("c3d4"), 0), "not their turn")
	for _, bad in
		{ 1, "x", {}, { from = 0 / 0, to = 2 }, { from = 19, to = 1e9 }, { from = 19.5, to = 28 } } :: { any }
	do
		t.ok(not Rules.validate(state, 2, bad, 0))
	end
	t.ok(not Rules.validate(state, 2, move("c3c4"), 0))
end)

t.test("jumping is compulsory, men do not jump backwards", function()
	local state = at({ "c3", "g3" }, { "d4", "h8" })
	t.ok(not Rules.validate(state, 1, move("g3f4"), 0))
	play(state, "c3e5")
	t.eq(state.taken, { 1, 0 })
	t.eq(state.board[sq("d4")], 0)
	local back = at({ "e5" }, { "d4", "h8" })
	t.ok(not Rules.validate(back, 1, move("e5c3"), 0))
	local king = at({ "e5K" }, { "d4", "h8" })
	t.ok(Rules.validate(king, 1, move("e5c3"), 0))
end)

t.test("a run of jumps keeps the turn until it ends", function()
	local state = at({ "a1", "g1" }, { "b2", "d4", "h8" })
	play(state, "a1c3")
	t.eq(state.turn, 1)
	t.eq(state.chain, sq("c3"))
	t.ok(not Rules.validate(state, 1, move("g1h2"), 0))
	play(state, "c3e5")
	t.eq(state.turn, 2)
	t.eq(state.chain, 0)
	t.eq(state.taken, { 2, 0 })
end)

t.test("crowning ends the turn", function()
	local state = at({ "b6" }, { "c7", "e7" })
	play(state, "b6d8")
	t.eq(state.board[sq("d8")], 2)
	t.eq(state.turn, 2)
end)

t.test("all taken, and no moves left", function()
	local state = at({ "c3" }, { "d4" })
	play(state, "c3e5")
	t.eq(Rules.result(state), { winner = 1, reason = "all taken" })
	local stuck = at({ "f6", "g5", "f4" }, { "h6" })
	play(stuck, "f6g7")
	t.eq(Rules.result(stuck), { winner = 1, reason = "no moves" })
end)

t.test("repetition and forty quiet moves are draws", function()
	local state = at({ "a1K" }, { "h8K" })
	for _ = 1, 3 do
		for _, text in { "a1b2", "h8g7", "b2a1", "g7h8" } do
			if not state.done then
				play(state, text)
			end
		end
	end
	t.eq(Rules.result(state), { winner = 0, reason = "repetition" })
	local long = at({ "a1K" }, { "h8K" })
	long.quiet = 79
	play(long, "a1b2")
	t.eq(Rules.result(long), { winner = 0, reason = "forty moves" })
end)

t.test("the search takes what is free and keeps out of harm", function()
	local state = at({ "c3", "g1" }, { "h8", "f6" })
	local hop = Search.best(state.board, 1, 0, { depth = 3 })
	local after = table.clone(state.board)
	Board.make(after, hop)
	t.ok(not Board.hops(after, -1, 0)[1].over, "gave a piece away")
end)

t.test("a timed out player still moves", function()
	local state = Rules.new(1, 1)
	t.ok(Rules.validate(state, 1, Rules.timeout(state, 1), 0))
end)

-- A sensible person: thinks of the reply, and now and then moves without looking.
local function person(state, rng)
	local side = Rules.side(state, 1)
	local hop = if rng:chance(0.1)
		then rng:pick(Board.hops(state.board, side, state.chain))
		else Search.best(
			state.board,
			side,
			state.chain,
			{ depth = 2, noise = 30, rng = rng, history = state.keys }
		)
	return { from = hop.from, to = hop.to }
end

t.test("the three levels are clearly apart", function()
	local rates = {}
	for i, level in { "easy", "medium", "hard" } do
		local score, matches = 0, if level == "hard" then 8 else 16
		for match = 1, matches do
			local rng = Rng.new(match * 31 + 7)
			local state = Rules.new(match, 1 + match % 2)
			while not state.done do
				local seat = state.turn
				local action
				if seat == 2 then
					local wait
					wait, action = Cpu.next(state, 2, level, rng, 0)
					t.ok(wait >= 0.4)
				else
					action = person(state, rng)
				end
				t.ok(Rules.validate(state, seat, action, 0))
				Rules.apply(state, seat, action, 0)
			end
			score += if state.winner == 2 then 1 elseif state.winner == 0 then 0.5 else 0
		end
		rates[i] = score / matches
	end
	print("win rates", rates[1], rates[2], rates[3])
	t.ok(rates[1] < rates[2] and rates[2] < rates[3])
end)
