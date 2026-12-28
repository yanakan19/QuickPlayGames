--!strict
-- A reaction time drawn around the level's own. It looks only at whether the panel
-- is green, never at when it will be.
local Rules = require("./Rules")

local Cpu = {}

local LEVELS: { [string]: number } = { easy = 318, medium = 290, hard = 265 } -- usual ms
local SPREAD = 45

function Cpu.next(state: Rules.State, seat: number, level: string, rng: any, _now: number): (number, any?)
	if state.done or state.phase ~= "go" or state.picks[seat] ~= 0 then
		return 0.03, nil
	end
	-- Three even draws make a fair bell, about one spread wide.
	local bell = (rng:float() + rng:float() + rng:float() - 1.5) * 2
	local ms = math.floor((LEVELS[level] or LEVELS.medium) + bell * SPREAD)
	return ms / 1000, { round = state.round, ms = ms }
end

return Cpu
