--!strict
-- The computer player. It picks a spot to slide to (the harder levels play their
-- ideas out on a copy of the board, counting what they knock off), then misses by
-- more or less according to level. It sees only what a player sees.
local Breathe = require("../../Breathe")
local Rng = require("../../Rng")
local Types = require("../../Types")
local Physics = require("./Physics")
local Rules = require("./Rules")

local Cpu = {}

-- Typical miss of the resting place, in board units (the board is 100 across).
local SPREAD: { [string]: number } = { easy = 13, medium = 12.5, hard = 11.5 }

type Plan = { x: number, tx: number, ty: number, extra: number }

-- The middle of each zone as the thrower sees it, with its zone number.
local SPOTS = {}
for ring, at in { 42.5, 27.5, 13 } do
	for _, spot in { { 0, -at, 1 }, { 0, at, 1 }, { -at, 0, 2 }, { at, 0, 2 } } do
		table.insert(SPOTS, { x = spot[1], y = spot[2], zone = (ring - 1) * 2 + spot[3] })
	end
end

-- A rough bell curve with a standard deviation of 1.
local function bell(rng: Rng.Rng): number
	return (rng:float() + rng:float() + rng:float() + rng:float() - 2) * 1.732
end

-- The throw that would come to rest at (tx, ty) with nothing in the way.
function Cpu.throw(x: number, tx: number, ty: number, extra: number): (number, number, number)
	local ux, uy = tx - x, math.min(ty - Physics.LINE, -1)
	local far = math.sqrt(ux * ux + uy * uy)
	local dx, dy = Physics.unit(ux, uy)
	if dy > -0.3 then
		dx, dy = Physics.unit(dx, -0.35)
	end
	return dx, dy, Physics.powerFor(far + extra)
end

local function judge(state: Rules.State, seat: number, plan: Plan): number
	local dx, dy, power = Cpu.throw(plan.x, plan.tx, plan.ty, plan.extra)
	local x, y, wx, wy = Rules.world(seat, { x = plan.x, dx = dx, dy = dy })
	local sim = Physics.run(Physics.start(state.pucks, seat, x, y, wx, wy, power))
	local points = Rules.count(Physics.pucks(sim), state.zones)
	return points[seat] - points[3 - seat]
end

local function choose(state: Rules.State, seat: number, level: string, rng: Rng.Rng): Plan
	local good = {}
	for _, spot in SPOTS do
		if state.zones[spot.zone] >= 5 then
			table.insert(good, spot)
		end
	end
	if level == "easy" then
		local spot = good[rng:int(1, #good)]
		return { x = rng:range(-10, 10), tx = spot.x, ty = spot.y, extra = 0 }
	end
	local side = if seat == 1 then 1 else -1
	local plans: { Plan } = {}
	for _, spot in SPOTS do
		table.insert(plans, { x = 0, tx = spot.x, ty = spot.y, extra = 0 })
	end
	if level == "hard" then
		for _, spot in good do
			for _, x in { -25, 25 } do
				table.insert(plans, { x = x, tx = spot.x, ty = spot.y, extra = 0 })
			end
		end
		-- knocking theirs away
		for _, puck in state.pucks do
			if puck.seat ~= seat then
				for _, extra in { 15, 35 } do
					table.insert(plans, { x = 0, tx = puck.x * side, ty = puck.y * side, extra = extra })
				end
			end
		end
	end
	local best, value = plans[1], -math.huge
	for i, plan in plans do
		-- between equals, the roomier zone
		local zone = Physics.zone(plan.tx, plan.ty)
		local score = judge(state, seat, plan)
			+ (if zone then state.zones[zone] * 0.1 else 0)
			+ rng:float() * 0.2
		if level == "medium" then
			score += rng:float() * 3
		end
		if score > value then
			best, value = plan, score
		end
		if i % 4 == 0 then
			Breathe()
		end
	end
	return best
end

function Cpu.next(
	state: Rules.State,
	seat: number,
	level: Types.Level,
	rng: any,
	_now: number
): (number, any?)
	if state.done or state.turn ~= seat then
		return 0.3, nil
	end
	local plan = choose(state, seat, level, rng)
	local spread = SPREAD[level]
	local tx, ty = plan.tx + bell(rng) * spread, plan.ty + bell(rng) * spread
	local dx, dy, power = Cpu.throw(plan.x, tx, ty, plan.extra)
	return rng:range(0.7, 1.2), { n = state.thrown, x = plan.x, dx = dx, dy = dy, power = power }
end

return Cpu
