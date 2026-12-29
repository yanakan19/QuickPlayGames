--!strict
-- Looks at the next row only and steers for an open lane, one move at a time.
-- Now and then it picks a blocked one: far more often on the easier levels.
local Rng = require("../../Rng")
local Types = require("../../Types")
local Rules = require("./Rules")

local Cpu = {}

local SKILL = {
	easy = { slip = 0.03, react = 0.18 },
	medium = { slip = 0.012, react = 0.11 },
	hard = { slip = 0.003, react = 0.05 },
}

function Cpu.next(state: Rules.State, seat: number, level: Types.Level, rng: any, now: number): (number, any?)
	local player = state.players[seat]
	if state.over or player.out then
		return 1, nil
	end
	local i = player.passed + 1
	while Rules.time(i) <= now + 0.02 do
		i += 1
	end
	local skill = SKILL[level]
	local last = player.moves[#player.moves]
	local lane = if last then last.lane else player.lane
	local blocked = Rules.row(state.seed, i)
	-- the same answer every time this row is looked at
	local dice = Rng.new((state.seed * 17 + i * 104729 + seat * 977) % 2147483000)
	dice:float() -- seeds close together start alike
	dice:float()
	local slip = dice:float() < skill.slip
	local target, far = lane, 9
	for to = 1, Rules.LANES do
		if blocked[to] == slip and math.abs(to - lane) < far then
			target, far = to, math.abs(to - lane)
		end
	end
	local wait = skill.react * rng:range(0.7, 1.3)
	if target == lane then
		return math.max(0.05, Rules.time(i) - now + 0.03), nil
	end
	local at = now + wait
	return wait, { at = at, lane = lane + (if target > lane then 1 else -1) }
end

return Cpu
