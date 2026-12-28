--!strict
-- Each level draws the clue on which the animal comes to it: easy late, hard early.
-- The engine holds the answer back until then.
local Rules = require("./Rules")

local Cpu = {}

-- The chance of having it by clue 1 to 5.
local LEVELS: { [string]: { number } } = {
	easy = { 0.01, 0.1, 0.31, 0.64, 0.92 },
	medium = { 0.02, 0.13, 0.39, 0.72, 0.95 },
	hard = { 0.04, 0.2, 0.48, 0.79, 0.97 },
}

function Cpu.next(state: Rules.State, seat: number, level: string, rng: any, now: number): (number, any?)
	if state.done or state.phase ~= "ask" or state.solved[seat] ~= 0 or state.locked[seat] >= Rules.CLUES then
		return 0.2, nil
	end
	local by = LEVELS[level] or LEVELS.medium
	local roll = rng:float()
	local clue = 1
	while clue <= Rules.CLUES and roll >= by[clue] do
		clue += 1
	end
	local answer = state.rounds[state.round].answer
	local choice = answer
	if clue > Rules.CLUES then
		-- Never worked it out: a last guess.
		clue = Rules.CLUES
		choice = (answer - 1 + rng:int(1, Rules.NAMES - 1)) % Rules.NAMES + 1
		if table.find(state.wrong[seat], choice) then
			choice = answer % Rules.NAMES + 1
		end
	end
	local wait = (clue - 1) * Rules.EVERY + rng:range(1, 3) - (now - state.phaseAt)
	return math.max(0.3, wait), { round = state.round, choice = choice }
end

return Cpu
