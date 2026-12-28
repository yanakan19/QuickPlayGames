local Board = require("../../src/shared/Games/WordBits/Board")
local Cpu = require("../../src/shared/Games/WordBits/Cpu")
local Rules = require("../../src/shared/Games/WordBits/Rules")
local Rng = require("../../src/shared/Rng")
local t = require("./t")

local function piece(text, down)
	return { text = text, down = down == true }
end

t.test("dealt pieces: 2 or 3 letters, apart at the start, a rich answer exists", function()
	local low, high, fewest, most = 1e9, 0, 99, 0
	local started = os.clock()
	for seed = 1, 400 do
		local deal = Board.generate(Rng.new(seed))
		for i, p in deal.pieces do
			t.ok(#p.text == 2 or #p.text == 3, p.text)
			t.ok(
				Board.fits(deal.pieces, deal.start, i, deal.start[i][1], deal.start[i][2]),
				"overlap at start"
			)
			t.ok(
				Board.fits(deal.pieces, deal.solution, i, deal.solution[i][1], deal.solution[i][2]),
				"solution"
			)
		end
		local first = Board.score(deal.pieces, deal.start)
		t.eq(first, 0, "points for nothing, seed " .. seed)
		local total, words, _, wrong = Board.score(deal.pieces, deal.solution)
		t.eq(#words, 4, "seed " .. seed)
		t.eq(next(wrong), nil)
		low, high = math.min(low, total), math.max(high, total)
		fewest, most = math.min(fewest, #deal.pieces), math.max(most, #deal.pieces)
	end
	print(
		`answers {low} to {high}, {fewest} to {most} pieces, {math.floor((os.clock() - started) * 2.5)} ms a deal`
	)
	t.ok(low >= 3000)
end)

t.test("scoring: joined words only, a crossing non-word spoils, rude words never", function()
	local pieces = { piece("ca"), piece("ts"), piece("xq", true), piece("cat"), piece("cl"), piece("it") }
	local at = { { 1, 1 }, { 3, 1 }, { 8, 1 }, { 1, 4 }, { 1, 7 }, { 4, 7 } }
	local total, words, good, wrong = Board.score(pieces, at)
	t.eq(words, { { word = "cats", points = 600 } })
	t.eq(total, 600, "a single piece that is a word scores nothing")
	t.ok(good[1] and good[4] and next(wrong) == nil)
	at[3] = { 1, 2 } -- "cxq" down through the c
	total, _, good, wrong = Board.score(pieces, at)
	t.eq(total, 0)
	t.ok(wrong[1] and wrong[9] and not wrong[2])
	at[3] = { 8, 1 }
	at[6] = { 3, 7 } -- cl + it
	t.eq(select(2, Board.score(pieces, at)), { { word = "cats", points = 600 } })
	t.ok(not Board.isWord("clit"))
end)

t.test("moves: hostile input, overlap, edges, turn of time", function()
	local s = Rules.new(5, 1)
	t.rejectsHostile(Rules, s, 1)
	local free
	for col = 1, 8 do
		for row = 1, 8 do
			if Board.fits(s.pieces, s.at[1], 1, col, row) then
				free = { piece = 1, col = col, row = row }
			end
		end
	end
	t.ok(Rules.validate(s, 1, free, 1))
	t.ok(not Rules.validate(s, 1, free, 91), "after time")
	t.ok(not Rules.validate(s, 3, free, 1))
	for _, bad in
		{ { piece = 99 }, { piece = 1.5 }, { col = 0 }, { col = 9 }, { row = 0 / 0 }, { row = "1" } }
	do
		local move = table.clone(free)
		for k, v in bad do
			move[k] = v
		end
		t.ok(not Rules.validate(s, 1, move, 1))
	end
	local other = s.at[1][2]
	t.ok(not Rules.validate(s, 1, { piece = 1, col = other[1], row = other[2] }, 1), "on top of another")
	t.ok(not Rules.validate(Rules.new(5, 1, { solo = true }), 2, free, 1))
	Rules.apply(s, 1, free, 1)
	t.eq(s.at[1][1], { free.col, free.row })
	t.ok(s.at[2][1] ~= s.at[1][1])
	local view = Rules.view(s, 2)
	t.eq(view.at, s.at[2], "only your own layout")
	t.eq(view.solution, nil)
	t.serialisable(view)
end)

t.test("the computer scores, legally, and better by level", function()
	local mean = {}
	for _, level in { "easy", "medium", "hard" } do
		local total = 0
		for seed = 1, 40 do
			t.playout(Rules, Cpu, { level, level }, seed, nil, { solo = true }, function(state, now)
				if now > 89.85 and now < 89.95 then
					total += state.score[1]
				end
			end)
		end
		mean[level] = total // 40
	end
	print(`computer mean: easy {mean.easy}, medium {mean.medium}, hard {mean.hard}`)
	t.ok(mean.easy > 200 and mean.medium > mean.easy and mean.hard > mean.medium)
end)

t.done()
