--!strict
-- The computer player: it aims at the hoop and misses by more or less according
-- to its level. It sees only what a player sees.
local Types = require("../../Types")
local Rules = require("./Rules")

local Cpu = {}

-- Typical miss, in rims (across and in strength alike).
local SPREAD: { [string]: number } = { easy = 1.42, medium = 1.1, hard = 0.9 }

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
	local function bell(): number
		return (rng:float() + rng:float() + rng:float() + rng:float() - 2) * 1.732
	end
	local spread = SPREAD[level]
	local aim = math.clamp(state.hoop.x + bell() * spread * Rules.RIM, -1, 1)
	local power = math.clamp(Rules.need(state.hoop.far) + bell() * spread * Rules.DEEP, 0, 1)
	return rng:range(0.6, 1.1), { n = state.taken, aim = aim, power = power }
end

return Cpu
