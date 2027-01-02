--!strict
-- Lane Dodger: the same rows of blocks come down on both. Only the moment a row
-- reaches the car counts: the lane you are in then is either clear or it is not.
-- Action: { at = match time of the move, lane = the lane moved to }.
local Check = require("../../Check")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type Move = { at: number, lane: number }
export type Player = {
	lane: number, -- before every move still listed
	moves: { Move },
	passed: number, -- rows got through
	out: boolean,
}
export type State = { seed: number, over: boolean, solo: boolean?, players: { Player } }

local Rules = { duration = 90, LANES = 3 }

local LATE, EARLY = 0.6, 0.1

local times: { number } = { 2.4 }

-- When row `i` reaches the car. The rows come closer and closer together.
function Rules.time(i: number): number
	for n = #times + 1, i do
		times[n] = times[n - 1] + math.max(0.42, 1.05 - 0.011 * n)
	end
	return times[i]
end

-- Which lanes row `i` blocks. At least one is always open.
function Rules.row(seed: number, i: number): { boolean }
	local rng = Rng.new((seed * 31 + i * 7919) % 2147483000)
	rng:float() -- seeds close together start alike
	rng:float()
	local open = rng:int(1, 3)
	local blocked = { true, true, true }
	blocked[open] = false
	if i < 7 or rng:float() < 0.55 then
		blocked[(open + rng:int(0, 1)) % 3 + 1] = false
	end
	return blocked
end

function Rules.laneAt(player: Player, at: number): number
	local lane = player.lane
	for _, move in player.moves do
		if move.at > at then
			break
		end
		lane = move.lane
	end
	return lane
end

-- Judge every row that has arrived by `upto`. Returns how many were passed and
-- whether this is where the car crashed.
function Rules.advance(player: Player, seed: number, upto: number): (number, boolean)
	local passed = 0
	while not player.out do
		local i = player.passed + 1
		local at = Rules.time(i)
		if at > math.min(upto, Rules.duration) then
			break
		end
		if Rules.row(seed, i)[Rules.laneAt(player, at)] then
			player.out = true
			return passed, true
		end
		player.passed = i
		passed += 1
		while player.moves[1] and player.moves[1].at <= at do
			player.lane = (table.remove(player.moves, 1) :: Move).lane
		end
	end
	return passed, false
end

function Rules.new(seed: number, _first: number, options: Types.Options?): State
	local function player(): Player
		return { lane = 2, moves = {}, passed = 0, out = false }
	end
	local solo = options ~= nil and options.solo == true
	return { seed = seed, over = false, solo = solo, players = { player(), player() } }
end

function Rules.turn(_state: State): number
	return 0
end

function Rules.validate(state: State, seat: number, action: unknown, now: number): boolean
	local player = state.players[seat]
	if state.over or player.out or type(action) ~= "table" then
		return false
	end
	local at, lane = (action :: any).at, (action :: any).lane
	if not Check.number(at, 0, Rules.duration) or not Check.number(lane, 1, Rules.LANES) or lane % 1 ~= 0 then
		return false
	end
	local last = player.moves[#player.moves]
	local from = if last then last.lane else player.lane
	return math.abs((lane :: number) - from) == 1
		and (at :: number) >= now - LATE
		and (at :: number) <= now + EARLY
		and (not last or (at :: number) >= last.at + 0.03)
		-- a row already judged stays judged
		and (player.passed == 0 or (at :: number) > Rules.time(player.passed))
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	table.insert(state.players[seat].moves, { at = action.at, lane = action.lane })
	return { { kind = "move", seat = seat, lane = action.lane } }
end

local function judge(state: State, upto: number, events: { Types.Event })
	for seat, player in state.players do
		-- Practice: nobody is in the other car.
		if state.solo and seat ~= 1 then
			continue
		end
		local passed, crashed = Rules.advance(player, state.seed, upto)
		if crashed then
			table.insert(events, { kind = "crash", seat = seat, row = player.passed + 1 } :: Types.Event)
		elseif passed > 0 then
			table.insert(events, { kind = "pass", seat = seat } :: Types.Event)
		end
	end
end

function Rules.tick(state: State, now: number): { Types.Event }
	local events: { Types.Event } = {}
	if not state.over then
		judge(state, now - LATE, events)
	end
	return events
end

function Rules.finish(state: State, _now: number): { Types.Event }
	local events: { Types.Event } = {}
	judge(state, Rules.duration, events)
	state.over = true
	table.insert(events, { kind = "time" } :: Types.Event)
	return events
end

function Rules.result(state: State): Types.Result?
	local a, b = state.players[1], state.players[2]
	if state.solo then
		if not (state.over or a.out) then
			return nil
		end
		return { winner = 0, reason = if a.out then "crashed" else "time", score = { a.passed, 0 } }
	end
	local decided = state.over
		or (a.out and b.out)
		or (a.out and b.passed > a.passed)
		or (b.out and a.passed > b.passed)
	if not decided then
		return nil
	end
	local winner = if a.passed > b.passed then 1 elseif b.passed > a.passed then 2 else 0
	return {
		winner = winner,
		reason = if winner == 0 then "equal" else "further",
		score = { a.passed, b.passed },
	}
end

-- Nothing is hidden: the other car is drawn on the same road.
function Rules.view(state: State, _seat: number): any
	local players = {}
	for seat, player in state.players do
		local copy = table.clone(player)
		copy.moves = {}
		for i, move in player.moves do
			copy.moves[i] = table.clone(move)
		end
		players[seat] = copy
	end
	return {
		seed = state.seed,
		over = state.over,
		solo = state.solo,
		players = players,
		score = { state.players[1].passed, state.players[2].passed },
	}
end

return Rules
