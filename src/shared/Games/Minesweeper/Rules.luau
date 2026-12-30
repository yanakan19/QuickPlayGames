--!strict
-- Minesweeper as a race: the same field and the same safe opening for both,
-- first to open every safe square wins, else whoever has opened most when the
-- time is up. A mine freezes its finder for a while. options.rounds is the
-- field's rows (9, 12 or 15), not a count.
-- Action: { open = i }. Flags are the player's own notes and never leave the view.
local Check = require("../../Check")
local Types = require("../../Types")
local Board = require("./Board")

export type State = {
	seed: number, -- never leaves this side
	rows: number,
	mines: { boolean }, -- never leaves this side
	seen: { { number } }, -- per seat: Board.HIDDEN, 0 to 8, or Board.MINE
	cleared: { number }, -- squares each has opened beyond the opening
	goal: number, -- and how many there are to open
	frozen: { number }, -- match time until which each may not open
	hits: { number },
	winner: number, -- 0 until someone clears it
	over: boolean, -- time ran out
	solo: boolean?, -- practice: one field
	clearedAt: number?,
}

local USUAL = 9
local FREEZE = 10

local Rules = { duration = 240, FREEZE = FREEZE }

function Rules.new(seed: number, _first: number, options: Types.Options?): State
	local wanted = options and options.rounds
	local rows: number = if wanted and Board.MINES[wanted] then wanted else USUAL
	local mines, seen = Board.generate(seed, rows)
	local goal = Board.COLS * rows - Board.MINES[rows]
	for _, value in seen do
		goal -= if value ~= Board.HIDDEN then 1 else 0
	end
	return {
		seed = seed,
		rows = rows,
		mines = mines,
		seen = { seen, table.clone(seen) },
		cleared = { 0, 0 },
		goal = goal,
		frozen = { 0, 0 },
		hits = { 0, 0 },
		winner = 0,
		over = false,
		solo = options ~= nil and options.solo == true,
	}
end

function Rules.turn(_state: State): number
	return 0
end

local function ended(state: State): boolean
	return state.winner ~= 0 or state.over
end

function Rules.validate(state: State, seat: number, action: unknown, now: number): boolean
	if ended(state) or type(action) ~= "table" or now > Rules.duration or now < state.frozen[seat] then
		return false
	end
	local i = (action :: any).open
	return Check.int(i, 1, Board.COLS * state.rows) and state.seen[seat][i] == Board.HIDDEN
end

function Rules.apply(state: State, seat: number, action: any, now: number): { Types.Event }
	local i: number = action.open
	if state.mines[i] then
		state.seen[seat][i] = Board.MINE
		state.frozen[seat] = now + FREEZE
		state.hits[seat] += 1
		return { { kind = "boom", seat = seat, only = seat, cell = i } }
	end
	local opened = Board.open(state.mines, state.rows, state.seen[seat], i)
	state.cleared[seat] += #opened
	local events: { Types.Event } = { { kind = "open", seat = seat, only = seat, cells = opened } }
	if state.cleared[seat] >= state.goal then
		state.winner = seat
		state.clearedAt = now
		table.insert(events, { kind = "cleared", seat = seat } :: any)
	end
	return events
end

function Rules.finish(state: State, _now: number): { Types.Event }
	state.over = true
	return { { kind = "time" } }
end

-- Whole percent of the squares there were to open. 100 only when all are.
local function share(state: State, seat: number): number
	return math.floor(state.cleared[seat] * 100 / state.goal)
end

function Rules.result(state: State): Types.Result?
	if not ended(state) then
		return nil
	end
	local score = { share(state, 1), if state.solo then 0 else share(state, 2) }
	if state.solo then
		return { winner = 0, reason = if state.winner == 1 then "field cleared" else "time", score = score }
	end
	if state.winner ~= 0 then
		return { winner = state.winner, reason = "field cleared", score = score }
	end
	local a, b = state.cleared[1], state.cleared[2]
	local winner = if a == b then 0 elseif a > b then 1 else 2
	return { winner = winner, reason = "most cleared", score = score }
end

-- Practice keeps the whole seconds it took to clear the field.
function Rules.best(state: State, seat: number): number?
	local at = state.clearedAt
	return if at and state.winner == seat then math.max(1, math.ceil(at)) else nil
end

-- Where the mines are is never sent, and of the other player only the share.
function Rules.view(state: State, seat: number): any
	return {
		rows = state.rows,
		mines = Board.MINES[state.rows],
		cells = table.clone(state.seen[seat]),
		frozen = state.frozen[seat],
		done = ended(state),
		solo = state.solo,
		score = { share(state, 1), share(state, 2) },
	}
end

return Rules
