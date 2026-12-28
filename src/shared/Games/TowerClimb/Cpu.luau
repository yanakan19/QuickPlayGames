--!strict
-- The computer player: it taps near the middle, more or less steadily according to
-- level, and decides when to rest from the same things a player sees.
local Types = require("../../Types")
local Rules = require("./Rules")

local Cpu = {}

-- spread: typical distance of a tap from the middle. rest: climbs before resting.
local LEVELS: { [string]: { spread: number, rest: number } } = {
	easy = { spread = 0.31, rest = 4 },
	medium = { spread = 0.25, rest = 3 },
	hard = { spread = 0.18, rest = 3 },
}

function Cpu.next(
	state: Rules.State,
	seat: number,
	level: Types.Level,
	rng: any,
	_now: number
): (number, any?)
	if state.done or state.turn ~= seat then
		return 0.3, nil
	end
	local skill = LEVELS[level]
	local other = 3 - seat
	-- with their tower finished there is nothing to rest for
	local last = state.height[other] >= state.top
	local enough = state.streak >= skill.rest
	if level == "easy" then
		enough = state.streak >= rng:int(2, 6)
	end
	if state.streak > 0 and enough and not last then
		return rng:range(0.5, 0.9), { n = state.actions, rest = true }
	end
	local bell = (rng:float() + rng:float() + rng:float() + rng:float() - 2) * 1.732
	local at = math.clamp(bell * skill.spread, -1, 1)
	return rng:range(0.5, 0.9), { n = state.actions, at = at }
end

return Cpu
