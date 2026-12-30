--!strict
-- Bumble Dash: a bee beats its wings through the gaps between hanging hives and
-- brick stacks. Both fly the same course on the same clock. Where a bee is follows
-- from when it flapped, judged in fixed steps with only + - * /, so the server and
-- the screen agree. Action: { at = match time of the flap }.
local Check = require("../../Check")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type Player = {
	y: number, -- height and speed at time `t`, when it last flapped
	v: number,
	t: number,
	flaps: { number }, -- accepted and not yet reached by the judging
	step: number, -- judged this far, in steps of 1/60 s
	passed: number, -- gaps got through
	out: boolean,
}
export type State = { seed: number, solo: boolean, over: boolean, players: { Player } }

-- The world, in art pixels: y grows downwards.
local Rules = {
	duration = 120,
	W = 144,
	H = 192,
	GROUND = 170,
	X = 40, -- where the bee flies
	RX = 5, -- half of what of it can hit
	RY = 4,
	WIDE = 24, -- an obstacle
	SPEED = 55, -- pixels a second
	GRAVITY = 420,
	FLAP = 122, -- upward speed a wingbeat gives
	HOVER = 2, -- seconds it waits for the first flap
	FIRST = 3.2, -- when the first gap reaches the bee
	EVERY = 1.45,
}

local STEPS = 60
local LATE, EARLY = 0.6, 0.1

function Rules.time(i: number): number
	return Rules.FIRST + (i - 1) * Rules.EVERY
end

-- Gap `i`: its top and bottom. They narrow as the flight goes on.
function Rules.gap(seed: number, i: number): (number, number)
	local rng = Rng.new((seed * 31 + i * 7919) % 2147483000)
	rng:float() -- seeds close together start alike
	rng:float()
	local tall = math.max(44, 57 - i // 3)
	local reach = if i == 1 then 8 else 34
	local middle = 84 + rng:int(-reach, reach)
	return middle - tall // 2, middle - tall // 2 + tall
end

-- Height and speed at `at`, `flaps` being those still to come since the player's
-- last judged one.
function Rules.at(player: Player, at: number): (number, number)
	local y, v, t = player.y, player.v, player.t
	for _, flap in player.flaps do
		if flap > at then
			break
		end
		local d = math.max(0, flap - t)
		y += v * d + Rules.GRAVITY / 2 * d * d
		v, t = -Rules.FLAP, math.max(flap, t)
	end
	local d = math.max(0, at - t)
	return y + v * d + Rules.GRAVITY / 2 * d * d, v + Rules.GRAVITY * d
end

local function hits(seed: number, i: number, y: number, t: number): boolean
	local dx = (Rules.time(i) - t) * Rules.SPEED
	if math.abs(dx) >= Rules.WIDE / 2 + Rules.RX then
		return false
	end
	local top, bottom = Rules.gap(seed, i)
	return y - Rules.RY < top or y + Rules.RY > bottom
end

-- Judge every step up to `upto`. Returns how many gaps were passed and whether
-- this is where the flight ended.
function Rules.advance(player: Player, seed: number, upto: number): (number, boolean)
	local passed = 0
	local last = math.floor(math.min(upto, Rules.duration) * STEPS)
	while not player.out and player.step < last do
		local step = player.step + 1
		local t = step / STEPS
		while player.flaps[1] and player.flaps[1] <= t do
			local flap = table.remove(player.flaps, 1) :: number
			local d = math.max(0, flap - player.t)
			player.y += player.v * d + Rules.GRAVITY / 2 * d * d
			player.v, player.t = -Rules.FLAP, math.max(flap, player.t)
		end
		local y = Rules.at(player, t)
		player.step = step
		local i = player.passed + 1
		if y + Rules.RY >= Rules.GROUND or hits(seed, i, y, t) then
			player.out = true
			return passed, true
		end
		if (t - Rules.time(i)) * Rules.SPEED >= Rules.WIDE / 2 + Rules.RX then
			player.passed = i
			passed += 1
		end
	end
	return passed, false
end

function Rules.new(seed: number, _first: number, options: Types.Options?): State
	local function player(): Player
		return { y = 84, v = 0, t = Rules.HOVER, flaps = {}, step = 0, passed = 0, out = false }
	end
	return {
		seed = seed,
		solo = options ~= nil and options.solo == true,
		over = false,
		players = { player(), player() },
	}
end

function Rules.turn(_state: State): number
	return 0
end

function Rules.validate(state: State, seat: number, action: unknown, now: number): boolean
	local player = state.players[seat]
	if state.over or player.out or (state.solo and seat ~= 1) or type(action) ~= "table" then
		return false
	end
	local at = (action :: any).at
	if not Check.number(at, 0, Rules.duration) then
		return false
	end
	local last = player.flaps[#player.flaps]
	return (at :: number) >= now - LATE
		and (at :: number) <= now + EARLY
		and (not last or (at :: number) >= last + 0.06)
		-- a moment already judged stays judged
		and (at :: number) > player.step / STEPS
		and (at :: number) >= player.t - (if player.t == Rules.HOVER then Rules.HOVER else 0)
end

local function flap(player: Player, at: number)
	-- the first wingbeat may come before the hover is over
	if player.t == Rules.HOVER and at < player.t and #player.flaps == 0 then
		player.t = at
	end
	table.insert(player.flaps, at)
end

Rules.flap = flap

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	flap(state.players[seat], action.at)
	return { { kind = "flap", seat = seat } }
end

local function judge(state: State, upto: number, events: { Types.Event })
	for seat, player in state.players do
		if state.solo and seat ~= 1 then
			continue
		end
		local passed, ended = Rules.advance(player, state.seed, upto)
		if ended then
			table.insert(events, { kind = "crash", seat = seat } :: Types.Event)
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
		if state.over or a.out then
			return { winner = 1, reason = "flight over", score = { a.passed, 0 } }
		end
		return nil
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

function Rules.best(state: State, seat: number): number?
	local passed = state.players[seat].passed
	return if passed > 0 then passed else nil
end

function Rules.view(state: State, _seat: number): any
	local players = {}
	for seat, player in state.players do
		local copy = table.clone(player)
		copy.flaps = table.clone(player.flaps)
		players[seat] = copy
	end
	return {
		seed = state.seed,
		solo = if state.solo then true else nil,
		over = state.over,
		players = players,
		score = { state.players[1].passed, state.players[2].passed },
	}
end

return Rules
