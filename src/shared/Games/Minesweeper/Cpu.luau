--!strict
-- Reasons from what its own seat can see, then opens one square at a person's
-- pace. Now and then it is careless and opens a square it has not worked out.
local Breathe = require("../../Breathe")
local Rng = require("../../Rng")
local Types = require("../../Types")
local Board = require("./Board")
local Rules = require("./Rules")

local Cpu = {}

-- Seconds a square, and how often a careless one.
local PACE: { [string]: number } = { easy = 3.1, medium = 2.37, hard = 1.9 }
local CARELESS: { [string]: number } = { easy = 0.03, medium = 0.02, hard = 0.01 }

function Cpu.next(state: Rules.State, seat: number, level: Types.Level, rng: any, now: number): (number, any?)
	if Rules.result(state) then
		return 1, nil
	end
	if now < state.frozen[seat] then
		return state.frozen[seat] - now + 0.2, nil
	end
	local seen = state.seen[seat]
	local marked: { [number]: boolean } = {}
	local safe: { number } = {}
	while true do
		local found, mined = Board.deduce(seen, state.rows, marked)
		safe = found
		if #found > 0 or #mined == 0 then
			break
		end
		for _, i in mined do
			marked[i] = true
		end
		Breathe()
	end
	if #safe == 0 or rng:chance(CARELESS[level]) then
		local guesses = {}
		for i, value in seen do
			if value == Board.HIDDEN and not marked[i] then
				table.insert(guesses, i)
			end
		end
		if #guesses > 0 then
			safe = guesses
		end
	end
	if #safe == 0 then
		return 1, nil
	end
	-- Quicker in one match than in the next, as people are.
	local mood = Rng.new(state.seed % 100003 + seat * 7919)
	for _ = 1, 4 do
		mood:float()
	end
	local wait = PACE[level] * mood:range(0.55, 1.45) * rng:range(0.5, 1.5)
	return math.max(0.6, wait), { open = rng:pick(safe) }
end

return Cpu
