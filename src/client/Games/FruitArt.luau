--!strict
-- Fruit and bombs for Fruit Slicer: pieces of the play-fruit sheet
-- (docs/art/icons/play-fruit.js) once it has an id, and frames until then. Fruit
-- keep their colours in every theme. A bomb is dark, ringed and crossed, with a
-- lit fuse, so it is not told by colour.
local Kit = require(script.Parent.Parent.Ui.Kit)
local Pictures = require(script.Parent.Pictures)

local FruitArt = {}

local function hex(code: string): Color3
	return Color3.fromHex(code)
end

local WHITE = Color3.new(1, 1, 1)
local LEAF, STEM, BOMB, WARN = hex("2E8B45"), hex("6B4526"), hex("262433"), hex("FF4D4D")

-- apple, orange, watermelon, pineapple, banana, strawberry,
-- kiwi, pear, peach, lemon, grapes, coconut
FruitArt.SKIN = {
	hex("E5342B"),
	hex("FF8C14"),
	hex("3E9E3A"),
	hex("E8A412"),
	hex("FFD21F"),
	hex("E8203A"),
	hex("8C6434"),
	hex("A9CC2E"),
	hex("FF9A6B"),
	hex("FFE017"),
	hex("8B3FD1"),
	hex("7A4A22"),
}
-- the inside, and the colour of the juice
FruitArt.FLESH = {
	hex("FFF3CF"),
	hex("FFA92E"),
	hex("FF4D5E"),
	hex("FFE066"),
	hex("FFF0B0"),
	hex("FF8A96"),
	hex("86C93A"),
	hex("F6F0B8"),
	hex("FFC45C"),
	hex("FFF27A"),
	hex("C9A0F0"),
	hex("FFFFFF"),
}

-- One part: {x, y, w, h, colour, turn?, corner?}, as shares of the whole.
type Part = { any }

local function disc(x: number, y: number, w: number, h: number, colour: Color3, turn: number?): Part
	return { x, y, w, h, colour, turn or 0, 0.5 }
end

local function leaf(x: number, y: number): { Part }
	return { disc(x - 0.1, y + 0.02, 0.08, 0.2, STEM, 15), disc(x + 0.08, y, 0.3, 0.14, LEAF, -25) }
end

-- The body of each kind, then what lies on it.
local function parts(kind: number): ({ Part }, { Part })
	local skin = FruitArt.SKIN[kind]
	local dark = skin:Lerp(Color3.new(), 0.35)
	local pale = skin:Lerp(WHITE, 0.45)
	local on: { Part } = {}
	if kind == 3 then -- watermelon: stripes
		for _, x in { 0.3, 0.5, 0.7 } do
			table.insert(on, disc(x, 0.52, 0.08, 0.66, dark))
		end
		return { disc(0.5, 0.52, 0.96, 0.8, skin) }, on
	elseif kind == 4 then -- pineapple: a lattice and a crown
		for _, y in { 0.48, 0.63, 0.78 } do
			table.insert(on, { 0.5, y, 0.58, 0.03, dark, 28, 0.5 })
			table.insert(on, { 0.5, y, 0.58, 0.03, dark, -28, 0.5 })
		end
		for _, turn in { -38, 0, 38 } do
			table.insert(on, disc(0.5 + turn / 260, 0.17, 0.13, 0.36, LEAF, turn))
		end
		return { disc(0.5, 0.64, 0.64, 0.72, skin) }, on
	elseif kind == 5 then -- banana: three lengths in a curve
		return {
			disc(0.27, 0.52, 0.42, 0.22, skin, 38),
			disc(0.73, 0.52, 0.42, 0.22, skin, -38),
			disc(0.5, 0.62, 0.52, 0.27, skin),
		}, { disc(0.11, 0.37, 0.1, 0.1, STEM), disc(0.89, 0.39, 0.07, 0.07, STEM) }
	elseif kind == 6 then -- strawberry: a point, seeds and a green cap
		for _, at in
			{ { 0.35, 0.45 }, { 0.65, 0.45 }, { 0.5, 0.58 }, { 0.34, 0.66 }, { 0.66, 0.66 }, { 0.5, 0.78 } }
		do
			table.insert(on, disc(at[1], at[2], 0.055, 0.075, hex("FFE79A")))
		end
		for _, turn in { -60, 0, 60 } do
			table.insert(on, disc(0.5 + turn / 330, 0.24, 0.13, 0.3, LEAF, turn))
		end
		return {
			disc(0.35, 0.47, 0.48, 0.48, skin),
			disc(0.65, 0.47, 0.48, 0.48, skin),
			disc(0.5, 0.63, 0.58, 0.64, skin),
		},
			on
	elseif kind == 7 then -- kiwi: fuzz
		for i = 1, 9 do
			table.insert(
				on,
				disc(0.5 + 0.27 * math.cos(i * 0.7), 0.54 + 0.22 * math.sin(i * 0.7), 0.04, 0.04, pale)
			)
		end
		return { disc(0.5, 0.54, 0.84, 0.74, skin) }, on
	elseif kind == 8 then -- pear
		return { disc(0.5, 0.66, 0.72, 0.62, skin), disc(0.5, 0.4, 0.42, 0.52, skin) }, leaf(0.5, 0.11)
	elseif kind == 9 then -- peach: a crease
		on = leaf(0.52, 0.13)
		table.insert(on, disc(0.47, 0.57, 0.035, 0.66, hex("D0455A"), 8))
		return { disc(0.5, 0.56, 0.84, 0.84, skin) }, on
	elseif kind == 10 then -- lemon: pointed ends
		return {
			disc(0.13, 0.53, 0.2, 0.16, skin),
			disc(0.87, 0.53, 0.2, 0.16, skin),
			disc(0.5, 0.53, 0.76, 0.68, skin),
		},
			on
	elseif kind == 11 then -- grapes
		local body = {}
		for _, at in
			{
				{ 0.3, 0.34 },
				{ 0.5, 0.3 },
				{ 0.7, 0.36 },
				{ 0.24, 0.52 },
				{ 0.42, 0.5 },
				{ 0.62, 0.54 },
				{ 0.36, 0.68 },
				{ 0.56, 0.72 },
				{ 0.47, 0.86 },
			}
		do
			table.insert(body, disc(at[1], at[2], 0.27, 0.27, skin))
			table.insert(on, disc(at[1] - 0.05, at[2] - 0.05, 0.07, 0.07, pale))
		end
		table.insert(on, disc(0.6, 0.15, 0.26, 0.13, LEAF, -20))
		return body, on
	elseif kind == 12 then -- coconut: three eyes
		for _, at in { { 0.44, 0.38 }, { 0.6, 0.37 }, { 0.52, 0.51 } } do
			table.insert(on, disc(at[1], at[2], 0.09, 0.09, hex("2A1606")))
		end
		return { disc(0.5, 0.54, 0.84, 0.84, skin) }, on
	elseif kind == 1 then -- apple: two shoulders
		return { disc(0.37, 0.54, 0.58, 0.74, skin), disc(0.63, 0.54, 0.58, 0.74, skin) }, leaf(0.5, 0.12)
	end
	on = leaf(0.5, 0.12) -- orange: a dimpled skin
	for _, at in { { 0.62, 0.62 }, { 0.7, 0.48 }, { 0.5, 0.74 }, { 0.38, 0.66 } } do
		table.insert(on, disc(at[1], at[2], 0.04, 0.04, dark))
	end
	return { disc(0.5, 0.56, 0.84, 0.84, skin) }, on
