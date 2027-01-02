--!strict
-- Aims at the target and misses by more or less, according to the level.
local Rules = require("./Rules")

local Cpu = {}

local SPREAD: { [string]: number } = { easy = 1, medium = 0.5, hard = 0.22 }

function Cpu.next(state: Rules.State, seat: number, level: string, rng: any, now: number): (number, any?)
	if state.done or state.phase ~= "run" or state.stops[seat] >= 0 then
		return 0.1, nil
	end
	local spread = SPREAD[level] or SPREAD.medium
	local at = state.target + rng:range(-spread, spread)
	local elapsed = now - state.phaseAt
	at = math.max(at, elapsed + 0.05)
	return at - elapsed, { round = state.round, at = math.round(at * 100) / 100 }
end

return Cpu
