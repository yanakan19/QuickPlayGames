--!strict
-- The things in Spot the Difference, from frames. Each is a list of parts on a
-- 100 x 100 square: { x, y, width, height, paint, round, turn, spare }.
-- x, y is the middle. `spare` parts are the ones that can go missing.
local Kit = require(script.Parent.Parent.Ui.Kit)

local SpotArt = {}

local PAINT = {
	white = Color3.fromHex("FFFFFF"),
	dark = Color3.fromHex("2A2440"),
	brown = Color3.fromHex("8A5A33"),
	green = Color3.fromHex("2F8F46"),
	gold = Color3.fromHex("FFC629"),
}
-- the colours a thing can be
SpotArt.COLOURS = {
	Color3.fromHex("E5484D"),
	Color3.fromHex("2F74E0"),
	Color3.fromHex("8E55D9"),
	Color3.fromHex("F5821F"),
	Color3.fromHex("D9368B"),
	Color3.fromHex("0E9384"),
}

type Part = { any }

local O, R, B = 0.5, 0.18, 0 -- oval, rounded, box
local M, D, W = "main", "dark", "white"

local SHAPES: { [string]: { Part } } = {
	house = {
		{ 72, 24, 14, 32, "brown", B, 0, true },
		{ 50, 42, 50, 50, M, B, 45 },
		{ 50, 68, 68, 48, "gold", B },
		{ 50, 77, 18, 30, "brown", B },
	},
	tree = {
		{ 50, 74, 16, 46, "brown", B },
		{ 50, 38, 72, 68, "green", O },
		{ 33, 38, 22, 22, M, O, 0, true },
		{ 65, 26, 22, 22, M, O, 0, true },
	},
	sun = {
		{ 50, 50, 96, 9, "gold", O },
		{ 50, 50, 9, 96, "gold", O },
		{ 50, 50, 96, 9, "gold", O, 45 },
		{ 50, 50, 96, 9, "gold", O, -45 },
		{ 50, 50, 56, 56, "gold", O },
	},
	cloud = {
		{ 30, 58, 44, 40, W, O },
		{ 70, 58, 44, 40, W, O },
		{ 50, 45, 52, 52, W, O },
		{ 50, 64, 60, 28, W, O },
	},
	flower = {
		{ 50, 74, 8, 50, "green", O },
		{ 68, 76, 34, 17, "green", O, -30, true },
		{ 50, 16, 26, 26, M, O },
		{ 50, 52, 26, 26, M, O },
		{ 32, 34, 26, 26, M, O },
		{ 68, 34, 26, 26, M, O },
		{ 50, 34, 24, 24, "gold", O },
	},
	balloon = {
		{ 50, 78, 4, 40, D, B, 0, true },
		{ 50, 38, 62, 72, M, O },
		{ 38, 26, 14, 20, W, O, 30 },
	},
	fish = {
		{ 20, 50, 34, 34, M, B, 45, true },
		{ 56, 50, 70, 50, M, O },
		{ 74, 43, 12, 12, W, O },
		{ 76, 43, 6, 6, D, O },
	},
	boat = {
		{ 46, 40, 6, 58, "brown", B },
		{ 68, 34, 38, 40, M, R, 0, true },
		{ 50, 76, 82, 24, "brown", R },
		{ 86, 66, 18, 18, "brown", O },
	},
	car = {
		{ 36, 40, 48, 32, M, R, 0, true },
		{ 34, 40, 22, 18, W, R, 0, true },
		{ 50, 62, 92, 30, M, R },
		{ 26, 78, 24, 24, D, O },
		{ 74, 78, 24, 24, D, O },
		{ 91, 58, 10, 10, "gold", O },
	},
	star = {
		{ 50, 50, 54, 54, M, B },
		{ 50, 50, 54, 54, M, B, 45 },
		{ 50, 50, 20, 20, "gold", O },
	},
	mushroom = {
		{ 50, 72, 30, 46, W, R },
		{ 50, 40, 86, 46, M, O },
		{ 34, 36, 18, 18, W, O, 0, true },
		{ 62, 30, 20, 18, W, O, 0, true },
	},
	apple = {
		{ 50, 22, 8, 28, "brown", B, 12, true },
		{ 68, 18, 30, 16, "green", O, -25, true },
		{ 37, 58, 48, 62, M, O },
		{ 63, 58, 48, 62, M, O },
	},
	kite = {
		{ 50, 70, 4, 34, D, B, 0, true },
		{ 58, 80, 20, 9, "gold", R, 20, true },
		{ 42, 93, 20, 9, "gold", R, -20, true },
		{ 50, 34, 48, 48, M, B, 45 },
		{ 50, 34, 4, 62, W, B },
		{ 50, 34, 62, 4, W, B },
	},
	ball = {
		{ 50, 56, 76, 76, M, O },
		{ 50, 56, 76, 14, W, B },
		{ 50, 56, 22, 22, D, O },
	},
	cup = {
		{ 74, 56, 34, 36, D, O, 0, true },
		{ 44, 58, 56, 58, M, R },
		{ 44, 32, 56, 10, W, O },
	},
	flag = {
		{ 22, 52, 8, 88, "brown", O },
		{ 55, 30, 58, 38, M, B },
		{ 60, 30, 14, 14, W, O },
	},
	gift = {
		{ 36, 20, 28, 20, "gold", O, 25, true },
		{ 64, 20, 28, 20, "gold", O, -25, true },
		{ 50, 62, 72, 60, M, R },
		{ 50, 38, 82, 16, M, R },
		{ 50, 62, 14, 62, "gold", B },
	},
	rocket = {
		{ 27, 72, 24, 34, "gold", R, 25, true },
		{ 73, 72, 24, 34, "gold", R, -25, true },
		{ 50, 24, 30, 30, M, B, 45 },
		{ 50, 54, 42, 60, M, R },
		{ 50, 46, 22, 22, W, O },
		{ 50, 90, 22, 16, D, R },
	},
	lolly = {
		{ 50, 74, 9, 48, "brown", O },
		{ 50, 34, 64, 64, M, O },
		{ 50, 34, 40, 40, W, O },
		{ 50, 34, 20, 20, M, O },
	},
	umbrella = {
		{ 50, 62, 7, 56, D, B, 0, true },
		{ 59, 91, 24, 9, D, O, 0, true },
		{ 50, 34, 90, 36, M, O },
		{ 50, 34, 34, 36, W, O },
	},
}

-- Draw a thing to fill `parent`, which should be square.
function SpotArt.draw(parent: GuiObject, kind: string, colour: number, flip: boolean, bare: boolean)
	for order, part in SHAPES[kind] do
		if bare and part[8] then
			continue
		end
		local paint: string = part[5]
		local frame = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((if flip then 100 - part[1] else part[1]) / 100, part[2] / 100),
			Size = UDim2.fromScale(part[3] / 100, part[4] / 100),
			Rotation = (if flip then -1 else 1) * (part[7] or 0),
			BackgroundColor3 = if paint == M then SpotArt.COLOURS[colour] else (PAINT :: any)[paint],
			ZIndex = parent.ZIndex + order // 4,
			Parent = parent,
		})
		if part[6] > 0 then
			Kit.new("UICorner", { CornerRadius = UDim.new(part[6], 0), Parent = frame })
		end
	end
end

return SpotArt
