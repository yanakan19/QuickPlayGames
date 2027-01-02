--!strict
-- Ludo for two, from opposite corners, four tokens each. A six brings one out and
-- rolls again (a third six in a row is lost). Landing on the other's token sends
-- it home and earns a roll, except on a safe square. Home needs the exact number.
-- First with all four home wins. The die is rolled here.
-- Actions: { roll = true }, then { token = 1..4 } when there is a choice.
local Check = require("../../Check")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type State = {
	s: number, -- random generator position
	at: { { number } }, -- progress of each token: 0 yard, 1..51 track, 52..56 home run, 57 home
	turn: number,
	die: number, -- the last roll, 0 before any
	moving: boolean, -- a roll is waiting for a token to be chosen
	sixes: number, -- in a row, this turn
	rolls: number,
	winner: number?,
}

local Rules = {
	turnSeconds = 20,
	TRACK = 52,
	HOME = 57,
	CAP = 700, -- rolls, so that a match always ends
	START = { 0, 26 }, -- each seat's first square on the track
	SAFE = {
		[0] = true,
		[8] = true,
		[13] = true,
		[21] = true,
		[26] = true,
		[34] = true,
		[39] = true,
		[47] = true,
	},
	-- seconds of the animation
	DIE = 0.6,
	HOP = 0.13,
	BACK = 0.45,
}

function Rules.new(seed: number, first: number, _options: Types.Options?): State
	return {
		s = Rng.new(seed).s,
		at = { { 0, 0, 0, 0 }, { 0, 0, 0, 0 } },
		turn = first,
		die = 0,
		moving = false,
		sixes = 0,
		rolls = 0,
		winner = nil,
	}
end

function Rules.turn(state: State): number
	return if state.winner then 0 else state.turn
end

-- The square of the track a token at `progress` stands on, or nil off it.
function Rules.square(seat: number, progress: number): number?
	if progress < 1 or progress > 51 then
		return nil
	end
	return (Rules.START[seat] + progress - 1) % Rules.TRACK
end

-- Where `die` takes a token from `progress`, or nil if it cannot move.
function Rules.target(progress: number, die: number): number?
	if progress == 0 then
		return if die == 6 then 1 else nil
	end
	local to = progress + die
	return if to <= Rules.HOME then to else nil
end

function Rules.moves(state: State, seat: number, die: number): { number }
	local out = {}
	for token, progress in state.at[seat] do
		if Rules.target(progress, die) then
			table.insert(out, token)
		end
	end
	return out
end

function Rules.validate(state: State, seat: number, action: unknown, _now: number): boolean
	if state.winner or state.turn ~= seat or type(action) ~= "table" then
		return false
	end
	local a: any = action
	if not state.moving then
		return a.roll == true
	end
	return Check.int(a.token, 1, 4) and Rules.target(state.at[seat][a.token], state.die) ~= nil
end

local function pass(state: State, seat: number)
	state.turn = 3 - seat
	state.sixes = 0
end

local function total(list: { number }): number
	local sum = 0
	for _, progress in list do
		sum += progress
	end
	return sum
end

local function move(state: State, seat: number, token: number, events: { Types.Event })
	local from = state.at[seat][token]
	local to = Rules.target(from, state.die) :: number
	state.at[seat][token] = to
	state.moving = false
	local captured: { number } = {}
	local square = Rules.square(seat, to)
	if square and not Rules.SAFE[square] then
		local other = 3 - seat
		for i, progress in state.at[other] do
			if Rules.square(other, progress) == square then
				state.at[other][i] = 0
				table.insert(captured, i)
			end
		end
	end
	local hops = if from == 0 then 1 else to - from
	table.insert(
		events,
		{
			kind = "move",
			seat = seat,
			token = token,
			from = from,
			to = to,
			captured = captured,
			pause = hops * Rules.HOP + (if #captured > 0 then Rules.BACK else 0),
		} :: Types.Event
	)
	local all = true
	for _, progress in state.at[seat] do
		all = all and progress == Rules.HOME
	end
	if all then
		state.winner = seat
	elseif state.die ~= 6 and #captured == 0 and to ~= Rules.HOME then
		pass(state, seat)
	end
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	local events: { Types.Event } = {}
	if state.moving then
		move(state, seat, action.token, events)
		return events
	end
	local rng = Rng.new(0)
	rng.s = state.s
	local die = rng:int(1, 6)
	state.s = rng.s
	state.die = die
	state.rolls += 1
	state.sixes = if die == 6 then state.sixes + 1 else 0
	local choices = Rules.moves(state, seat, die)
	local lost = state.sixes >= 3
	table.insert(
		events,
		{
			kind = "roll",
			seat = seat,
			die = die,
			stuck = lost or #choices == 0,
			pause = Rules.DIE,
		} :: Types.Event
	)
	if state.rolls >= Rules.CAP then
		local a, b = total(state.at[1]), total(state.at[2])
		state.winner = if a == b then 0 elseif a > b then 1 else 2
	elseif lost or #choices == 0 then
		if die ~= 6 or lost then
			pass(state, seat)
		end
	else
		-- with nothing to choose between, it moves by itself
		local same = true
		for _, token in choices do
			same = same and state.at[seat][token] == state.at[seat][choices[1]]
		end
		if same then
			move(state, seat, choices[1], events)
		else
			state.moving = true
		end
	end
	return events
end

function Rules.timeout(state: State, seat: number): any
	if not state.moving then
		return { roll = true }
	end
	-- the token furthest on
	local best, far = 0, -1
	for _, token in Rules.moves(state, seat, state.die) do
		if state.at[seat][token] > far then
			best, far = token, state.at[seat][token]
		end
	end
	return { token = best }
end

-- Tokens each seat has home.
local function score(state: State): { number }
	local home = { 0, 0 }
	for seat = 1, 2 do
		for _, progress in state.at[seat] do
			home[seat] += if progress == Rules.HOME then 1 else 0
		end
	end
	return home
end

function Rules.result(state: State): Types.Result?
	local winner = state.winner
	if winner == nil then
		return nil
	end
	return { winner = winner, reason = "finish", score = score(state) }
end

function Rules.view(state: State, _seat: number): any
	return {
		at = { table.clone(state.at[1]), table.clone(state.at[2]) },
		turn = Rules.turn(state),
		die = state.die,
		moving = state.moving,
		winner = state.winner,
		score = score(state),
	}
end

return Rules
