--!strict
-- There is nothing to decide in this game: every level just rolls.
local Rules = require("./Rules")

local Cpu = {}

function Cpu.next(state: Rules.State, seat: number, _level: string, rng: any, _now: number): (number, any?)
	if Rules.turn(state) ~= seat then
		return 0.2, nil
	end
	return rng:range(0.6, 1), { roll = true }
end

return Cpu
