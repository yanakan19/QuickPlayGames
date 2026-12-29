--!strict
-- Fruit and bombs for Fruit Slicer, from frames. Fruit keep their colours in
-- every theme. A bomb is dark, ringed and crossed, so it is not told by colour.
local Kit = require(script.Parent.Parent.Ui.Kit)

local FruitArt = {}

-- plum, orange, lime, cherry, lemon
FruitArt.SKIN = {
	Color3.fromHex("8B4FD1"),
	Color3.fromHex("FF9326"),
	Color3.fromHex("5CBF4A"),
	Color3.fromHex("E8394F"),
	Color3.fromHex("F5CF2E"),
}
FruitArt.FLESH = {
	Color3.fromHex("F3B6E4"),
	Color3.fromHex("FFD27A"),
	Color3.fromHex("D5F59A"),
	Color3.fromHex("FFA4AE"),
	Color3.fromHex("FFF3A6"),
}
local LEAF = Color3.fromHex("2E8B45")
local STEM = Color3.fromHex("6B4526")
local BOMB = Color3.fromHex("262433")
local WARN = Color3.fromHex("FF4D4D")
local WHITE = Color3.new(1, 1, 1)

local function part(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	colour: Color3,
	z: number,
	rotation: number?,
	round: number?
): Frame
	local frame = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundColor3 = colour,
		Rotation = rotation or 0,
		ZIndex = z,
		Parent = parent,
	})
	Kit.new("UICorner", { CornerRadius = UDim.new(round or 0.5, 0), Parent = frame })
	return frame
end

export type Fruit = {
	frame: Frame,
	body: Frame,
	leaf: Frame,
	stem: Frame,
	shine: Frame,
	cross: { Frame },
	ring: UIStroke,
}

-- One thing that can be any fruit or a bomb, so that a few can be used again.
function FruitArt.make(parent: Instance): Fruit
	local frame =
		Kit.group({ Name = "Fruit", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, Parent = parent })
	local body = part(frame, 0.5, 0.55, 0.86, 0.86, WHITE, 2)
	local ring = Kit.new("UIStroke", { Thickness = 2, Color = WARN, Enabled = false, Parent = body })
	local stem = part(frame, 0.52, 0.11, 0.09, 0.2, STEM, 3, 15, 0.3)
	local leaf = part(frame, 0.68, 0.11, 0.3, 0.15, LEAF, 3, -25)
	local shine = part(frame, 0.34, 0.38, 0.2, 0.14, WHITE, 3, -35)
	shine.BackgroundTransparency = 0.35
	local cross = {
		part(frame, 0.5, 0.55, 0.5, 0.11, WHITE, 4, 45, 0.3),
		part(frame, 0.5, 0.55, 0.5, 0.11, WHITE, 4, -45, 0.3),
	}
	return { frame = frame, body = body, leaf = leaf, stem = stem, shine = shine, cross = cross, ring = ring }
end

function FruitArt.dress(fruit: Fruit, bomb: boolean, kind: number)
	fruit.body.BackgroundColor3 = if bomb then BOMB else FruitArt.SKIN[kind]
	fruit.ring.Enabled = bomb
	fruit.leaf.Visible = not bomb and kind ~= 5
	fruit.stem.BackgroundColor3 = if bomb then WARN else STEM
	fruit.shine.Visible = not bomb
	for _, bar in fruit.cross do
		bar.Visible = bomb
	end
end

return FruitArt
