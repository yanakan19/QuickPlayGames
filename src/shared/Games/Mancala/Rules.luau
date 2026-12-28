--!strict
-- Mancala (Kalah): six pits a side, four stones in each.
-- Action: { pit = 1..6 }, counted left to right as the mover sees their own row.
-- The board is 14 places going counter-clockwise: 1..6 seat 1's pits, 7 their store,
-- 8..13 seat 2's pits, 14 their store.
local Rounds = require("../../Rounds")
local Check = require("../../Check")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type State = {
	pits: { number },
	turn: number,
	last: number, -- pit the latest move started from, 0 before the first
	winner: number,
	done: boolean,
}

export type Move = {
	seat: number,
	from: number,
	path: { number }, -- where each stone lands, in order
	again: boolean,
	over: boolean, -- one side ran out of stones: the game ends
	captured: { pit: number, opposite: number, count: number }?,
	-- At the end, the stones left in one side's pits go to that side's store.
	swept: { { seat: number, pits: { number }, count: number } },
}

local PITS = 6
local STONES = 4

local Rules = { turnSeconds = 30, PITS = PITS, STONES = STONES }

function Rules.store(seat: number): number
	return seat * 7
end

function Rules.index(seat: number, pit: number): number
	return (seat - 1) * 7 + pit
end

local function empty(pits: { number }, seat: number): boolean
	local base = (seat - 1) * 7
	for pit = base + 1, base + PITS do
		if pits[pit] ~= 0 then
			return false
		end
	end
	return true
end

-- Plays the move on `pits` and says what happened, so the screen can show it.
function Rules.sow(pits: { number }, seat: number, pit: number): Move
	local from = Rules.index(seat, pit)
	local store, skip = Rules.store(seat), Rules.store(3 - seat)
	local hand = pits[from]
	pits[from] = 0
	local path: { number } = {}
	local at = from
	while hand > 0 do
		at = at % 14 + 1
		if at ~= skip then
			pits[at] += 1
			hand -= 1
			table.insert(path, at)
		end
	end
	local move: Move = {
		seat = seat,
		from = from,
		path = path,
		again = at == store,
		over = false,
		captured = nil,
		swept = {},
	}

	local base = (seat - 1) * 7
	if at > base and at <= base + PITS and pits[at] == 1 then
		local opposite = 14 - at
		if pits[opposite] > 0 then
			local count = pits[opposite] + 1
			pits[at], pits[opposite] = 0, 0
			pits[store] += count
			move.captured = { pit = at, opposite = opposite, count = count }
		end
	end

	if empty(pits, 1) or empty(pits, 2) then
		move.again, move.over = false, true
		for side = 1, 2 do
			local left, count = {}, 0
			local first = (side - 1) * 7
			for i = first + 1, first + PITS do
				if pits[i] > 0 then
					table.insert(left, i)
					count += pits[i]
					pits[i] = 0
				end
			end
			if count > 0 then
				pits[Rules.store(side)] += count
				table.insert(move.swept, { seat = side, pits = left, count = count })
			end
		end
	end
	return move
end

-- Seconds between stones: easy to follow, a little quicker for a big handful.
function Rules.stepTime(stones: number): number
	return math.clamp(3 / math.max(1, stones), 0.16, 0.28)
end

-- How long the screen takes to show a move.
function Rules.moveTime(move: Move): number
	local seconds = #move.path * Rules.stepTime(#move.path) + 0.2
	if move.captured then
		seconds += 0.6
	end
	if #move.swept > 0 then
		seconds += 0.8
	end
	return seconds
end

function Rules.new(_seed: number, first: number): State
	local pits = table.create(14, STONES)
	pits[7], pits[14] = 0, 0
	return { pits = pits, turn = first, last = 0, winner = 0, done = false }
end

function Rules.turn(state: State): number
	return state.turn
end

function Rules.validate(state: State, seat: number, action: unknown, _now: number): boolean
	if state.done or state.turn ~= seat or type(action) ~= "table" then
		return false
	end
	local pit = (action :: any).pit
	return Check.int(pit, 1, PITS) and state.pits[Rules.index(seat, pit)] > 0
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	local move = Rules.sow(state.pits, seat, action.pit)
	state.last = move.from
	if move.over then
		state.done = true
		local a, b = state.pits[7], state.pits[14]
		state.winner = if a == b then 0 elseif a > b then 1 else 2
	elseif not move.again then
		state.turn = 3 - seat
	end
	-- The pause covers the sowing, so it doesn't eat the next player's time.
	return { { kind = "move", seat = seat, move = move, pause = Rules.moveTime(move) } :: Types.Event }
end

-- Any legal pit, chosen from the position so every device agrees.
function Rules.timeout(state: State, seat: number): any
	local hash = seat
	for i, stones in state.pits do
		hash = (hash * 31 + i * stones) % 1000003
	end
	local open: { number } = {}
	for pit = 1, PITS do
		if state.pits[Rules.index(seat, pit)] > 0 then
			table.insert(open, pit)
		end
	end
	return { pit = Rng.new(hash):pick(open) }
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	return { winner = state.winner, reason = "stones", score = { state.pits[7], state.pits[14] } }
end

function Rules.view(state: State, _seat: number): any
	return {
		pits = state.pits,
		turn = state.turn,
		last = state.last,
		winner = state.winner,
		done = state.done,
		score = { state.pits[7], state.pits[14] },
	}
end

return Rounds.wrap(Rules, { choices = { 1, 3 }, usual = 1 })
