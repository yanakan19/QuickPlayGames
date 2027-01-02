--!strict
local t = require("./t")
local Flairs = require("../../src/shared/Flairs")
local Rewards = require("../../src/shared/Rewards")

local fresh = { day = 0, streak = 0, best = 0 }

t.test("one claim a day, and days in a row add up", function()
	local a = Rewards.claim(fresh, 100) :: Rewards.Claim
	t.eq(a, { day = 100, streak = 1, best = 1 })
	t.eq(Rewards.claim(a, 100), nil)
	t.eq(Rewards.claim(a, 99), nil, "a clock that went back gives nothing")
	local b = Rewards.claim(a, 101) :: Rewards.Claim
	t.eq(b, { day = 101, streak = 2, best = 2 })
end)

t.test("a missed day starts again but the best stays", function()
	local claim = { day = 100, streak = 5, best = 5 }
	t.eq(Rewards.streak(claim, 101), 5)
	t.eq(Rewards.streak(claim, 102), 0)
	t.eq(Rewards.claim(claim, 102), { day = 102, streak = 1, best = 5 })
end)

t.test("goals, the free theme and the flairs that go with them", function()
	t.eq((Rewards.next(fresh) :: any).days, 3)
	t.eq((Rewards.next({ day = 1, streak = 1, best = 7 }) :: any).theme, "sunset")
	t.eq(Rewards.next({ day = 1, streak = 1, best = 30 }), nil)
	t.ok(not Rewards.themeUnlocked({ day = 1, streak = 13, best = 13 }))
	t.ok(Rewards.themeUnlocked({ day = 1, streak = 1, best = 14 }))
	t.ok(not Rewards.themeUnlocked(nil))
	for _, goal in Rewards.goals do
		if goal.flair then
			local flair = Flairs.byId[goal.flair]
			t.ok(flair and flair.need == goal.days, goal.flair)
		end
	end
	local status = Flairs.status({ claim = { day = 1, streak = 1, best = 7 }, bestFair = 3 }, {})
	t.ok(status.regular.unlocked and status.devoted.unlocked and not status.loyal.unlocked)
	t.ok(status.onARoll.unlocked and not status.unstoppable.unlocked)
end)

t.test("only real wins move a win streak", function()
	t.eq(Rewards.fairRun(2, "win", true, 1), 3)
	t.eq(Rewards.fairRun(2, "win", false, 1), 2, "they gave up")
	t.eq(Rewards.fairRun(2, "win", true, 4), 2, "the same person again")
	t.eq(Rewards.fairRun(2, "draw", true, 1), 2)
	t.eq(Rewards.fairRun(2, "loss", false, 9), 0)
end)

t.test("a friend counts once, and never yourself", function()
	t.eq(Rewards.bring({}, 5, 1), { 5 })
	t.eq(Rewards.bring({ 5 }, 5, 1), nil)
	t.eq(Rewards.bring({}, 1, 1), nil)
	t.eq(Rewards.bring({}, 0, 1), nil)
	local full = {}
	for i = 1, Rewards.MOST_FRIENDS do
		full[i] = i + 100
	end
	t.eq(Rewards.bring(full, 999, 1), nil)
end)

t.done()
