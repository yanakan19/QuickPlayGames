--!strict
-- The computer decides once for each ball where its bat goes and when it swings. A
-- miss is a swing in the wrong place, so asking again cannot take it back.
local Rules = require("./Rules")

local Cpu = {}

-- miss: how often it misses, more as a rally goes on. spread: how far from the
-- moment it swings. aim: how near the edge of the bat it dares, to send it wide.
local LEVELS: { [string]: { miss: number, spread: number, aim: number } } = {
	easy = { miss = 0.24, spread = 0.11, aim = 0.25 },
	medium = { miss = 0.12, spread = 0.08, aim = 0.5 },
	hard = { miss = 0.05, spread = 0.05, aim = 0.8 },
}

function Cpu.next(state: Rules.State, seat: number, level: string, rng: any, now: number): (number, any?)
	local how = LEVELS[level] or LEVELS.medium
	if state.phase == "serve" then
		if state.server ~= seat then
			return 0.1, nil
		end
		return 0.9, { n = state.n, x = rng:range(0.5 - how.aim * 0.15, 0.5 + how.aim * 0.15) }
	end
	local ball = state.ball
	if state.phase ~= "rally" or not ball or ball.to ~= seat then
		return 0.05, nil
	end
	local at = ball.at + (rng:float() + rng:float() - 1) * how.spread
	local x = math.clamp(ball.x + rng:range(-how.aim, how.aim) * Rules.REACH, 0, 1)
	if rng:float() < how.miss + state.rally * 0.012 then
		local away = if ball.x < 0.5 then 1 else -1
		x = math.clamp(ball.x + away * (Rules.REACH + 0.12), 0, 1)
	end
	return math.max(0.01, at - now), { n = state.n, x = x, at = at }
end

return Cpu
