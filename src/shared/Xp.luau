--!strict
-- XP amounts and the level curve.
local Xp = {
	-- A match against a real person pays far more than one against the computer.
	FINISH = 40,
	WIN = 20,
	FIRST_OF_DAY = 25,
	CPU = 5,
	CPU_DAILY_CAP = 100,
	MIN_MATCH_SECONDS = 20, -- shorter matches earn nothing
	SAME_OPPONENT_FULL = 10, -- per day; after this, half XP
}

-- XP needed to go from `level` to the next one.
function Xp.cost(level: number): number
	return 50 + 25 * (level - 1)
end

-- Total XP -> level, XP into that level, XP the level needs.
function Xp.progress(xp: number): (number, number, number)
	local level, left = 1, math.max(0, xp)
	while left >= Xp.cost(level) do
		left -= Xp.cost(level)
		level += 1
	end
	return level, left, Xp.cost(level)
end

-- The same, in the words shown on screen. "Up to": a short, abandoned or often
-- repeated match pays less.
function Xp.peopleLine(): string
	return `Real players: up to {Xp.FINISH + Xp.WIN} XP a game`
end

function Xp.soloLine(): string
	return `CPU and practice: {Xp.CPU} XP, {Xp.CPU_DAILY_CAP} a day at most`
end

return Xp
