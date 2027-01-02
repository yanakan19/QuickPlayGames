--!strict
-- Draws one hole, flat and clean: a rough grass ground, a bright green fairway, thick
-- off-white walls casting a soft shadow, and white blocks and corners. Everything
-- is placed by scale on a 100 x 140 frame, so a resize needs no redraw. What is
-- drawn solid is exactly what Physics.luau bounces off.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Holes = require(ReplicatedStorage.Shared.Games.MiniGolf.Holes)

-- A golf course is green in both themes; the dark one is only turned down.
local PALETTE: { [string]: { [string]: Color3 } } = {
	light = {
		stone = Color3.fromHex("5E9A48"),
		shade = Color3.fromHex("45762F"),
		grass = Color3.fromHex("0BA926"),
		slope = Color3.fromHex("10C430"),
		arrow = Color3.fromHex("63DB76"),
		low = Color3.fromHex("078A1E"),
		wall = Color3.fromHex("FFFFF7"),
		sand = Color3.fromHex("E6D488"),
		water = Color3.fromHex("2F9BD6"),
		wave = Color3.fromHex("BFE4F7"),
		mover = Color3.fromHex("FFD166"),
		flag = Color3.fromHex("E22626"),
		cup = Color3.fromHex("10231A"),
		ball = Color3.fromHex("FFFFF7"),
	},
	dark = {
		stone = Color3.fromHex("2E5130"),
		shade = Color3.fromHex("203A22"),
		grass = Color3.fromHex("0A7F22"),
		slope = Color3.fromHex("0E9A2B"),
		arrow = Color3.fromHex("48B85C"),
		low = Color3.fromHex("06641A"),
		wall = Color3.fromHex("E4E4DA"),
		sand = Color3.fromHex("B9A862"),
		water = Color3.fromHex("20719F"),
		wave = Color3.fromHex("8FC0D8"),
		mover = Color3.fromHex("E0AF45"),
		flag = Color3.fromHex("D62222"),
		cup = Color3.fromHex("06140C"),
		ball = Color3.fromHex("F6F7F2"),
	},
}

local WALL = 3 -- course units, how thick a wall is drawn
local MARGIN = 5 -- kept clear round the course, for its wall and shadow

local DROP = 1.6 -- how far the wall's shadow falls

local Course = { WALL = WALL, MARGIN = MARGIN }

export type Painter = (instance: any, property: string, key: string) -> ()

export type Drawn = {
	mover: Frame?,
	bumpers: { Frame },
	flag: Frame,
	cup: Frame,
}

-- Paints with the palette and repaints when the theme changes. `parent` owns the watcher.
function Course.painter(parent: Instance): Painter
	local painted: { [Instance]: { [string]: string } } = {}
	local shade = ""
	local function set(instance: any, property: string, key: string)
		instance[property] = PALETTE[if Theme.isDark() then "dark" else "light"][key]
	end
	-- Theme has no change signal, but anything bound to it changes colour.
	local probe = Kit.new("Frame", { Visible = false, Theme = { BackgroundColor3 = "bg" }, Parent = parent })
	shade = Theme.name
	probe:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		if shade == Theme.name then
			return
		end
		shade = Theme.name
		for instance, properties in painted do
			for property, key in properties do
				set(instance, property, key)
			end
		end
	end)
	return function(instance: any, property: string, key: string)
		local properties = painted[instance]
		if not properties then
			properties = {}
			painted[instance] = properties
			instance.Destroying:Once(function()
				painted[instance] = nil
			end)
		end
		properties[property] = key
		set(instance, property, key)
	end
end

local function place(x: number, y: number): UDim2
	return UDim2.fromScale(x / Holes.W, y / Holes.H)
end
Course.place = place

-- A circle of radius `r` course units.
function Course.disc(r: number, x: number, y: number, props: { [string]: any }): Frame
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	props.Position = place(x, y)
	props.Size = place(r * 2, r * 2)
	props.Corner = 1
	return Kit.new("Frame", props)
