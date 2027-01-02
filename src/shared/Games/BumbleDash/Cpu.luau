--!strict
-- Flaps when it would sink below where it wants to be in the next gap. Each gap
-- it misjudges by its own amount: more on the easier levels.
local Rng = require("../../Rng")
local Types = require("../../Types")
local Rules = require("./Rules")

local Cpu = {}

local SKILL = {
	easy = 17,
	medium = 13,
	hard = 7,
}

function Cpu.next(
	state: Rules.State,
	seat: number,
	level: Types.Level,
	_rng: any,
	now: number
): (number, any?)
	local player = state.players[seat]
	if state.over or player.out then
		return 1, nil
	end
	local i = player.passed + 1
	-- the gap it is still inside comes before the next one
	while (now - Rules.time(i)) * Rules.SPEED >= Rules.WIDE / 2 + Rules.RX do
		i += 1
	end
	local _, bottom = Rules.gap(state.seed, i)
	local dice = Rng.new((state.seed * 17 + i * 104729 + seat * 977) % 2147483000)
	dice:float() -- seeds close together start alike
	dice:float()
	local miss: number = SKILL[level] or 13
	local floor = bottom - Rules.RY - 6 + dice:range(-miss, miss * 0.7)
	local y, v = Rules.at(player, now + 0.05)
	local last = player.flaps[#player.flaps]
	if v >= 0 and y >= floor and (not last or now >= last + 0.12) then
		return 0.05, { at = now }
	end
	return 0.03, nil
end

return Cpu
