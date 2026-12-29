local Cpu = require("../../src/shared/Games/SpotDifference/Cpu")
local Rules = require("../../src/shared/Games/SpotDifference/Rules")
local Scene = require("../../src/shared/Games/SpotDifference/Scene")
local t = require("./t")

local function cells(list)
	local out = {}
	for _, thing in list do
		t.ok(out[thing.cell] == nil, "two in a cell")
		out[thing.cell] = thing
	end
	return out
end

t.test("five thousand seeds: exactly five differences, each one plain to see", function()
	local seen = {}
	local pictures = {}
	for seed = 1, 5000 do
		local pair = Scene.make(seed)
		t.eq(#pair.answers, Scene.DIFFERENCES)
		local a, b = cells(pair.a), cells(pair.b)
		local differs = 0
		for cell = 1, Scene.COLS * Scene.ROWS do
			local x, y = a[cell], b[cell]
			local same = x == y
				or (
					x
					and y
					and x.kind == y.kind
					and x.small == y.small
					and x.flip == y.flip
					and x.bare == y.bare
				)
			t.eq(not same, table.find(pair.answers, cell) ~= nil, `seed {seed} cell {cell}`)
			if same then
				t.eq(x and x.colour, y and y.colour, "never colour alone")
				continue
			end
			differs += 1
			local way = pair.how[table.find(pair.answers, cell)]
			seen[way] = true
			if x and y then
				t.eq(x.colour, y.colour)
				t.eq({ x.dx, x.dy }, { y.dx, y.dy })
				if x.flip ~= y.flip then
					-- a flip only shows on a lopsided thing
					t.ok(Scene.FLIPS[x.kind] and not x.small and x.kind == y.kind)
				end
				if x.bare ~= y.bare then
					t.ok(Scene.PARTS[x.kind] and not x.small and x.kind == y.kind)
				end
				if x.kind ~= y.kind then
					t.ok(not (Scene.ROUND[x.kind] and Scene.ROUND[y.kind]), "too alike")
				end
			end
		end
		t.eq(differs, Scene.DIFFERENCES)
		local key = {}
		for _, thing in pair.a do
			table.insert(key, thing.cell .. thing.kind .. thing.colour)
		end
		pictures[table.concat(key)] = true
	end
	for _, way in { "gone", "other", "size", "flip", "part" } do
		t.ok(seen[way], way)
	end
	local n = 0
	for _ in pictures do
		n += 1
	end
	t.eq(n, 5000, "every seed its own picture")
end)

t.test("points map to cells", function()
	for cell = 1, 15 do
		t.eq(Scene.cell(Scene.middle(cell)), cell)
	end
	t.eq(Scene.cell(-3, 90), 11)
end)

t.test("a find is claimed once, a wrong tap waits, three wins", function()
	local state = Rules.new(8, 1)
	local answers = state.pair.answers
	local miss = 1
	while table.find(answers, miss) do
		miss += 1
	end
	t.rejectsHostile(Rules, state, 1)
	t.eq(Rules.view(state, 1).answers, nil, "where they are is not told")
	Rules.apply(state, 1, { cell = miss }, 1)
	t.ok(not Rules.validate(state, 1, { cell = answers[1] }, 2))
	t.ok(Rules.validate(state, 2, { cell = answers[1] }, 2))
	Rules.apply(state, 2, { cell = answers[1] }, 2)
	t.ok(not Rules.validate(state, 1, { cell = answers[1] }, 3), "already theirs")
	for i = 2, 3 do
		Rules.apply(state, 1, { cell = answers[i] }, 4)
	end
	t.eq(Rules.result(state), nil)
	Rules.apply(state, 1, { cell = answers[4] }, 5)
	t.eq(Rules.result(state).winner, 1)
	t.eq(#Rules.view(state, 2).answers, 5)
end)

t.test("CPU games finish, and hard beats easy", function()
	for seed = 1, 20 do
		t.eq(t.playout(Rules, Cpu, { "easy", "hard" }, seed * 41).winner, 2)
	end
end)

t.done()
