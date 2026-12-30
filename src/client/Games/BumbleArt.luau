--!strict
-- How Bumble Dash looks: chunky pixel art, all of it frames, so nothing needs
-- uploading and every pixel stays square. Sizes are in the game's art pixels.
local Kit = require(script.Parent.Parent.Ui.Kit)

local BumbleArt = {}

local COLOURS: { [string]: Color3 } = {
	k = Color3.fromHex("2A1B2E"), -- outline
	y = Color3.fromHex("FFD43B"), -- body
	o = Color3.fromHex("F59F00"), -- body shade
	w = Color3.fromHex("FFFFFF"),
	b = Color3.fromHex("BDE7FF"), -- wing shade
	p = Color3.fromHex("FF8787"), -- cheek
}
BumbleArt.SKY = Color3.fromHex("7FD6F5")
BumbleArt.BEE = Vector2.new(17, 14)

-- The bee facing right: the body, then the wing raised and lowered.
local BODY = {
	".................",
	".................",
	".................",
	".....kkkkkkk.....",
	"...kkyykyyyyk....",
	"..kyykyykyywwk...",
	"..kyykyykywwkk...",
	"kkkyykyykywwkkk..",
	"..kyykyykyywwk...",
	"..kookookoopok...",
	"...kkooookook....",
	".....kkkkkkk.....",
}
local WING_UP = {
	"....kkk..........",
	"...kwwwk.........",
	"...kwwwbk........",
	"....kwwbbk.......",
	".....kbbk........",
}
local WING_DOWN = {
	".................",
	".................",
	".................",
	".................",
	"..kkkkk..........",
	".kwwwwbk.........",
	"..kkbbbk.........",
	"....kkk..........",
}

local function rect(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	across: number,
	down: number,
	colour: Color3,
	z: number
): Frame
	return Kit.new("Frame", {
		Position = UDim2.fromScale(x / across, y / down),
		Size = UDim2.fromScale(w / across, h / down),
		BackgroundColor3 = colour,
		BorderSizePixel = 0,
		ZIndex = z,
		Parent = parent,
	})
end

-- One frame for each run of a colour in each row.
local function sprite(parent: Instance, rows: { string }, z: number, fade: number)
	local across, down = BumbleArt.BEE.X, BumbleArt.BEE.Y
	for y, row in rows do
		local x = 1
		while x <= #row do
			local ch = string.sub(row, x, x)
			local stop = x
			while string.sub(row, stop + 1, stop + 1) == ch do
				stop += 1
			end
			local colour = COLOURS[ch]
			if colour then
				rect(parent, x - 1, y - 1, stop - x + 1, 1, across, down, colour, z).BackgroundTransparency =
					fade
			end
			x = stop + 1
		end
	end
end

export type Bee = { frame: Frame, up: Frame, down: Frame }

-- `field` is the world's size, `fade` to see through it.
function BumbleArt.bee(parent: Instance, name: string, field: Vector2, fade: number, z: number): Bee
	local frame = Kit.group({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(BumbleArt.BEE.X / field.X, BumbleArt.BEE.Y / field.Y),
		ZIndex = z,
		Parent = parent,
	})
	sprite(frame, BODY, z, fade)
	local up = Kit.group({ Name = "Up", ZIndex = z, Parent = frame })
	local down = Kit.group({ Name = "Down", ZIndex = z, Visible = false, Parent = frame })
	sprite(up, WING_UP, z + 1, fade)
	sprite(down, WING_DOWN, z + 1, fade)
	return { frame = frame, up = up, down = down }
end

-- A hive hanging from above and a brick stack below, each as tall as the field so
-- that only where they end has to move. Placed by their left edge.
export type Pair = { frame: Frame, hive: Frame, stack: Frame }

local HIVE = { "8A4B08", "E8890C", "FFB627", "FFD873" }
local BRICK = { "5B2333", "B5483B", "D9685A", "F29C8B" }

