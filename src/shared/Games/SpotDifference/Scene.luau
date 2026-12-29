--!strict
-- Makes a pair of pictures from a seed: things on a grid, and in a few cells
-- something that is plainly not the same. Never colour alone: something is gone,
-- is another thing, is a different size, has lost a part or faces the other way.
local Rng = require("../../Rng")

export type Thing = {
	cell: number, -- 1..COLS*ROWS, left to right then down
	dx: number, -- off the middle of its cell, in picture units
	dy: number,
	kind: string,
	colour: number,
	small: boolean,
	flip: boolean,
	bare: boolean, -- without its extra part
}
export type Pair = { a: { Thing }, b: { Thing }, answers: { number }, how: { string } }

local Scene = {
	W = 100,
	H = 60,
	COLS = 5,
	ROWS = 3,
	DIFFERENCES = 5,
	SMALL = 0.6,
	COLOURS = 6,
}

Scene.KINDS = {
	"house",
	"tree",
	"sun",
	"cloud",
	"flower",
	"balloon",
	"fish",
	"boat",
	"car",
	"star",
	"mushroom",
	"apple",
	"kite",
	"ball",
	"cup",
	"flag",
	"gift",
	"rocket",
	"lolly",
	"umbrella",
}
-- Things that look clearly different the other way round.
Scene.FLIPS = { fish = true, boat = true, car = true, cup = true, flag = true }
-- Things with a part big enough to be missed.
Scene.PARTS = {
	house = true, -- chimney
	tree = true, -- fruit
	flower = true, -- leaf
	fish = true, -- tail
	boat = true, -- sail
	car = true, -- cab
	mushroom = true, -- spots
	apple = true, -- stalk and leaf
	kite = true, -- tail
	cup = true, -- handle
	gift = true, -- bow
	rocket = true, -- fins
	umbrella = true, -- handle
	balloon = true, -- string
}

-- Round things that could be taken for one another when swapped.
Scene.ROUND = { sun = true, ball = true, apple = true, balloon = true, lolly = true, flower = true }

local function copy(thing: Thing): Thing
	return table.clone(thing)
end

-- Ways this thing can be made different.
local function ways(thing: Thing): { string }
	local out = { "gone", "other", "size" }
	if Scene.FLIPS[thing.kind] then
		table.insert(out, "flip")
	end
	if Scene.PARTS[thing.kind] then
		table.insert(out, "part")
		table.insert(out, "part")
	end
	return out
end

function Scene.make(seed: number): Pair
	local rng = Rng.new(seed)
	local cells = {}
	for i = 1, Scene.COLS * Scene.ROWS do
		cells[i] = i
	end
	rng:shuffle(cells)
	local count = rng:int(11, 13)
	local a: { Thing } = {}
	for i = 1, count do
		table.insert(a, {
			cell = cells[i],
			dx = rng:int(-2, 2),
			dy = rng:int(-2, 2),
			kind = Scene.KINDS[rng:int(1, #Scene.KINDS)],
			colour = rng:int(1, Scene.COLOURS),
			small = rng:float() < 0.2,
			flip = rng:float() < 0.5,
			bare = false,
		})
	end
	local b: { Thing } = {}
	for i, thing in a do
		b[i] = copy(thing)
	end
	local answers, how = {}, {}
	for i = 1, Scene.DIFFERENCES do
		local thing = a[i]
		local options = ways(thing)
		local way = options[rng:int(1, #options)]
		-- which picture gets the change
		local side = if rng:float() < 0.5 then a else b
		local changed = side[i]
		-- a lost part or a turn is only plain to see on a big one
		if way == "part" or way == "flip" then
			a[i].small, b[i].small = false, false
		end
		if way == "other" then
			local kind = changed.kind
			while kind == changed.kind or (Scene.ROUND[kind] and Scene.ROUND[changed.kind]) do
				kind = Scene.KINDS[rng:int(1, #Scene.KINDS)]
			end
			changed.kind = kind
		elseif way == "size" then
			changed.small = not changed.small
		elseif way == "flip" then
			changed.flip = not changed.flip
		elseif way == "part" then
			changed.bare = true
		else
			changed.colour = 0 -- marked, and taken out below
		end
		table.insert(answers, thing.cell)
		table.insert(how, way)
	end
	local function tidy(list: { Thing }): { Thing }
		local out = {}
		for _, thing in list do
			if thing.colour ~= 0 then
				table.insert(out, thing)
			end
		end
		table.sort(out, function(x: Thing, y: Thing)
			return x.cell < y.cell
		end)
		return out
	end
	return { a = tidy(a), b = tidy(b), answers = answers, how = how }
end

-- The cell under a point of a picture.
function Scene.cell(x: number, y: number): number
	local col = math.clamp(x // (Scene.W / Scene.COLS), 0, Scene.COLS - 1)
	local row = math.clamp(y // (Scene.H / Scene.ROWS), 0, Scene.ROWS - 1)
	return row * Scene.COLS + col + 1
end

function Scene.middle(cell: number): (number, number)
	local col, row = (cell - 1) % Scene.COLS, (cell - 1) // Scene.COLS
	return (col + 0.5) * Scene.W / Scene.COLS, (row + 0.5) * Scene.H / Scene.ROWS
end

return Scene
