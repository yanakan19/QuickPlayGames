-- Rewards for coming back and for winning: free flairs and one free theme. The
-- server counts, by its own clock and in saved data. Days are UTC. Pure data and
-- logic, used by both sides.
local Rewards = {}

-- Claimed once a day. `day` is the last day claimed, `streak` the days in a row
-- up to then, `best` the most there has been.
export type Claim = { day: number, streak: number, best: number }

-- What a run of days unlocks, fewest days first.
export type Goal = { days: number, name: string, flair: string?, theme: string? }
Rewards.goals = {
	{ days = 3, name = "Regular flair", flair = "regular" },
	{ days = 7, name = "Devoted flair", flair = "devoted" },
	{ days = 14, name = "Sunset theme", theme = "sunset" },
	{ days = 30, name = "Loyal flair", flair = "loyal" },
} :: { Goal }

Rewards.THEME = "sunset"
-- Wins against the same person that move a win streak on, a day.
Rewards.SAME_OPPONENT = 3

function Rewards.day(time: number): number
	return math.floor(time / 86400)
end

-- The days in a row that still stand: gone after a whole day missed.
function Rewards.streak(claim: Claim, today: number): number
	return if claim.day >= today - 1 then claim.streak else 0
end

-- nil if today has been claimed.
function Rewards.claim(claim: Claim, today: number): Claim?
	if claim.day >= today then
		return nil
	end
	local streak = Rewards.streak(claim, today) + 1
	return { day = today, streak = streak, best = math.max(claim.best, streak) }
end

-- The goal being worked towards, or nil once everything is unlocked.
function Rewards.next(claim: Claim): Goal?
	for _, goal in Rewards.goals do
		if claim.best < goal.days then
			return goal
		end
	end
	return nil
end

function Rewards.themeUnlocked(claim: Claim?): boolean
	for _, goal in Rewards.goals do
		if goal.theme == Rewards.THEME then
			return claim ~= nil and claim.best >= goal.days
		end
	end
	return false
end

-- A win streak against people that only real wins move. A loss ends it. A win the
-- other player gave up, or one more against the same person than counts in a day,
-- neither adds to it nor ends it; a draw does neither too.
function Rewards.fairRun(run: number, outcome: string, real: boolean, timesToday: number): number
	if outcome == "loss" then
		return 0
	elseif outcome == "win" and real and timesToday <= Rewards.SAME_OPPONENT then
		return run + 1
	end
	return run
end

-- Friends brought to the game. The list with `friend` on it, or nil if they cannot
-- be counted: yourself, someone already counted, or the list is full.
Rewards.MOST_FRIENDS = 20
function Rewards.bring(friends: { number }, friend: number, me: number): { number }?
	if friend <= 0 or friend == me or table.find(friends, friend) or #friends >= Rewards.MOST_FRIENDS then
		return nil
	end
	local list = table.clone(friends)
	table.insert(list, friend)
	return list
end

return Rewards