function BumbleArt.pair(parent: Instance, field: Vector2, wide: number): Pair
	local frame = Kit.group({
		Name = "Gap",
		Size = UDim2.fromScale(wide / field.X, 1),
		ZIndex = 2,
		Parent = parent,
	})
	local tall = field.Y
	local function column(colours: { string }, name: string): Frame
		local holder = Kit.group({ Name = name, ZIndex = 2, Parent = frame })
		local function add(x: number, y: number, w: number, h: number, c: number, z: number)
			rect(holder, x, y, w, h, wide, tall, Color3.fromHex(colours[c]), z)
		end
		add(1, 0, wide - 2, tall, 1, 2)
		add(2, 0, wide - 4, tall, 3, 3)
		add(3, 0, 3, tall, 4, 4)
		add(wide - 7, 0, 5, tall, 2, 4)
		return holder
	end
	local hive = column(HIVE, "Hive")
	hive.AnchorPoint = Vector2.new(0, 1)
	local stack = column(BRICK, "Stack")
	local function line(holder: Frame, y: number, colours: { string })
		rect(holder, 1, y, wide - 2, 1, wide, tall, Color3.fromHex(colours[1]), 5)
	end
	-- comb rings on the hive, courses on the bricks
	for i = 1, 17 do
		line(hive, tall - i * 10, HIVE)
		line(stack, i * 9, BRICK)
		for _, x in { if i % 2 == 0 then 7 else 13, if i % 2 == 0 then 17 else 21 } do
			rect(stack, x, i * 9, 1, 9, wide, tall, Color3.fromHex(BRICK[1]), 5)
		end
	end
	-- the hive's mouth end is rounded off in two steps, the stack has a stone cap
	rect(hive, 0, tall - 6, wide, 4, wide, tall, Color3.fromHex(HIVE[1]), 6)
	rect(hive, 1, tall - 5, wide - 2, 2, wide, tall, Color3.fromHex(HIVE[2]), 7)
	rect(hive, 4, tall - 2, wide - 8, 2, wide, tall, Color3.fromHex(HIVE[1]), 6)
	rect(stack, 0, 0, wide, 6, wide, tall, COLOURS.k, 6)
	rect(stack, 1, 1, wide - 2, 3, wide, tall, Color3.fromHex("C9C4D4"), 7)
	rect(stack, 1, 4, wide - 2, 1, wide, tall, Color3.fromHex("8D87A0"), 7)
	return { frame = frame, hive = hive, stack = stack }
end

-- Clouds, far hills and the ground. Returns how to roll them by a distance in
-- art pixels.
function BumbleArt.scenery(field: Frame, size: Vector2, ground: number): (number) -> ()
	local W, H = size.X, size.Y
	local function strip(name: string, z: number): Frame
		return Kit.group({ Name = name, ZIndex = z, Parent = field })
	end
	local function add(parent: Frame, x: number, y: number, w: number, h: number, hex: string, z: number)
		rect(parent, x, y, w, h, W, H, Color3.fromHex(hex), z)
	end
	-- each strip repeats every `every` pixels, so it is drawn a little wider
	local clouds = strip("Clouds", 1)
	for i = 0, 2 do
		local x, y = i * 72, if i % 2 == 0 then 24 else 48
		add(clouds, x + 8, y, 14, 4, "FFFFFF", 1)
		add(clouds, x + 3, y + 4, 26, 4, "FFFFFF", 1)
		add(clouds, x, y + 8, 34, 4, "FFFFFF", 1)
		add(clouds, x + 4, y + 12, 26, 2, "D6F1FC", 1)
	end
	local hills = strip("Hills", 1)
	for i = 0, 4 do
		local x = i * 48
		for step, w in { 12, 24, 34, 44, 48 } do
			add(hills, x + (48 - w) // 2, ground - 36 + step * 6, w, 6, "9EDB8C", 1)
		end
		add(hills, x + 20, ground - 30, 8, 3, "C3EBAA", 1)
	end
	local soil = strip("Ground", 7)
	add(soil, 0, ground, W, H - ground, "D9A066", 7)
	add(soil, 0, ground, W, 7, "5DBB45", 8)
	add(soil, 0, ground, W, 1, "2A1B2E", 9)
	add(soil, 0, ground + 7, W, 2, "3C7A2E", 9)
	local tufts = strip("Tufts", 9)
	for i = 0, 13 do
		local x = i * 12
		add(tufts, x, ground + 1, 6, 4, "8BD856", 9)
		add(tufts, x + 3, ground + 13, 4, 3, "B57A45", 9)
		add(tufts, x + 9, ground + 18, 3, 2, "EBBF86", 9)
	end

	local function roll(distance: number)
		clouds.Position = UDim2.fromScale(-math.floor(distance * 0.2 % 144) / W, 0)
		hills.Position = UDim2.fromScale(-math.floor(distance * 0.4 % 48) / W, 0)
		tufts.Position = UDim2.fromScale(-math.floor(distance % 12) / W, 0)
	end
	roll(0)
	return roll
end

return BumbleArt
