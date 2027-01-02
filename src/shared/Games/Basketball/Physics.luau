--!strict
-- How a judged throw looks: the arc to the hoop, what it does off the rim, the
-- board and through the net, and the bounces on the floor. Rules.judge alone
-- decides whether it scores; this only draws that out, so every screen sees the
-- same flight from the same numbers. Court units: 100 across, 130 down.
local Rules = require("./Rules")

local Physics = {}

Physics.BALL_X, Physics.BALL_Y, Physics.BALL = 50, 112, 15
Physics.ACROSS = 40 -- from the middle to aim 1
Physics.RIM_WIDE = 20 -- the rim of the nearest hoop
Physics.FLIGHT = 0.72 -- seconds to the hoop

export type Leg = {
	seconds: number,
	x: number,
	y: number,
	size: number,
	hop: number, -- how high it arcs above the straight line
	fall: boolean, -- speeding up, as something dropped does
	behind: boolean, -- inside the net, behind the front of the rim
	hit: string?, -- what is met at the end: "rim", "board", "net" or "floor"
}
export type Path = {
	legs: { Leg },
	how: string,
	made: boolean,
	time: number,
	hx: number,
	hy: number,
	s: number,
}

-- Where a hoop is drawn: its rim's middle and how big (farther is higher and smaller).
function Physics.hoop(hoop: Rules.Hoop): (number, number, number)
	return Physics.BALL_X + hoop.x * Physics.ACROSS, 52 - 18 * hoop.far, 1 - 0.3 * hoop.far
end

-- The floor under something `depth` of the way to the hoop (0 to 1).
function Physics.floor(depth: number): number
	return 124 - 32 * depth
end

function Physics.path(hoop: Rules.Hoop, aim: number, power: number): Path
	local how, across, deep = Rules.judge(hoop, aim, power)
	local made = Rules.scores(how)
	local hx, hy, s = Physics.hoop(hoop)
	local rim = Physics.RIM_WIDE * s / 2
	local size = 8.6 * s
	local ground = Physics.floor(1) - size / 2
	local legs: { Leg } = {}
	local function leg(seconds: number, x: number, y: number, extra: { [string]: any }?)
		local out: any =
			{ seconds = seconds, x = x, y = y, size = size, hop = 0, fall = false, behind = false }
		for key, value in extra or {} do
			out[key] = value
		end
		table.insert(legs, out)
	end
	local way = if across < 0 then -1 else 1
	local flight = Physics.FLIGHT
	local arc = { hop = 34 }
	-- down through the net from just above the middle of the rim
	local function through()
		leg(0.16, hx, hy + 12 * s, { behind = true, hit = "net" })
		leg(0.3, hx + way, ground, { fall = true, hit = "floor" })
		leg(0.32, hx + way * 3, ground + 3, { hop = 11, hit = "floor" })
	end
	-- loose: falls to the floor and bounces, `near` growing as it comes back
	local function loose(x: number, y: number, near: number)
		local big = size + (Physics.BALL - size) * near
		local low = Physics.floor(1 - near) - big / 2
		leg(0.4, x, low, { size = big, fall = true, hit = "floor" })
		leg(0.32, x + way * 7, low + 3 * near, { size = big, hop = 12, hit = "floor" })
	end

	if how == "swish" then
		leg(flight, hx + across * rim * 0.3, hy - size * 0.3, arc)
		through()
	elseif how == "in" then
		-- off the inside of the rim, up and round, and in
		leg(flight, hx + way * rim * 0.75, hy - size * 0.45, { hop = 34, hit = "rim" })
		leg(0.2, hx - way * rim * 0.45, hy - size * 0.45, { hop = 6, hit = "rim" })
		leg(0.14, hx, hy - size * 0.2, { hop = 2.5 })
		through()
	elseif how == "board" then
		leg(flight, hx + across * rim * 0.4, hy - 9 * s, { hop = 30, hit = "board" })
		leg(0.22, hx, hy - size * 0.3, { hop = 2 })
		through()
	elseif how == "rim" then
		local edge = hx + math.clamp(across, -1, 1) * rim
		leg(flight, edge, hy + (if deep < 0 then 1.2 else -1.2) * s - size * 0.35, { hop = 34, hit = "rim" })
		local out = edge + way * 8
		leg(0.28, out, hy - 2, { hop = 12 })
		loose(out + way * 4, hy, if deep < 0 then 0.35 else 0.1)
	elseif how == "long" then
		-- hard off the glass, or over it, and back toward the thrower
		local y = hy - math.min(8 + deep * 2.5, 30) * s
		local x = hx + across * rim * 0.3
		local board = math.abs(x - hx) < 16 * s and y > hy - 23 * s
		leg(flight, x, y, { hop = 30, hit = if board then "board" else nil })
		if board then
			leg(0.25, x + way * 6, hy + 6, { hop = 6 })
			loose(x + way * 9, hy, 0.55)
		else
			loose(x + way * 6, y, 0)
		end
	elseif how == "short" then
		local x = hx + across * rim * 0.62
		local y = math.min(hy - 1 - deep * 5, hy + 24)
		leg(flight, x, y, { hop = 30 })
		loose(x, y, 0.35)
	else
		local x = math.clamp(hx + across * rim * 0.62, 6, 94)
		leg(flight, x, hy - 2, arc)
		loose(math.clamp(x + way * 5, 6, 94), hy, 0.1)
	end

	local time = 0
	for _, l in legs do
		time += l.seconds
	end
	return { legs = legs, how = how, made = made, time = time, hx = hx, hy = hy, s = s }
end

-- The ball `t` seconds after it left the hand: middle, width, whether it is
-- behind the rim, and which leg it is on.
function Physics.at(path: Path, t: number): (number, number, number, boolean, number)
	local x, y, size = Physics.BALL_X, Physics.BALL_Y, Physics.BALL
	for i, l in path.legs do
		if t <= l.seconds or i == #path.legs then
			local u = math.clamp(t / l.seconds, 0, 1)
			local down = if l.fall then u * u else u
			return x + (l.x - x) * u,
				y + (l.y - y) * down - l.hop * 4 * u * (1 - u),
				size + (l.size - size) * u,
				l.behind or (i > 1 and path.legs[i - 1].behind and l.fall),
				i
		end
		t -= l.seconds
		x, y, size = l.x, l.y, l.size
	end
	return x, y, size, false, #path.legs
end

return Physics
