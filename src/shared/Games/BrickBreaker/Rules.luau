--!strict
-- Brick Breaker Race: each has the same wall and their own ball. The ball's whole
-- flight, paddle to paddle, follows from where and how it was launched, so all a
-- player sends is where the paddle was when it came down.
-- Action: { n = which landing, x = the paddle's centre }.
local Check = require("../../Check")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type Player = {
	wall: { boolean }, -- the bricks standing now
	from: { boolean }, -- and when this flight set off
	n: number, -- landings so far
	t0: number, -- the flight's start, in match seconds
	x0: number,
	vx: number,
	hit: number, -- bricks of this flight already counted
	broken: number,
	paddle: number, -- where it was last seen, and when
	seen: number,
	cleared: number, -- when the wall was finished, or -1
}
export type State = { seed: number, total: number, over: boolean, solo: boolean?, players: { Player } }
export type Hit = { t: number, i: number }
export type Point = { t: number, x: number, y: number }
export type Flight = { time: number, x: number, hits: { Hit }, path: { Point } }

local Rules = {
	duration = 90,
	W = 100,
	H = 130,
	COLS = 8,
	ROWS = 6,
	TOP = 14, -- the wall's top edge
	BRICK = 5, -- one row's height
	LINE = 122, -- the paddle's top
	PADDLE = 24,
	R = 2,
	MOVE = 190, -- the paddle's top speed, units a second
}

local STEP = 1 / 200
local LATE, EARLY = 0.6, 0.25
local MISS = 1.2 -- seconds before the next ball after a miss

local function speed(wall: { boolean }, total: number): number
	local left = 0
	for _, standing in wall do
		if standing then
			left += 1
		end
	end
	return 82 + (total - left) * 0.7
end

local flights: { [string]: Flight } = {}
local cached = 0

local function key(wall: { boolean }, x0: number, vx: number): string
	local bits = table.create(#wall, "0")
	for i, standing in wall do
		if standing then
			bits[i] = "1"
		end
	end
	return `{table.concat(bits)}:{x0}:{vx}`
end

-- One flight from the paddle line back down to it. `total` sets the pace.
function Rules.fly(wall: { boolean }, total: number, x0: number, vx: number): Flight
	local id = key(wall, x0, vx)
	local known = flights[id]
	if known then
		return known
	end
	local left = table.clone(wall)
	local R, W, TOP, BRICK = Rules.R, Rules.W, Rules.TOP, Rules.BRICK
	local wide = W / Rules.COLS
	local bottom = Rules.LINE - R
	local pace = speed(wall, total)
	local x, y = x0, bottom
	local dx, dy = vx, -math.sqrt(math.max(pace * pace - vx * vx, 100))
	local hits: { Hit } = {}
	local path: { Point } = { { t = 0, x = x, y = y } }
	local t = 0

	local function brick(px: number, py: number): boolean
		local row = (py - TOP) // BRICK
		local col = px // wide
		if row < 0 or row >= Rules.ROWS or col < 0 or col >= Rules.COLS then
			return false
		end
		local i = row * Rules.COLS + col + 1
		if not left[i] then
			return false
		end
		left[i] = false
		table.insert(hits, { t = t, i = i })
		return true
	end

	for _ = 1, 6000 do
		t += STEP
		local turned = false
		local nx = x + dx * STEP
		if nx < R or nx > W - R then
			dx, turned = -dx, true
		elseif brick(nx + (if dx > 0 then R else -R), y) then
			dx, turned = -dx, true
		else
			x = nx
		end
		local ny = y + dy * STEP
		if ny < R then
			dy, turned = -dy, true
		elseif brick(x, ny + (if dy > 0 then R else -R)) then
			dy, turned = -dy, true
		else
			y = ny
		end
		if dy > 0 and y >= bottom then
			break
		end
		if turned then
			table.insert(path, { t = t, x = x, y = y })
		end
	end
	table.insert(path, { t = t, x = x, y = bottom })
	local flight = { time = t, x = x, hits = hits, path = path }
	cached += 1
	if cached > 200 then
		table.clear(flights)
		cached = 1
	end
	flights[id] = flight
	return flight
end

function Rules.flight(player: Player, total: number): Flight
	return Rules.fly(player.from, total, player.x0, player.vx)
end

-- Where a flight's ball is `t` seconds after it set off.
function Rules.at(flight: Flight, t: number): (number, number)
	local path = flight.path
	local last = path[1]
	for i = 2, #path do
		local point = path[i]
		if t <= point.t then
			local f = math.clamp((t - last.t) / math.max(point.t - last.t, STEP), 0, 1)
			return last.x + (point.x - last.x) * f, last.y + (point.y - last.y) * f
		end
		last = point
	end
	return last.x, last.y
end

-- The speed a ball leaves the paddle at: further from the middle, flatter.
function Rules.bounce(player: Player, total: number, ball: number, paddle: number): number
	local off = math.clamp((ball - paddle) / (Rules.PADDLE / 2 + Rules.R), -1, 1)
	local pace = speed(player.wall, total)
	local vx = off * 0.8 * pace
	if math.abs(vx) < 0.22 * pace then
		vx = (if off < 0 then -0.22 else 0.22) * pace
	end
	return vx
end

-- Count the bricks struck up to `upto`. Returns their places.
function Rules.count(player: Player, total: number, upto: number): { number }
	local hits = Rules.flight(player, total).hits
	local out = {}
	while true do
		local hit = hits[player.hit + 1]
		if not hit or player.t0 + hit.t > upto then
			return out
		end
		player.hit += 1
		player.wall[hit.i] = false
		player.broken += 1
		table.insert(out, hit.i)
		if player.broken == total then
			player.cleared = player.t0 + hit.t
		end
	end
end

-- The ball comes down. `paddle` is nil when nothing was heard. Returns the bricks
-- counted on the way and whether it was caught.
function Rules.land(player: Player, seed: number, total: number, paddle: number?): ({ number }, boolean)
	local flight = Rules.flight(player, total)
	local down = player.t0 + flight.time
	local hits = Rules.count(player, total, math.huge)
	local caught = paddle ~= nil and math.abs(flight.x - paddle) <= Rules.PADDLE / 2 + Rules.R
	if paddle then
		player.paddle = paddle
		player.seen = down
	end
	player.n += 1
	player.hit = 0
	player.from = table.clone(player.wall)
	if caught then
		player.t0 = down
		player.x0 = flight.x
		player.vx = Rules.bounce(player, total, flight.x, paddle :: number)
	else
		player.t0 = down + MISS
		player.x0 = Rules.W / 2
		player.vx = (if (seed + player.n) % 2 == 0 then 1 else -1) * (30 + (seed + player.n * 7) % 17)
	end
	return hits, caught
end

-- A wall that is the same seen from either side, with a few gaps.
function Rules.build(seed: number): ({ boolean }, number)
	local rng = Rng.new(seed)
	local wall = table.create(Rules.COLS * Rules.ROWS, false)
	local total = 0
	for row = 0, Rules.ROWS - 1 do
		for col = 0, Rules.COLS // 2 - 1 do
			if rng:float() < 0.82 or row == 0 then
				wall[row * Rules.COLS + col + 1] = true
				wall[row * Rules.COLS + Rules.COLS - col] = true
				total += 2
			end
		end
	end
	return wall, total
end

function Rules.new(seed: number, _first: number, options: Types.Options?): State
	local wall, total = Rules.build(seed)
	local players = {}
	for seat = 1, 2 do
		players[seat] = {
			wall = table.clone(wall),
			from = table.clone(wall),
			n = 0,
			t0 = 0.6,
			x0 = Rules.W / 2,
			vx = if seed % 2 == 0 then 34 else -34,
			hit = 0,
			broken = 0,
			paddle = Rules.W / 2,
			seen = 0,
			cleared = -1,
		}
	end
	local solo = options ~= nil and options.solo == true
	return { seed = seed, total = total, over = false, solo = solo, players = players }
end

function Rules.turn(_state: State): number
	return 0
end

-- When the ball of this seat next reaches the paddle.
function Rules.down(state: State, seat: number): number
	local player = state.players[seat]
	return player.t0 + Rules.flight(player, state.total).time
end

function Rules.validate(state: State, seat: number, action: unknown, now: number): boolean
	if state.over or type(action) ~= "table" then
		return false
	end
	local player = state.players[seat]
	local n, x = (action :: any).n, (action :: any).x
	if n ~= player.n or not Check.number(x, Rules.PADDLE / 2, Rules.W - Rules.PADDLE / 2) then
		return false
	end
	local down = Rules.down(state, seat)
	return down <= Rules.duration
		and now >= down - EARLY
		and now <= down + LATE
		-- no further than a paddle can have travelled since it was last seen
		and math.abs((x :: number) - player.paddle) <= Rules.MOVE * math.max(0, down - player.seen) + 3
end

local function landed(state: State, seat: number, paddle: number?): Types.Event
	local player = state.players[seat]
	local hits, caught = Rules.land(player, state.seed, state.total, paddle)
	return { kind = "land", seat = seat, caught = caught, bricks = hits }
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	return { landed(state, seat, action.x) }
end

function Rules.tick(state: State, now: number): { Types.Event }
	local events: { Types.Event } = {}
	if state.over then
		return events
	end
	local upto = math.min(now, Rules.duration)
	for seat, player in state.players do
		-- Practice: no ball is served to the empty seat.
		if player.cleared >= 0 or (state.solo and seat ~= 1) then
			continue
		end
		local hits = Rules.count(player, state.total, upto)
		if #hits > 0 then
			table.insert(events, { kind = "hit", seat = seat, bricks = hits } :: Types.Event)
		end
		local down = Rules.down(state, seat)
		if player.cleared < 0 and now > down + LATE and down <= Rules.duration then
			table.insert(events, landed(state, seat, nil) :: Types.Event)
		end
	end
	-- A moment's grace, so that the other one's later news can still arrive.
	for _, player in state.players do
		if player.cleared >= 0 and now > player.cleared + LATE then
			state.over = true
			table.insert(events, { kind = "cleared" } :: Types.Event)
			break
		end
	end
	return events
end

function Rules.finish(state: State, _now: number): { Types.Event }
	for _, player in state.players do
		Rules.count(player, state.total, Rules.duration)
	end
	state.over = true
	return { { kind = "time" } }
end

function Rules.result(state: State): Types.Result?
	if not state.over then
		return nil
	end
	local a, b = state.players[1], state.players[2]
	if state.solo then
		return { winner = 0, reason = if a.cleared >= 0 then "cleared" else "bricks", score = { a.broken, 0 } }
	end
	local winner = if a.broken > b.broken then 1 elseif b.broken > a.broken then 2 else 0
	if a.cleared >= 0 and b.cleared >= 0 then
		winner = if a.cleared < b.cleared then 1 elseif b.cleared < a.cleared then 2 else 0
	end
	return {
		winner = winner,
		reason = if a.cleared >= 0 or b.cleared >= 0
			then "cleared"
			elseif winner == 0 then "equal"
			else "bricks",
		score = { a.broken, b.broken },
	}
end

-- Nothing is hidden: the walls began the same.
function Rules.view(state: State, _seat: number): any
	local players = {}
	for seat, player in state.players do
		local copy = table.clone(player)
		copy.wall = table.clone(player.wall)
		copy.from = table.clone(player.from)
		players[seat] = copy
	end
	return {
		seed = state.seed,
		total = state.total,
		over = state.over,
		solo = state.solo,
		players = players,
		score = { state.players[1].broken, if state.solo then 0 else state.players[2].broken },
	}
end

return Rules
