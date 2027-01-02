--!strict
-- The holes, on a portrait course 100 wide and 140 tall, y downwards (tee at the
-- bottom). Everything is an axis-aligned rectangle, a circle or half a square.
-- A course is its `floor` (rectangles that overlap into one shape) with some of
-- its outer corners cut off (`corners`). `blocks` and `wedges` stand free on it.
-- What the ball hits, `walls` and `tris`, is worked out from those.
local Rng = require("../../Rng")

export type Rect = { x: number, y: number, w: number, h: number }
-- Half a square, cut corner to corner. `corner` is where its right angle is:
-- 1 top left, 2 top right, 3 bottom right, 4 bottom left.
export type Tri = { x: number, y: number, s: number, corner: number }
export type Circle = { x: number, y: number, r: number }
export type Point = { x: number, y: number }
-- dx, dy: unit direction of the push
export type Slope = { x: number, y: number, w: number, h: number, dx: number, dy: number }
-- Slides to (x + dx, y + dy) and back once every `period` seconds of a stroke.
export type Mover = { x: number, y: number, w: number, h: number, dx: number, dy: number, period: number }
export type Hole = {
	name: string,
	tier: number, -- 1 easy, 2 medium, 3 tricky
	par: number,
	tee: Point,
	cup: Point,
	walls: { Rect },
	floor: { Rect },
	corners: { Tri },
	blocks: { Rect },
	wedges: { Tri },
	tris: { Tri },
	bumpers: { Circle },
	sand: { Rect },
	water: { Rect },
	slopes: { Slope },
	mover: Mover?,
}
export type Pick = { id: number, mirror: boolean }

local Holes = { W = 100, H = 140, CUP = 4 }

local function rect(x: number, y: number, w: number, h: number): Rect
	return { x = x, y = y, w = w, h = h }
end

-- Everything outside the floor, as rectangles: cut the plane along every edge of
-- the floor, keep the pieces no floor covers, and join neighbours in a row.
local function outside(floor: { Rect }): { Rect }
	local xs, ys = { -8, Holes.W + 8 }, { -8, Holes.H + 8 }
	for _, r in floor do
		table.insert(xs, r.x)
		table.insert(xs, r.x + r.w)
		table.insert(ys, r.y)
		table.insert(ys, r.y + r.h)
	end
	table.sort(xs)
	table.sort(ys)
	local out: { Rect } = {}
	local open: { [string]: Rect } = {} -- runs that the next row may lengthen
	for j = 1, #ys - 1 do
		local y0, y1 = ys[j], ys[j + 1]
		if y1 == y0 then
			continue
		end
		local next: { [string]: Rect } = {}
		local from: number? = nil
		for i = 1, #xs do
			local solid = false
			if i < #xs then
				local x, y = (xs[i] + xs[i + 1]) / 2, (y0 + y1) / 2
				solid = true
				for _, r in floor do
					if x > r.x and x < r.x + r.w and y > r.y and y < r.y + r.h then
						solid = false
						break
					end
				end
			end
			if solid then
				from = from or xs[i]
			elseif from then
				local key = from .. ":" .. xs[i]
				local run = open[key]
				if run then
					run.h += y1 - y0
				else
					run = rect(from, y0, xs[i] - from, y1 - y0)
					table.insert(out, run)
				end
				next[key] = run
				from = nil
			end
		end
		open = next
	end
	return out
end

