--!strict
-- The holes, on a portrait course 100 wide and 140 tall, y downwards (tee at the
-- bottom). Everything is an axis-aligned rectangle, a circle or half a square.
-- `cuts` are taken out of the course, which gives it its stepped outline, and
-- `blocks` stand on the fairway; `walls` is both, which is what the ball hits.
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
	blocks: { Rect },
	cuts: { Rect },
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

local function hole(
	name: string,
	tier: number,
	par: number,
	tee: { number },
	cup: { number },
	parts: { [string]: any }
): Hole
	local walls = {}
	for _, list in { parts.cuts or {}, parts.walls or {} } do
		table.move(list, 1, #list, #walls + 1, walls)
	end
	return {
		name = name,
		tier = tier,
		par = par,
		tee = { x = tee[1], y = tee[2] },
		cup = { x = cup[1], y = cup[2] },
		walls = walls,
		blocks = parts.walls or {},
		cuts = parts.cuts or {},
		tris = parts.tris or {},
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
	hole("The Gate", 1, 2, { 36, 120 }, { 62, 24 }, {
		cuts = { rect(76, 96, 24, 44), rect(0, 0, 26, 40) },
		tris = { tri(26, 0, 14, 1) },
		walls = { rect(0, 68, 34, 6), rect(66, 68, 34, 6) },
	}),
	hole("Pebble", 1, 2, { 50, 121 }, { 50, 24 }, {
		cuts = { rect(0, 96, 24, 44), rect(76, 96, 24, 44) },
		tris = { tri(0, 0, 18, 1), tri(82, 0, 18, 2) },
		bumpers = { { x = 50, y = 72, r = 9 } },
	}),
	hole("Beach", 1, 2, { 50, 120 }, { 50, 24 }, {
		cuts = { rect(0, 112, 20, 28), rect(80, 112, 20, 28) },
		tris = { tri(0, 0, 20, 1), tri(80, 0, 20, 2) },
		walls = { rect(0, 58, 16, 30), rect(84, 58, 16, 30) },
		sand = { rect(30, 60, 40, 24) },
	}),
	hole("Camber", 1, 2, { 38, 120 }, { 56, 24 }, {
		cuts = { rect(0, 0, 22, 36), rect(78, 104, 22, 36) },
		slopes = { { x = 0, y = 50, w = 100, h = 44, dx = 1, dy = 0 } },
	}),
	hole("Posts", 1, 2, { 50, 120 }, { 50, 22 }, {
		cuts = { rect(0, 98, 22, 42), rect(78, 98, 22, 42) },
		bumpers = { { x = 30, y = 58, r = 6 }, { x = 70, y = 58, r = 6 } },
		sand = { rect(8, 8, 24, 26), rect(68, 8, 24, 26) },
	}),
	hole("Dogleg", 2, 3, { 24, 120 }, { 24, 24 }, {
		cuts = { rect(70, 96, 30, 44) },
		walls = { rect(0, 66, 64, 8) },
		sand = { rect(74, 8, 26, 22) },
	}),
	hole("Pond", 2, 3, { 50, 120 }, { 50, 24 }, {
		cuts = { rect(0, 0, 22, 34), rect(78, 0, 22, 34), rect(0, 112, 20, 28), rect(80, 112, 20, 28) },
		water = { rect(22, 56, 56, 28) },
	}),
	hole("Pinball", 2, 3, { 50, 122 }, { 50, 18 }, {
		tris = { tri(0, 0, 18, 1), tri(82, 0, 18, 2), tri(82, 122, 18, 3), tri(0, 122, 18, 4) },
		bumpers = {
			{ x = 27, y = 66, r = 8 },
			{ x = 73, y = 66, r = 8 },
			{ x = 50, y = 88, r = 8 },
			{ x = 50, y = 42, r = 8 },
		},
	}),
	hole("Switchback", 2, 3, { 20, 122 }, { 80, 18 }, {
		cuts = { rect(0, 0, 30, 22), rect(70, 108, 30, 32) },
		walls = { rect(0, 88, 62, 6), rect(38, 46, 62, 6) },
	}),
	hole("The Fork", 2, 3, { 50, 122 }, { 50, 20 }, {
		cuts = { rect(0, 112, 22, 28), rect(78, 112, 22, 28) },
		tris = { tri(0, 0, 20, 1), tri(80, 0, 20, 2) },
		walls = { rect(45, 42, 10, 56) },
		water = { rect(0, 58, 14, 26) },
		sand = { rect(76, 58, 24, 26) },
	}),
	hole("Creek", 2, 3, { 22, 120 }, { 22, 24 }, {
		cuts = { rect(64, 108, 36, 32), rect(58, 0, 42, 14) },
		water = { rect(0, 62, 60, 14) },
		sand = { rect(72, 34, 28, 16) },
	}),
	hole("Zigzag", 3, 4, { 16, 124 }, { 16, 18 }, {
		tris = { tri(88, 0, 12, 2), tri(88, 128, 12, 3) },
		walls = { rect(0, 101, 68, 5), rect(32, 70, 68, 5), rect(0, 39, 68, 5) },
	}),
	hole("Moat", 3, 3, { 30, 122 }, { 48, 25 }, {
		cuts = { rect(76, 104, 24, 36) },
		tris = { tri(82, 0, 18, 2) },
		water = { rect(22, 10, 9, 34), rect(22, 44, 46, 9) },
		walls = { rect(68, 30, 5, 32) },
	}),
	hole("Shutter", 3, 3, { 30, 122 }, { 66, 22 }, {
		cuts = { rect(0, 0, 22, 30), rect(0, 112, 16, 28), rect(84, 112, 16, 28) },
		tris = { tri(82, 0, 18, 2) },
		walls = { rect(0, 66, 14, 6), rect(86, 66, 14, 6) },
		mover = { x = 18, y = 66, w = 32, h = 6, dx = 32, dy = 0, period = 2.8 },
		bumpers = { { x = 50, y = 42, r = 6 } },
	}),
	hole("Uphill", 3, 3, { 50, 122 }, { 50, 20 }, {
		cuts = { rect(0, 100, 26, 40), rect(74, 100, 26, 40) },
		slopes = { { x = 0, y = 48, w = 100, h = 40, dx = 0, dy = 1 } },
		walls = { rect(34, 56, 32, 6) },
		water = { rect(0, 8, 24, 24), rect(76, 8, 24, 24) },
	}),
	hole("Keep", 3, 3, { 50, 122 }, { 46, 26 }, {
		cuts = { rect(0, 108, 24, 32), rect(76, 108, 24, 32) },
		tris = { tri(82, 0, 18, 2) },
		walls = { rect(24, 46, 48, 5), rect(24, 10, 5, 36) },
		bumpers = { { x = 84, y = 50, r = 6 } },
		sand = { rect(36, 0, 28, 12) },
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
		copy.blocks, copy.cuts, copy.tris = flipRects(base.blocks), flipRects(base.cuts), flipTris(base.tris)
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
