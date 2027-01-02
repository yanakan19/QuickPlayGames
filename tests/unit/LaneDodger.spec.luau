local Cpu = require("../../src/shared/Games/LaneDodger/Cpu")
local Rules = require("../../src/shared/Games/LaneDodger/Rules")
local t = require("./t")

t.test("every row leaves a lane open, and the rows speed up", function()
	for seed = 1, 500 do
		for i = 1, 200 do
			local row = Rules.row(seed, i)
			t.ok(not (row[1] and row[2] and row[3]))
			t.ok(row[1] or row[2] or row[3])
		end
	end
	for i = 2, 200 do
		local gap = Rules.time(i) - Rules.time(i - 1)
		t.ok(gap >= 0.419 and gap <= 1.05)
	end
end)

local function open(seed: number, i: number, shut: boolean): number
	local row = Rules.row(seed, i)
	for lane = 1, 3 do
		if row[lane] == shut then
			return lane
		end
	end
	error("none")
end

t.test("the lane held when a row arrives is what counts", function()
	local state = Rules.new(11, 1)
	local at = Rules.time(1) - 0.2
	for seat, lane in { open(11, 1, false), open(11, 1, true) } do
		if lane ~= 2 then
			t.ok(Rules.validate(state, seat, { at = at, lane = lane }, at))
			Rules.apply(state, seat, { at = at, lane = lane }, at)
		end
	end
	Rules.tick(state, Rules.time(1) + 0.5)
	t.eq(state.players[1].passed, 0, "not judged until late moves have had time")
	Rules.tick(state, Rules.time(1) + 0.7)
	t.eq(state.players[1].passed, 1)
	t.ok(state.players[2].out)
	t.eq(Rules.result(state).winner, 1)
end)

t.test("moves are one lane at a time, timely, and never rewrite the past", function()
	local state = Rules.new(1, 1)
	t.rejectsHostile(Rules, state, 1)
	t.ok(not Rules.validate(state, 1, { at = 1, lane = 2 }, 1), "no move")
	t.ok(not Rules.validate(state, 1, { at = 1, lane = 1.5 }, 1))
	t.ok(not Rules.validate(state, 1, { at = 1, lane = 3 }, 2), "too old")
	t.ok(not Rules.validate(state, 1, { at = 2, lane = 3 }, 1), "from the future")
	Rules.apply(state, 1, { at = 1, lane = 3 }, 1)
	t.ok(not Rules.validate(state, 1, { at = 1.2, lane = 1 }, 1.2), "two lanes")
	state.players[1].passed = 3
	t.ok(not Rules.validate(state, 1, { at = Rules.time(3) - 0.1, lane = 2 }, Rules.time(3)))
end)

t.test("CPU games finish, and hard goes furthest", function()
	local total = { easy = 0, hard = 0 }
	for seed = 1, 30 do
		local result = t.playout(Rules, Cpu, { "easy", "hard" }, seed * 17)
		total.easy += result.score[1]
		total.hard += result.score[2]
	end
	t.ok(total.easy > 30 * 5)
	t.ok(total.hard > total.easy)
end)

t.test("practice: the empty car neither crashes nor loses", function()
	local state = Rules.new(11, 1, { solo = true })
	state.players[1].lane = open(11, 1, false)
	Rules.tick(state, Rules.time(1) + 1)
	t.eq(state.players[1].passed, 1)
	t.eq(state.players[2].passed, 0)
	t.ok(not Rules.result(state), "passing nobody ends nothing")
	Rules.finish(state, Rules.duration)
	t.eq((Rules.result(state) :: any).winner, 0)
end)

t.done()