local function hole(
	name: string,
	tier: number,
	par: number,
	tee: { number },
	cup: { number },
	parts: { [string]: any }
): Hole
	local floor: { Rect } = parts.floor
	local walls = outside(floor)
	local blocks: { Rect } = parts.blocks or {}
	table.move(blocks, 1, #blocks, #walls + 1, walls)
	local corners: { Tri } = parts.corners or {}
	local wedges: { Tri } = parts.wedges or {}
	local tris = table.clone(corners)
	table.move(wedges, 1, #wedges, #tris + 1, tris)
	return {
		name = name,
		tier = tier,
		par = par,
		tee = { x = tee[1], y = tee[2] },
		cup = { x = cup[1], y = cup[2] },
		floor = floor,
		corners = corners,
		blocks = blocks,
		wedges = wedges,
		walls = walls,
		tris = tris,
		bumpers = parts.bumpers or {},
		sand = parts.sand or {},
		water = parts.water or {},
		slopes = parts.slopes or {},
		mover = parts.mover,
	}
end

local function tri(x: number, y: number, s: number, corner: number): Tri
	return { x = x, y = y, s = s, corner = corner }
end

local list: { Hole } = {
	hole("The Gate", 1, 2, { 58, 122 }, { 22, 28 }, {
		floor = { rect(4, 6, 78, 58), rect(40, 50, 34, 86) },
		corners = { tri(4, 6, 16, 1) },
		blocks = { rect(56, 32, 9, 9) },
	}),
	hole("Pebble", 1, 2, { 24, 122 }, { 78, 30 }, {
		floor = { rect(6, 8, 36, 128), rect(30, 8, 64, 48) },
		corners = { tri(6, 8, 22, 1), tri(82, 8, 12, 2) },
		wedges = { tri(50, 40, 11, 4) },
	}),
	hole("Beach", 1, 2, { 80, 121 }, { 24, 28 }, {
		floor = { rect(32, 92, 64, 44), rect(40, 40, 32, 62), rect(6, 8, 66, 42) },
		corners = { tri(6, 8, 16, 1), tri(82, 122, 14, 3) },
		sand = { rect(44, 58, 16, 20) },
	}),
	hole("Camber", 1, 2, { 42, 122 }, { 74, 26 }, {
		floor = { rect(22, 46, 44, 90), rect(36, 6, 60, 52) },
		corners = { tri(78, 6, 18, 2), tri(22, 122, 14, 4) },
		slopes = { { x = 22, y = 64, w = 44, h = 28, dx = 1, dy = 0 } },
	}),
	hole("Posts", 1, 2, { 48, 122 }, { 80, 32 }, {
		floor = { rect(34, 48, 32, 88), rect(4, 14, 92, 46) },
		corners = { tri(4, 14, 16, 1), tri(80, 14, 16, 2) },
		bumpers = { { x = 30, y = 36, r = 6 }, { x = 60, y = 34, r = 5 } },
	}),
	hole("Dogleg", 2, 3, { 22, 122 }, { 76, 22 }, {
		floor = { rect(6, 52, 32, 84), rect(6, 52, 88, 34), rect(62, 6, 32, 62) },
		corners = { tri(6, 52, 20, 1), tri(74, 66, 20, 3) },
		blocks = { rect(44, 58, 10, 10) },
	}),
	hole("Pond", 2, 3, { 72, 122 }, { 20, 30 }, {
		floor = { rect(52, 40, 40, 96), rect(6, 8, 86, 46) },
		corners = { tri(72, 8, 20, 2), tri(52, 122, 14, 4) },
		water = { rect(36, 8, 14, 26) },
	}),
	hole("Pinball", 2, 3, { 46, 124 }, { 72, 18 }, {
		floor = { rect(10, 30, 80, 80), rect(30, 100, 32, 36), rect(60, 6, 30, 32) },
		corners = { tri(10, 30, 18, 1), tri(10, 96, 14, 4), tri(76, 96, 14, 3) },
		bumpers = { { x = 34, y = 56, r = 7 }, { x = 62, y = 70, r = 7 }, { x = 38, y = 86, r = 6 } },
	}),
	hole("Switchback", 2, 3, { 20, 121 }, { 32, 20 }, {
		floor = { rect(6, 104, 74, 32), rect(50, 44, 30, 72), rect(16, 40, 64, 30), rect(16, 6, 32, 46) },
		corners = { tri(58, 114, 22, 3), tri(58, 40, 22, 2), tri(16, 6, 12, 1) },
	}),
	hole("The Fork", 2, 3, { 52, 122 }, { 20, 22 }, {
		floor = { rect(36, 100, 32, 36), rect(6, 40, 88, 68), rect(6, 6, 32, 44) },
		corners = { tri(74, 40, 20, 2), tri(6, 88, 20, 4), tri(74, 88, 20, 3) },
		blocks = { rect(44, 56, 12, 34), rect(24, 60, 11, 11) },
		sand = { rect(64, 72, 18, 18) },
	}),
	hole("Creek", 2, 3, { 78, 122 }, { 24, 22 }, {
		floor = { rect(8, 6, 34, 100), rect(8, 94, 86, 42) },
		corners = { tri(8, 6, 16, 1), tri(8, 116, 20, 4), tri(78, 94, 16, 2) },
		wedges = { tri(48, 94, 12, 1) },
		water = { rect(8, 48, 17, 14) },
	}),
	hole("Zigzag", 3, 4, { 18, 120 }, { 80, 22 }, {
		floor = {
			rect(6, 104, 72, 32),
			rect(46, 66, 32, 44),
			rect(20, 62, 58, 30),
			rect(20, 30, 30, 38),
			rect(20, 6, 74, 32),
		},
		corners = {
			tri(60, 118, 18, 3),
			tri(60, 62, 18, 2),
			tri(20, 74, 18, 4),
			tri(20, 6, 18, 1),
			tri(82, 26, 12, 3),
		},
	}),
	hole("Moat", 3, 3, { 44, 122 }, { 70, 32 }, {
		floor = { rect(8, 10, 86, 82), rect(30, 84, 30, 52) },
		corners = { tri(8, 10, 20, 1), tri(8, 78, 14, 4), tri(78, 10, 16, 2) },
		wedges = { tri(22, 38, 12, 3) },
		water = { rect(47, 16, 9, 38), rect(47, 54, 29, 9) },
	}),
	hole("Shutter", 3, 3, { 50, 122 }, { 22, 22 }, {
		floor = { rect(32, 42, 36, 94), rect(8, 6, 74, 44) },
		corners = { tri(8, 6, 16, 1), tri(68, 6, 14, 2), tri(72, 40, 10, 3) },
		bumpers = { { x = 50, y = 30, r = 5 } },
		mover = { x = 32, y = 84, w = 17, h = 6, dx = 19, dy = 0, period = 2.8 },
	}),
	hole("Uphill", 3, 3, { 46, 122 }, { 16, 18 }, {
		floor = { rect(30, 30, 34, 106), rect(6, 6, 58, 32), rect(56, 58, 38, 32) },
		corners = { tri(46, 6, 18, 2), tri(6, 6, 12, 1), tri(78, 58, 16, 2) },
		blocks = { rect(40, 44, 14, 8), rect(14, 28, 14, 7) },
		slopes = { { x = 30, y = 58, w = 34, h = 30, dx = 0, dy = 1 } },
	}),
	hole("Keep", 3, 3, { 76, 122 }, { 32, 30 }, {
		floor = { rect(6, 8, 88, 88), rect(60, 88, 34, 48) },
		corners = { tri(74, 8, 20, 2), tri(6, 76, 20, 4), tri(6, 8, 12, 1) },
		blocks = { rect(18, 46, 40, 6), rect(52, 20, 6, 30) },
		bumpers = { { x = 80, y = 54, r = 6 } },
	}),
}
Holes.list = list

local function flipRects<T>(rects: { T }): { T }
	local out = {}
	for i, r in rects :: { any } do
		local copy = table.clone(r)
		copy.x = Holes.W - r.x - r.w
		if copy.dx then
			copy.dx = -copy.dx
		end
		out[i] = copy
	end
	return out :: any
end

local function flipTris(tris: { Tri }): { Tri }
	local other = { 2, 1, 4, 3 }
	local out = {}
	for i, t in tris do
		out[i] = tri(Holes.W - t.x - t.s, t.y, t.s, other[t.corner])
	end
	return out
end

local function flip(p: any): any
	local copy = table.clone(p)
	copy.x = Holes.W - p.x
	return copy
end

local mirrored: { Hole } = {}

-- The hole as it is played: perhaps mirrored left to right.
function Holes.get(id: number, mirror: boolean): Hole
	local base = list[id]
	if not mirror then
		return base
	end
	local made = mirrored[id]
	if not made then
		local copy = table.clone(base)
		copy.tee, copy.cup = flip(base.tee), flip(base.cup)
		copy.walls, copy.sand, copy.water = flipRects(base.walls), flipRects(base.sand), flipRects(base.water)
		copy.slopes = flipRects(base.slopes)
		copy.floor, copy.blocks = flipRects(base.floor), flipRects(base.blocks)
		copy.corners, copy.wedges, copy.tris =
			flipTris(base.corners), flipTris(base.wedges), flipTris(base.tris)
		local bumpers = {}
		for i, bumper in base.bumpers do
			bumpers[i] = flip(bumper)
		end
		copy.bumpers = bumpers
		if base.mover then
			copy.mover = flipRects({ base.mover })[1]
		end
		made = copy
		mirrored[id] = made
	end
	return made
end

-- A third each of easy, medium and tricky, in that order, never the same hole
-- twice. All from the seed.
function Holes.course(seed: number, count: number?): { Pick }
	local rng = Rng.new(seed)
	-- the first numbers of nearby seeds are alike
	for _ = 1, 8 do
		rng:float()
	end
	local course: { Pick } = {}
	for tier = 1, 3 do
		local ids: { number } = {}
		for id, h in list do
			if h.tier == tier then
				table.insert(ids, id)
			end
		end
		for _ = 1, (count or 3) // 3 do
			local id = table.remove(ids, rng:int(1, #ids)) :: number
			table.insert(course, { id = id, mirror = rng:chance(0.5) })
		end
	end
	return course
end

return Holes
