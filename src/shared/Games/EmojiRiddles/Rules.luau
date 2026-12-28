--!strict
-- Emoji Riddles: Flags' clock and scoring, asked what a few emojis stand for.
-- Action: { round = current round, choice = 1..4 }
local Rng = require("../../Rng")
local Types = require("../../Types")
local Flags = require("../Flags/Rules")
local Riddles = require("./Riddles")

export type State = Flags.State

local Rules = table.clone(Flags)

Rules.ASK = 12

export type Riddle = { emojis: string, answer: string, wrong: { string } }

local riddles: { { Riddle } } = {}
for difficulty, lines in Riddles do
	riddles[difficulty] = {}
	for i, line in lines do
		local parts = string.split(line, "|")
		riddles[difficulty][i] =
			{ emojis = parts[1], answer = parts[2], wrong = { parts[3], parts[4], parts[5] } }
	end
end
(Rules :: any).riddles = riddles

function Rules.new(seed: number, first: number, options: Types.Options?): State
	-- Flags sets up the match and its length; only the questions are our own.
	local state = Flags.new(seed, first, options)
	local total = #state.rounds
	local rng = Rng.new(seed)
	local split = if total == 5 then { 2, 2, 1 } elseif total == 15 then { 6, 5, 4 } else { 4, 3, 3 }
	local rounds: { Flags.Round } = {}
	for difficulty, count in split do
		local pool = table.clone(riddles[difficulty])
		rng:shuffle(pool)
		for i = 1, count do
			local riddle = pool[i]
			local choices = table.clone(riddle.wrong)
			rng:shuffle(choices)
			local answer = rng:int(1, 4)
			table.insert(choices, answer, riddle.answer)
			table.insert(rounds, { id = riddle.emojis, choices = choices, answer = answer })
		end
	end
	state.rounds = rounds
	state.ask = Rules.ASK
	return state
end

-- Only the question in hand: never a coming one, and no answer before the reveal.
function Rules.view(state: State, seat: number): any
	local round = state.rounds[state.round]
	local view = Flags.board(state, seat)
	view.emojis = round.id
	view.choices = table.clone(round.choices)
	return view
end

return Rules
