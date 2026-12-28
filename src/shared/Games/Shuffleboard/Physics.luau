--!strict
-- A square board centred on (0, 0), seat 1 throwing from the y > 0 side. Only
-- + - * / and sqrt with a fixed step, so the server and every device reach exactly
-- the same resting pucks from the same throw.
export type Puck = { x: number, y: number, seat: number }
export type Body = { x: number, y: number, vx: number, vy: number, seat: number, on: boolean }
export type Sim = { bodies: { Body }, time: number, done: boolean, clicks: number }

local Physics = {}

local HALF, MIDDLE, INNER = 50, 35, 20 -- half widths of the three squares
local RADIUS = 4.4
local LINE = 60 -- a throw starts this far from the middle
local NEAR, FAR = 5, 150 -- how far a throw slides, softest to hardest
local FRICTION = 60
local BOUNCE = 0.9
local STEP = 1 / 120
local MAX_TIME = 6

Physics.HALF, Physics.MIDDLE, Physics.INNER = HALF, MIDDLE, INNER
Physics.RADIUS, Physics.LINE, Physics.STEP = RADIUS, LINE, STEP
Physics.NEAR, Physics.FAR = NEAR, FAR
Physics.REACH = HALF - RADIUS -- how far along the line a throw may start

function Physics.unit(x: number, y: number): (number, number)
	local length = math.sqrt(x * x + y * y)
	if length == 0 then
		return 0, -1
	end
	return x / length, y / length
end

-- The strength that slides `distance` with nothing in the way.
function Physics.powerFor(distance: number): number
	return math.clamp((distance - NEAR) / (FAR - NEAR), 0, 1)
end

-- Which of the six numbers a puck here scores: ring (outer, middle, inner) by
-- side (1 top or bottom, 2 left or right). nil off the board.
function Physics.zone(x: number, y: number): number?
	local ax, ay = math.abs(x), math.abs(y)
	local far = math.max(ax, ay)
	if far > HALF then
		return nil
	end
	local ring = if far <= INNER then 3 elseif far <= MIDDLE then 2 else 1
	return (ring - 1) * 2 + (if ay >= ax then 1 else 2)
end

-- The new puck is the last body.
function Physics.start(
	pucks: { Puck },
	seat: number,
	x: number,
	y: number,
	dx: number,
	dy: number,
	power: number
): Sim
	local bodies: { Body } = {}
	for i, puck in pucks do
		bodies[i] = { x = puck.x, y = puck.y, vx = 0, vy = 0, seat = puck.seat, on = true }
	end
	local ux, uy = Physics.unit(dx, dy)
	local speed = math.sqrt(2 * FRICTION * (NEAR + (FAR - NEAR) * power))
	table.insert(bodies, { x = x, y = y, vx = ux * speed, vy = uy * speed, seat = seat, on = true })
	return { bodies = bodies, time = 0, done = false, clicks = 0 }
end

local function collide(sim: Sim, a: Body, b: Body)
	local dx, dy = b.x - a.x, b.y - a.y
	local d2 = dx * dx + dy * dy
	if d2 >= 4 * RADIUS * RADIUS then
		return
	end
	local d = math.sqrt(d2)
	local nx, ny = Physics.unit(dx, dy)
	local push = (2 * RADIUS - d) / 2
	a.x, a.y = a.x - nx * push, a.y - ny * push
	b.x, b.y = b.x + nx * push, b.y + ny * push
	local closing = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny
	if closing < 0 then
		local hit = closing * (1 + BOUNCE) / 2
		a.vx, a.vy = a.vx + hit * nx, a.vy + hit * ny
		b.vx, b.vy = b.vx - hit * nx, b.vy - hit * ny
		sim.clicks += 1
	end
end

-- Advances one STEP. Returns false once everything is still.
function Physics.step(sim: Sim): boolean
	if sim.done then
		return false
	end
	local bodies = sim.bodies
	for _, b in bodies do
		if b.on then
			b.x += b.vx * STEP
			b.y += b.vy * STEP
		end
	end
	for i, a in bodies do
		if not a.on then
			continue
		end
		for j = i + 1, #bodies do
			local b = bodies[j]
			if b.on and (a.vx ~= 0 or a.vy ~= 0 or b.vx ~= 0 or b.vy ~= 0) then
				collide(sim, a, b)
			end
		end
	end
	local moving = false
	for _, b in bodies do
		if b.vx == 0 and b.vy == 0 then
			continue
		end
		-- over the edge and still going: it has fallen off
		local edge = HALF + RADIUS
		if (math.abs(b.x) > edge and b.x * b.vx > 0) or (math.abs(b.y) > edge and b.y * b.vy > 0) then
			b.on, b.vx, b.vy = false, 0, 0
			continue
		end
		local speed = math.sqrt(b.vx * b.vx + b.vy * b.vy)
		local next = speed - FRICTION * STEP
		if next <= 0 then
			b.vx, b.vy = 0, 0
		else
			b.vx, b.vy = b.vx * next / speed, b.vy * next / speed
			moving = true
		end
	end
	sim.time += STEP
	if not moving or sim.time >= MAX_TIME then
		for _, b in bodies do
			b.vx, b.vy = 0, 0
			-- at rest with its middle off the board it is out
			if not Physics.zone(b.x, b.y) then
				b.on = false
			end
		end
		sim.done = true
	end
	return not sim.done
end

function Physics.run(sim: Sim): Sim
	while Physics.step(sim) do
	end
	return sim
end

-- The pucks still on the board.
function Physics.pucks(sim: Sim): { Puck }
	local out = {}
	for _, b in sim.bodies do
		if b.on then
			table.insert(out, { x = b.x, y = b.y, seat = b.seat })
		end
	end
	return out
end

return Physics
