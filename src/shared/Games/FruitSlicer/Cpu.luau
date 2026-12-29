--!strict
-- Decides for every fruit and bomb whether it will cut it and when in its flight,
-- the same way each time it is asked, then waits for that moment.
local Rng = require("../../Rng")
local Types = require("../../Types")
local Rules = require("./Rules")

local Cpu = {}

local SKILL = {
	easy = { fruit = 0.45, bomb = 0.2 },
	medium = { fruit = 0.68, bomb = 0.07 },
	hard = { fruit = 0.92, bomb = 0.01 },
}

function Cpu.next(
	state: Rules.State,
	seat: number,
	level: Types.Level,
	_rng: any,
	now: number
): (number, any?)
	local player = state.players[seat]
	if state.over then
		return 1, nil
	end
	local skill = SKILL[level]
	local best, soonest = nil, math.huge
	for i, item in Rules.items(state.seed) do
		if item.t > soonest then
			break
		end
		if not table.find(player.cut, i) then
			local rng = Rng.new((state.seed * 13 + i * 104729 + seat * 977) % 2147483000)
			rng:float() -- seeds close together start alike
			rng:float()
			if rng:float() < (if item.bomb then skill.bomb else skill.fruit) then
				local at = item.t + item.life * rng:range(0.25, 0.7)
				if at >= now - 0.15 and at >= player.last and at < soonest and at < Rules.duration then
					best, soonest = item, at
				end
			end
		end
	end
	if not best then
		return 0.5, nil
	end
	local x, y = Rules.at(best, soonest)
	return math.max(0, soonest - now), { at = soonest, x1 = x - 6, y1 = y + 3, x2 = x + 6, y2 = y - 3 }
end

return Cpu
