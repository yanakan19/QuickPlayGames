local Shop = require("../../src/shared/Shop")
local Xp = require("../../src/shared/Xp")
local t = require("./t")

t.test("a real person's game pays far more than the computer", function()
	t.eq(Xp.FINISH, 40)
	t.eq(Xp.WIN, 20)
	t.eq(Xp.CPU, 5)
	t.eq(Xp.CPU_DAILY_CAP, 100)
	-- Even halved, for the same person over and over, it pays several times more.
	t.ok(Xp.FINISH // 2 >= Xp.CPU * 4)
end)

t.test("the words shown say what is paid", function()
	t.eq(
		Xp.howLine(),
		"XP: real players give up to 60 a game, and 25 more for the day's first. CPU and practice give 5, up to 100 a day."
	)
end)

t.test("nothing sold gives XP", function()
	for _, item in Shop.items do
		local words = string.lower(item.key .. " " .. item.name)
		t.ok(not string.find(words, "xp") and not string.find(words, "boost"), words)
	end
end)
