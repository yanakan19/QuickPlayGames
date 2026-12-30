local Cpu = require("../../src/shared/Games/Ludo/Cpu")
local Rules = require("../../src/shared/Games/Ludo/Rules")
local t = require("./t")

local function choosing(die: number, mine: { number }, theirs: { number })
	local state = Rules.new(1, 1)
	state.die, state.moving = die, true
	state.at = { mine, theirs }
	return state
end

t.test("only a six brings a token out, and it rolls again", function()
	t.eq(Rules.target(0, 5), nil)
	t.eq(Rules.target(0, 6), 1)
	local state = choosing(6, { 0, 0, 0, 0 }, { 0, 0, 0, 0 })
	Rules.apply(state, 1, { token = 1 }, 0)
	t.eq(state.at[1][1], 1)
	t.eq(state.turn, 1)
end)

t.test("landing on a token sends it home, but not on a safe square", function()
	-- seat 2's square 28 on its own track is square 1 for seat 1's progress 2
	local theirs = (Rules.square(1, 5) - Rules.START[2]) % Rules.TRACK + 1
	local state = choosing(3, { 2, 0, 0, 0 }, { theirs, 0, 0, 0 })
	Rules.apply(state, 1, { token = 1 }, 0)
	t.eq(state.at[2][1], 0)
	t.eq(state.turn, 1, "a capture rolls again")
	-- square 8 is safe
	local safe = (8 - Rules.START[2]) % Rules.TRACK + 1
	state = choosing(3, { 6, 0, 0, 0 }, { safe, 0, 0, 0 })
	Rules.apply(state, 1, { token = 1 }, 0)
	t.eq(state.at[2][1], safe)
	t.eq(state.turn, 2)
end)

t.test("home needs the exact number, and four home wins", function()
	t.eq(Rules.target(55, 3), nil)
	local state = choosing(2, { 57, 57, 57, 55 }, { 0, 0, 0, 0 })
	t.ok(not Rules.validate(state, 1, { token = 1 }, 0))
	Rules.apply(state, 1, { token = 4 }, 0)
	t.eq(Rules.result(state).winner, 1)
	t.eq(Rules.result(state).score[1], 4)
end)

t.test("hostile and out of turn actions are refused, and the seed is not sent", function()
	local state = Rules.new(3, 1)
	t.rejectsHostile(Rules, state, 1)
	t.ok(not Rules.validate(state, 2, { roll = true }, 0))
	t.ok(not Rules.validate(state, 1, { token = 1 }, 0))
	t.eq(Rules.view(state, 1).s, nil)
end)

t.test("CPU games finish, and hard beats easy", function()
	local hard = 0
	for seed = 1, 60 do
		local seats = if seed % 2 == 0 then { "hard", "easy" } else { "easy", "hard" }
		local result = t.playout(Rules, Cpu, seats, seed * 17)
		hard += if seats[result.winner] == "hard" then 1 else 0
	end
	print("hard won", hard, "of 60")
	t.ok(hard > 36)
end)

t.done()
