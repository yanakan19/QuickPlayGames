--!strict
-- Word Bits: the same letter pieces for both, 90 seconds to slide them into words.
-- Action: { piece = 3, col = 2, row = 5 }, where that piece's first letter goes.
-- The score is what the layout on the grid is worth now. Solo: seat 1 alone.
local Rounds = require("../../Rounds")
local Rng = require("../../Rng")
local Types = require("../../Types")
local Board = require("./Board")

export type State = {
	pieces: { Board.Piece },
	at: { { Board.Spot } }, -- per seat
	score: { number },
	done: boolean,
	solo: boolean,
}

local Rules = { duration = 90 }

local function copy(spots: { Board.Spot }): { Board.Spot }
	local out = {}
	for i, spot in spots do
		out[i] = { spot[1], spot[2] }
	end
	return out
end

function Rules.new(seed: number, _first: number, options: Types.Options?): State
	local deal = Board.generate(Rng.new(seed))
	return {
		pieces = deal.pieces,
		at = { copy(deal.start), copy(deal.start) },
		score = { 0, 0 },
		done = false,
		solo = options ~= nil and options.solo == true,
	}
end

function Rules.turn(_state: State): number
	return 0
end

local function whole(value: unknown, most: number): boolean
	return type(value) == "number" and value >= 1 and value <= most and value % 1 == 0
end

function Rules.validate(state: State, seat: number, action: unknown, now: number): boolean
	if state.done or (seat ~= 1 and (seat ~= 2 or state.solo)) or now > Rules.duration then
		return false
	end
	if type(action) ~= "table" then
		return false
	end
	local move = action :: any
	return whole(move.piece, #state.pieces)
		and whole(move.col, Board.COLS)
		and whole(move.row, Board.ROWS)
		and Board.fits(state.pieces, state.at[seat], move.piece, move.col, move.row)
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	state.at[seat][action.piece] = { action.col, action.row }
	state.score[seat] = Board.score(state.pieces, state.at[seat])
	return {}
end

function Rules.finish(state: State, _now: number): { Types.Event }
	state.done = true
	return {}
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	local a, b = state.score[1], state.score[2]
	local winner = if state.solo then 1 elseif a == b then 0 elseif a > b then 1 else 2
	return { winner = winner, reason = "points", score = { a, b } }
end

function Rules.best(state: State, seat: number): number?
	return if state.score[seat] > 0 then state.score[seat] else nil
end

-- The other player's layout is never sent.
function Rules.view(state: State, seat: number): any
	return {
		pieces = state.pieces,
		at = state.at[seat],
		score = state.score,
		done = state.done,
		solo = if state.solo then true else nil,
	}
end

return Rounds.wrap(Rules, { choices = { 1, 3 }, usual = 1 })
