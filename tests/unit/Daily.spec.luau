--!strict
local t = require("./t")
local Daily = require("../../src/shared/Daily")

local function all(_id: string): boolean
	return true
end

t.test("one game a day, in turn, skipping any that cannot be played", function()
	local seen: { [string]: boolean } = {}
	for day = 100, 104 do
		local id = Daily.pick(day, all) :: string
		t.ok(not seen[id], "repeated " .. id)
		seen[id] = true
		t.eq(Daily.pick(day, all), id)
	end
	t.eq(Daily.pick(105, all), Daily.pick(100, all))
	local picked = Daily.pick(100, function(id)
		return id == "Sudoku"
	end)
	t.eq(picked, "Sudoku")
	t.eq(
		Daily.pick(100, function(_id)
			return false
		end),
		nil
	)
end)

t.test("days are UTC", function()
	t.eq(Daily.day(86399), 0)
	t.eq(Daily.day(86400), 1)
end)

t.test("the score decides, then the time", function()
	-- fewer guesses is better
	t.ok(Daily.key("WordGuess", 3, 170) < Daily.key("WordGuess", 4, 10))
	t.ok(Daily.key("WordGuess", 3, 10) < Daily.key("WordGuess", 3, 11))
	-- more points is better, and of equals the quicker
	t.ok(Daily.key("Game2048", 500, 119) > Daily.key("Game2048", 496, 10))
	t.ok(Daily.key("Game2048", 500, 60) > Daily.key("Game2048", 500, 61))
	for _, id in Daily.games do
		t.eq(Daily.value(Daily.key(id, 42, 90)), 42)
	end
end)

t.done()
