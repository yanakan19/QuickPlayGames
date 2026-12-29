--!strict
-- Takes a while to see each difference, less on the harder levels, and sometimes
-- taps something that is the same in both.
local Types = require("../../Types")
local Rules = require("./Rules")

local Cpu = {}

local SKILL = {
	easy = { low = 11, high = 20, wrong = 0.25 },
	medium = { low = 7, high = 12, wrong = 0.12 },
	hard = { low = 5, high = 9, wrong = 0.04 },
}

function Cpu.next(state: Rules.State, seat: number, level: Types.Level, rng: any, now: number): (number, any?)
	if state.over then
		return 1, nil
	end
	local skill = SKILL[level]
	local left = {}
	for _, cell in state.pair.answers do
		local found = false
		for _, each in state.found do
			found = found or each.cell == cell
		end
		if not found then
			table.insert(left, cell)
		end
	end
	local wait = math.max(rng:range(skill.low, skill.high), state.lock[seat] - now + 0.1)
	if rng:float() < skill.wrong then
		local cell = rng:int(1, 15)
		if not table.find(state.pair.answers, cell) then
			return wait / 2, { cell = cell }
		end
	end
	return wait, if #left > 0 then { cell = left[rng:int(1, #left)] } else nil
end

return Cpu
