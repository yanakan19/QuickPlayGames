--!strict
-- Checkers (English draughts). The seat that moves first plays up the board.
-- Action: { from = 1..64, to = 1..64 }, one step or one jump. A run of jumps is
-- several actions: the turn stays until that piece can jump no further.
local Check = require("../../Check")
local Types = require("../../Types")
local Board = require("./Board")
local Search = require("./Search")

export type State = {
	board: { number },
	white: number, -- which seat moves up
	turn: number,
	chain: number, -- square of the piece that must jump again, else 0
	quiet: number, -- turns by either side since a capture or crowning
	keys: { string }, -- earlier positions that could still come back
	last: { from: number, to: number }?,
	taken: { number }, -- by seat: pieces that seat has captured
	done: boolean,
	winner: number,
	reason: string,
}

-- Forty moves by each side.
local QUIET_LIMIT = 80

local Rules = { turnSeconds = 45 }

function Rules.side(state: State, seat: number): number
	return if seat == state.white then 1 else -1
end

function Rules.new(_seed: number, first: number): State
	local board = Board.start()
	return {
		board = board,
		white = first,
		turn = first,
		chain = 0,
		quiet = 0,
		keys = { Board.key(board, 1) },
		taken = { 0, 0 },
		done = false,
		winner = 0,
		reason = "",
	}
end

function Rules.turn(state: State): number
	return state.turn
end

local function find(state: State, action: any): Board.Hop?
	if not Check.int(action.from, 1, 64) or not Check.int(action.to, 1, 64) then
		return nil
	end
	for _, hop in Board.hops(state.board, Rules.side(state, state.turn), state.chain) do
		if hop.from == action.from and hop.to == action.to then
			return hop
		end
	end
	return nil
end

function Rules.validate(state: State, seat: number, action: unknown, _now: number): boolean
	if state.done or state.turn ~= seat or type(action) ~= "table" then
		return false
	end
	return find(state, action) ~= nil
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	local hop = find(state, action) :: Board.Hop
	local man = math.abs(state.board[hop.from]) == 1
	local board = table.clone(state.board)
	local crowned, again = Board.make(board, hop)
	state.board = board
	state.last = { from = hop.from, to = hop.to }
	if hop.over then
		state.taken[seat] += 1
	end
	local event: Types.Event = {
		kind = "move",
		seat = seat,
		from = hop.from,
		to = hop.to,
		over = hop.over,
		crowned = crowned,
		again = again,
		-- The clock waits while the piece glides.
		pause = 0.4,
	}
	if hop.over or crowned then
		state.quiet = 0
	else
		state.quiet += 1
	end
	if again then
		state.chain = hop.to
		return { event }
	end
	state.chain = 0
	state.turn = 3 - seat

	-- After a capture or a man's move no earlier position can come back.
	if hop.over or man then
		table.clear(state.keys)
	end
	local side = Rules.side(state, state.turn)
	local key = Board.key(board, side)
	local repeats = 0
	for _, earlier in state.keys do
		repeats += if earlier == key then 1 else 0
	end
	table.insert(state.keys, key)

	local reason: string? = nil
	if #Board.hops(board, side, 0) == 0 then
		local left = false
		for _, piece in board do
			left = left or piece * side > 0
		end
		reason, state.winner = if left then "no moves" else "all taken", seat
	elseif repeats >= 2 then
		reason = "repetition"
	elseif state.quiet >= QUIET_LIMIT then
		reason = "forty moves"
	end
	if reason then
		state.done, state.reason = true, reason
		-- Time for the last move to be seen before the result covers it.
		event.pause = 1
		return { event, { kind = "over", seat = state.winner, reason = reason } }
	end
	return { event }
end

-- A quick, sensible move for a player whose time ran out.
function Rules.timeout(state: State, seat: number): any
	local side = Rules.side(state, seat)
	local hop = Search.best(state.board, side, state.chain, { depth = 2, history = state.keys })
	return { from = hop.from, to = hop.to }
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	return { winner = state.winner, reason = state.reason }
end

function Rules.view(state: State, _seat: number): any
	return {
		board = state.board,
		white = state.white,
		turn = state.turn,
		chain = state.chain,
		last = state.last,
		score = { state.taken[1], state.taken[2] },
		done = state.done,
	}
end

return Rules