end

local function add(parent: Instance, part: Part, z: number): Frame
	local frame = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(part[1], part[2]),
		Size = UDim2.fromScale(part[3], part[4]),
		BackgroundColor3 = part[5],
		Rotation = part[6],
		ZIndex = z,
		Parent = parent,
	})
	Kit.new("UICorner", { CornerRadius = UDim.new(part[7], 0), Parent = frame })
	return frame
end

export type Fruit = { frame: Frame, look: number } -- 0 is a bomb, else the kind

-- One fruit or bomb, to be used again for the same look.
function FruitArt.make(parent: Instance, look: number): Fruit
	local frame =
		Kit.group({ Name = "Fruit", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, Parent = parent })
	if Pictures.has("play-fruit") then
		Pictures.new(if look == 0 then "fruitBomb" else "fruit" .. look, { ZIndex = 2, Parent = frame })
		return { frame = frame, look = look }
	end
	local body, on: { Part }
	if look == 0 then
		body = { disc(0.5, 0.57, 0.82, 0.82, BOMB) }
		on = {
			{ 0.55, 0.14, 0.2, 0.14, hex("7A7F8E"), 14, 0.3 },
			{ 0.68, 0.07, 0.24, 0.05, hex("C9A46A"), -20, 0.5 },
			disc(0.82, 0.04, 0.17, 0.17, hex("FFD11A")),
			{ 0.5, 0.57, 0.5, 0.11, WARN, 45, 0.3 },
			{ 0.5, 0.57, 0.5, 0.11, WARN, -45, 0.3 },
		}
	else
		body, on = parts(look)
	end
	for _, part in body do
		-- the shadow, down and to the right
		local shade = add(
			frame,
			{ part[1] + 0.06, part[2] + 0.08, part[3], part[4], Color3.new(), part[6], part[7] },
			1
		)
		shade.BackgroundTransparency = 0.7
	end
	for _, part in body do
		local made = add(frame, part, 2)
		if look == 0 then
			Kit.new("UIStroke", { Thickness = 2.5, Color = WARN, Parent = made })
		elseif look ~= 5 then
			-- lit from the top left
			made.BackgroundColor3 = WHITE
			Kit.new("UIGradient", {
				Rotation = 60 - made.Rotation,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, part[5]:Lerp(WHITE, 0.3)),
					ColorSequenceKeypoint.new(0.5, part[5]),
					ColorSequenceKeypoint.new(1, part[5]:Lerp(Color3.new(), 0.3)),
				}),
				Parent = made,
			})
		end
	end
	for _, part in on do
		add(frame, part, 3)
	end
	if look ~= 11 then
		add(frame, disc(0.34, 0.45, 0.18, 0.11, WHITE, -35), 4).BackgroundTransparency = 0.4
	end
	return { frame = frame, look = look }
end

return FruitArt