end

-- The stone the course lies on. The view stretches it over the whole game area.
function Course.stone(parent: Instance, paint: Painter): Frame
	local stone = Kit.new("Frame", { Name = "Stone", BorderSizePixel = 0, ZIndex = 0, Parent = parent })
	paint(stone, "BackgroundColor3", "stone")
	return stone
end

-- Half a square, cut corner to corner by a gradient, so its long side is smooth.
local TURN = { 45, 135, 225, 315 }
local HALF = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.499, 0),
	NumberSequenceKeypoint.new(0.501, 1),
	NumberSequenceKeypoint.new(1, 1),
})

function Course.draw(layer: Instance, hole: Holes.Hole, paint: Painter): Drawn
	local function box(
		name: string,
		x: number,
		y: number,
		w: number,
		h: number,
		key: string,
		z: number,
		corner: number?
	): Frame
		local frame = Kit.new("Frame", {
			Name = name,
			Position = place(x, y),
			Size = place(w, h),
			BorderSizePixel = 0,
			ZIndex = z,
			Corner = corner,
			Parent = layer,
		})
		paint(frame, "BackgroundColor3", key)
		return frame
	end
	local function disc(x: number, y: number, r: number, key: string, z: number): Frame
		local frame = Course.disc(r, x, y, { ZIndex = z, BorderSizePixel = 0, Parent = layer })
		paint(frame, "BackgroundColor3", key)
		return frame
	end
	local function half(name: string, t: Holes.Tri, down: number, key: string, z: number)
		local frame = box(name, t.x, t.y + down, t.s, t.s, key, z)
		Kit.new("UIGradient", { Rotation = TURN[t.corner], Transparency = HALF, Parent = frame })
	end

	-- The outline is the floor's own shape grown by a wall's width: its shadow,
	-- then the wall in white, then the fairway over the middle.
	for _, r in hole.floor do
		local x, y, w, h = r.x - WALL, r.y - WALL, r.w + 2 * WALL, r.h + 2 * WALL
		box("Shadow", x, y + DROP, w, h, "shade", 1)
		box("Wall", x, y, w, h, "wall", 2)
	end
	for _, r in hole.floor do
		box("Turf", r.x, r.y, r.w, r.h, "grass", 3)
	end

	for _, s in hole.slopes do
		box("Slope", s.x, s.y, s.w, s.h, "slope", 4)
		-- one small arrow in the middle, pointing downhill
		local angle = math.atan2(s.dy, s.dx)
		local x, y = s.x + s.w / 2, s.y + s.h / 2
		-- a solid triangle, laid in shrinking slices from its base to its tip
		for n = 0, 5 do
			local along = n * 0.8 - 2.4
			local bar =
				box("Arrow", x + math.cos(angle) * along, y + math.sin(angle) * along, 0.9, 6 - n, "arrow", 5)
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Rotation = math.deg(angle)
		end
	end

	for _, r in hole.sand do
		box("Sand", r.x, r.y, r.w, r.h, "sand", 6, 6)
	end
	for _, r in hole.water do
		box("Water", r.x, r.y, r.w, r.h, "water", 6, 6)
		local row = 0
		for y = r.y + 5, r.y + r.h - 3, 8 do
			row += 1
			for x = r.x + 4 + (row % 2) * 5, r.x + r.w - 8, 15 do
				box("Wave", x, y, 5, 0.8, "wave", 7, 2)
			end
		end
	end

	local drawn = { bumpers = {} } :: any

	-- A cut corner: white to the line the ball bounces off, then stone again a
	-- wall's width beyond it.
	for _, t in hole.corners do
		local right = t.corner == 2 or t.corner == 3
		local bottom = t.corner >= 3
		local outer = t.s + 2 * WALL
		local beyond = t.s + (2 - 1.414) * WALL
		local x = if right then t.x + t.s + WALL else t.x - WALL
		local y = if bottom then t.y + t.s + WALL else t.y - WALL
		local function corner(name: string, leg: number, down: number, key: string, z: number)
			local tri = { x = if right then x - leg else x, y = if bottom then y - leg else y, s = leg }
			half(name, { x = tri.x, y = tri.y, s = leg, corner = t.corner }, down, key, z)
		end
		corner("Corner", outer, 0, "wall", 8)
		if bottom then
			-- the wall's shadow on the stone below the slant
			corner("CornerShade", beyond + DROP, DROP, "shade", 9)
		end
		-- a hair past the corner, so that no seam of what is under it shows
		local hair = 0.4
		x += if right then hair else -hair
		y += if bottom then hair else -hair
		corner("Outside", beyond + 2 * hair, if bottom then DROP else 0, "stone", 10)
	end

	-- What stands free is solid white, over its own shadow on the grass.
	for _, t in hole.wedges do
		half("WedgeShadow", t, 1.4, "low", 7)
		half("Wedge", t, 0, "wall", 11)
	end
	for _, r in hole.blocks do
		box("BlockShadow", r.x, r.y + 1.4, r.w, r.h, "low", 7)
		box("Block", r.x, r.y, r.w, r.h, "wall", 11)
	end

	local mover = hole.mover
	if mover then
		-- the track it slides along
		for i = 0, 14 do
			local x = mover.x + mover.w / 2 + mover.dx * i / 14
			local y = mover.y + mover.h / 2 + mover.dy * i / 14
			disc(x, y, 0.8, "arrow", 8)
		end
		-- orange, so it is never taken for a still one
		local carriage = Kit.group({
			Name = "Mover",
			Position = place(mover.x, mover.y),
			Size = place(mover.w, mover.h),
			ZIndex = 11,
			Parent = layer,
		})
		for i, key in { "low", "mover" } do
			local part = Kit.new("Frame", {
				Position = UDim2.fromOffset(0, if i == 1 then 4 else 0),
				Size = UDim2.fromScale(1, 1),
				BorderSizePixel = 0,
				ZIndex = i,
				Parent = carriage,
			})
			paint(part, "BackgroundColor3", key)
		end
		drawn.mover = carriage
	end

	for i, b in hole.bumpers do
		local group = Course.disc(
			b.r,
			b.x,
			b.y,
			{ Name = "Bumper", BackgroundTransparency = 1, ZIndex = 11, Parent = layer }
		)
		local function ring(scale: number, key: string, z: number, dy: number)
			local frame = Kit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, dy),
				Size = UDim2.fromScale(scale, scale),
				BorderSizePixel = 0,
				ZIndex = z,
				Corner = 1,
				Parent = group,
			})
			paint(frame, "BackgroundColor3", key)
		end
		ring(1, "low", 7, 4)
		ring(1, "wall", 8, 0)
		-- a green middle: round things kick
		ring(0.4, "slope", 9, 0)
		drawn.bumpers[i] = group
	end

	local cup = disc(hole.cup.x, hole.cup.y, Holes.CUP, "cup", 12)
	cup.Name = "Cup"
	drawn.cup = cup

	local flag = Kit.group({
		Name = "Flag",
		Position = place(hole.cup.x, hole.cup.y),
		Size = UDim2.new(),
		ZIndex = 30,
		Parent = layer,
	})
	local pole = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(2, 36),
		BorderSizePixel = 0,
		ZIndex = 30,
		Parent = flag,
	})
	paint(pole, "BackgroundColor3", "ball")
	-- a pennant, built from shrinking slices
	for i = 0, 5 do
		local slice = Kit.new("Frame", {
			Position = UDim2.fromOffset(1, -36 + i * 2),
			Size = UDim2.fromOffset(16 - math.abs(i * 2 - 5) * 3, 2),
			BorderSizePixel = 0,
			ZIndex = 30,
			Parent = flag,
		})
		paint(slice, "BackgroundColor3", "flag")
	end
	drawn.flag = flag
	return drawn :: Drawn
end

return Course
