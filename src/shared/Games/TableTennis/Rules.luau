--!strict
-- Table Tennis: the ball flies to a spot at the other end of the table and that
-- player taps there as it arrives. Where the tap lands on the bat sends it left or
-- right; a well timed one is faster. Rallies speed up.
--
-- Made to be fair on a slow connection. The server alone sets where the ball goes
-- and when it arrives, counted from when it heard of the last hit, so nobody loses
-- time to the other's delay. A swing says when it was made on the player's own
-- clock; the server takes that only if it is recent, and judges it itself. A miss is
-- not called until a late message has had time to arrive.
-- Actions: { n = ball, x = 0..1 } (serve), { n = ball, x = 0..1, at = seconds } (swing).
-- x runs from seat 1's left to right; seat 2's screen is mirrored.
local Check = require("../../Check")
local Rounds = require("../../Rounds")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type Ball = {
	to: number, -- the seat it is coming to
	from: number, -- x it was hit from
	x: number, -- x it arrives at
	start: number, -- when it was hit
	at: number, -- when it arrives
}

export type State = {
	seed: number,
	first: number,
	target: number,
	score: { number },
	phase: "serve" | "rally" | "point" | "done",
	since: number, -- when this phase began
	server: number,
	n: number, -- counts every ball hit, so a late message cannot swing at another
	rally: number, -- hits in this rally
	ball: Ball?,
}

local Rules = {
	HIT = 0.2, -- how far from the arrival a swing may be
	PERFECT = 0.07,
	REACH = 0.18, -- how far from the ball the middle of the bat may be
	EARLY = 0.45, -- a tap sooner than this before the ball is not a swing
	LATE = 0.8, -- the most a swing's message may be behind and still count
	AHEAD = 0.15, -- and ahead: clocks are not quite alike
	SERVE_WAIT = 4, -- then it is served for them
	PAUSE = 1.6, -- after a point
	FLIGHT = 1.4, -- the first return; each after it a little quicker
	FASTEST = 0.85,
	CONFIG = { choices = { 5, 7, 11 }, usual = 7 } :: Rounds.Config,
}

-- Where a ball goes when hit: `offset` is the ball's x minus the bat's.
function Rules.aim(offset: number): number
	return 0.5 + math.clamp(offset / Rules.REACH, -1, 1) * 0.38
end

function Rules.flight(rally: number, perfect: boolean): number
	return math.max(Rules.FASTEST, Rules.FLIGHT - rally * 0.045) - (if perfect then 0.08 else 0)
end

function Rules.new(seed: number, first: number, options: Types.Options?): State
	return {
		seed = seed,
		first = first,
		target = Rounds.count(Rules.CONFIG, options),
		score = { 0, 0 },
		phase = "serve",
		since = 0,
		server = first,
		n = 1,
		rally = 0,
		ball = nil,
	}
end

function Rules.turn(_state: State): number
	return 0
end

local function serve(state: State, x: number, now: number): Types.Event
	local server = state.server
	local to = 3 - server
	local spot = Rules.aim(x - 0.5)
	-- a served ball is a little slower than a return
	state.ball = { to = to, from = x, x = spot, start = now, at = now + Rules.FLIGHT + 0.15 }
	state.phase, state.since = "rally", now
	state.n += 1
	state.rally = 0
	return { kind = "serve", seat = server }
end

local function point(state: State, winner: number, now: number): Types.Event
	state.score[winner] += 1
	state.ball = nil
	state.phase, state.since = "point", now
	if state.score[winner] >= state.target then
		state.phase = "done"
	end
	return { kind = "point", seat = winner }
end

function Rules.validate(state: State, seat: number, action: unknown, now: number): boolean
	if (seat ~= 1 and seat ~= 2) or type(action) ~= "table" then
		return false
	end
	local a = action :: any
	if a.n ~= state.n or not Check.number(a.x, 0, 1) then
		return false
	end
	if state.phase == "serve" then
		return seat == state.server
	end
	local ball = state.ball
	if state.phase ~= "rally" or not ball or ball.to ~= seat then
		return false
	end
	if not Check.number(a.at, 0, 1e6) then
		return false
	end
	return a.at >= now - Rules.LATE
		and a.at <= now + Rules.AHEAD
		and a.at >= ball.at - Rules.EARLY
		and a.at <= ball.at + Rules.EARLY
end

-- One swing at each ball: too far off in time or place and the point is gone.
function Rules.apply(state: State, seat: number, action: any, now: number): { Types.Event }
	if state.phase == "serve" then
		return { serve(state, action.x, now) }
	end
	local ball = state.ball :: Ball
	local off = math.abs(action.at - ball.at)
	if off > Rules.HIT or math.abs(ball.x - action.x) > Rules.REACH then
		return { point(state, 3 - seat, now) }
	end
	local perfect = off <= Rules.PERFECT
	state.rally += 1
	state.n += 1
	state.ball = {
		to = 3 - seat,
		from = ball.x,
		x = Rules.aim(ball.x - action.x),
		start = now,
		at = now + Rules.flight(state.rally, perfect),
	}
	return { { kind = "hit", seat = seat, perfect = perfect } }
end

function Rules.tick(state: State, now: number): { Types.Event }
	local ball = state.ball
	if state.phase == "rally" and ball then
		if now > ball.at + Rules.HIT + Rules.LATE then
			return { point(state, 3 - ball.to, now) }
		end
	elseif state.phase == "point" then
		if now >= state.since + Rules.PAUSE then
			-- two serves each, in turn
			local played = state.score[1] + state.score[2]
			state.server = if (played // 2) % 2 == 0 then state.first else 3 - state.first
			state.phase, state.since = "serve", now
			return { { kind = "ready" } }
		end
	elseif state.phase == "serve" then
		if now >= state.since + Rules.SERVE_WAIT then
			local rng = Rng.new(state.seed + state.n)
			return { serve(state, rng:range(0.35, 0.65), now) }
		end
	end
	return {}
end

function Rules.result(state: State): Types.Result?
	if state.phase ~= "done" then
		return nil
	end
	local a, b = state.score[1], state.score[2]
	return { winner = if a > b then 1 else 2, reason = "points", score = { a, b } }
end

function Rules.view(state: State, _seat: number): any
	return {
		target = state.target,
		score = table.clone(state.score),
		phase = state.phase,
		since = state.since,
		server = state.server,
		n = state.n,
		rally = state.rally,
		ball = if state.ball then table.clone(state.ball) else nil,
	}
end

return Rules
