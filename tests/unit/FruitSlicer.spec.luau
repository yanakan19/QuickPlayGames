local Cpu = require("../../src/shared/Games/FruitSlicer/Cpu")
local Rules = require("../../src/shared/Games/FruitSlicer/Rules")
local t = require("./t")

t.test("throws stay on screen and there are not only bombs", function()
	for seed = 1, 300 do
		local bombs, all = 0, Rules.items(seed)
		for _, item in all do
			local x, y = Rules.at(item, item.t + item.life / 2)
			t.ok(x > 0 and x < Rules.W and y > 10 and y < 70, "top of a throw " .. x .. " " .. y)
			bombs += if item.bomb then 1 else 0
		end
		t.ok(#all > 40 and #all < 150)
		t.ok(bombs < #all / 3)
	end
end)

local function find(seed: number, bomb: boolean)
	for i, item in Rules.items(seed) do
		if item.bomb == bomb then
			local at = item.t + item.life / 2
			local x, y = Rules.at(item, at)
			return i, { at = at, x1 = x - 5, y1 = y, x2 = x + 5, y2 = y }
		end
	end
	error("none")
end

t.test("a stroke cuts what it crosses, once, and a bomb costs", function()
	local state = Rules.new(5, 1)
	local i, stroke = find(5, false)
	t.ok(Rules.validate(state, 1, stroke, stroke.at))
	local events = Rules.apply(state, 1, stroke, stroke.at)
	t.ok(table.find(events[1].items, i) ~= nil)
	t.ok(state.players[1].points >= 1)
	t.ok(not Rules.validate(state, 1, stroke, stroke.at), "nothing left there")
	t.ok(Rules.validate(state, 2, stroke, stroke.at), "theirs is still whole")
	local before = state.players[2].points
	state.players[2].points = before + 5
	local _, boom = find(5, true)
	Rules.apply(state, 2, boom, boom.at)
	t.ok(state.players[2].points < before + 5)
end)

t.test("long, stale, early and endless strokes are refused", function()
	local state = Rules.new(5, 1)
	t.rejectsHostile(Rules, state, 1)
	local _, stroke = find(5, false)
	local long = table.clone(stroke)
	long.x1, long.x2 = 0, 90
	t.ok(not Rules.validate(state, 1, long, stroke.at))
	t.ok(not Rules.validate(state, 1, stroke, stroke.at + 1))
	t.ok(not Rules.validate(state, 1, stroke, stroke.at - 1))
	for _ = 1, 14 do
		table.insert(state.players[1].recent, stroke.at)
	end
	t.ok(not Rules.validate(state, 1, stroke, stroke.at))
end)

t.test("CPU games finish, and hard beats easy", function()
	for seed = 1, 20 do
		local result, seconds = t.playout(Rules, Cpu, { "easy", "hard" }, seed * 23)
		t.eq(result.winner, 2)
		t.ok(seconds <= 46)
	end
end)

t.done()
