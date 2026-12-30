--!strict
-- Draws one hole, flat and clean: a stone ground, a bright green fairway, thick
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
		stone = Color3.fromHex("BBBEAC"),
		shade = Color3.fromHex("999C8B"),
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
		stone = Color3.fromHex("454A3F"),
		shade = Color3.fromHex("2E322A"),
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
local MARGIN = 9 -- how far the stone reaches beyond the course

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

-- The stone round the course, with the outer wall and its shadow. Drawn once:
-- every hole shares it, and each hole's cuts are drawn over its wall.
function Course.frame(field: Instance, paint: Painter)
	local function box(
		name: string,
		x: number,
		y: number,
		w: number,
		h: number,
		key: string,
		z: number
	): Frame
		local made = Kit.new("Frame", {
			Name = name,
			Position = place(x, y),
			Size = place(w, h),
			BorderSizePixel = 0,
			ZIndex = z,
			Parent = field,
		})
		paint(made, "BackgroundColor3", key)
		return made
	end
	local w, h = Holes.W, Holes.H
	box("Stone", -MARGIN, -MARGIN, w + 2 * MARGIN, h + 2 * MARGIN, "stone", 0)
	box("Shadow", -WALL, -WALL + 1.6, w + 2 * WALL, h + 2 * WALL, "shade", 0)
	box("Wall", -WALL, -WALL, w + 2 * WALL, h + 2 * WALL, "wall", 0)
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

	box("Turf", 0, 0, Holes.W, Holes.H, "grass", 1)

	for _, s in hole.slopes do
		box("Slope", s.x, s.y, s.w, s.h, "slope", 2)
		-- one small arrow in the middle of each stretch, pointing downhill
		local count = math.max(1, math.floor(s.w / 40))
		local angle = math.atan2(s.dy, s.dx)
		for i = 1, count do
			local x, y = s.x + (i - 0.5) * s.w / count, s.y + s.h / 2
			-- a solid triangle, laid in shrinking slices from its base to its tip
			for n = 0, 5 do
				local along = n * 0.8 - 2.4
				local bar = box(
					"Arrow",
					x + math.cos(angle) * along,
					y + math.sin(angle) * along,
					0.9,
					6 - n,
					"arrow",
					3
				)
				bar.AnchorPoint = Vector2.new(0.5, 0.5)
				bar.Rotation = math.deg(angle)
			end
		end
	end

	for _, r in hole.sand do
		box("Sand", r.x, r.y, r.w, r.h, "sand", 4, 6)
	end
	for _, r in hole.water do
		box("Water", r.x, r.y, r.w, r.h, "water", 4, 6)
		local row = 0
		for y = r.y + 5, r.y + r.h - 3, 8 do
			row += 1
			for x = r.x + 4 + (row % 2) * 5, r.x + r.w - 8, 15 do
				box("Wave", x, y, 5, 0.8, "wave", 5, 2)
			end
		end
	end

	-- The outline: each cut is wall all over, then stone a wall's width in from
	-- wherever fairway is. All the white goes down before any stone, so two cuts
	-- that overlap make one shape.
	for _, c in hole.cuts do
		local left, top = c.x <= 0, c.y <= 0
		local right, bottom = c.x + c.w >= Holes.W, c.y + c.h >= Holes.H
		local x0 = if left then -WALL else c.x
		local y0 = if top then -WALL else c.y
		local x1 = if right then Holes.W + WALL else c.x + c.w
		local y1 = if bottom then Holes.H + WALL else c.y + c.h
		box("Wall", x0, y0, x1 - x0, y1 - y0, "wall", 6)
		-- its shadow falls on the fairway below it
		if not bottom then
			box("Shadow", c.x, c.y + c.h, c.w, 1.4, "low", 5)
		end
		local sx0 = if left then -MARGIN else c.x + WALL
		local sy0 = if top then -MARGIN else c.y + WALL
		local sx1 = if right then Holes.W + MARGIN else c.x + c.w - WALL
		local sy1 = if bottom then Holes.H + MARGIN else c.y + c.h - WALL
		box("Outside", sx0, sy0, sx1 - sx0, sy1 - sy0, "stone", 7)
		-- and under the wall along its top, onto the stone
		if not top then
			box(
				"Shadow",
				math.max(sx0, -WALL),
				sy0,
				math.min(sx1, Holes.W + WALL) - math.max(sx0, -WALL),
				1.6,
				"shade",
				8
			)
		end
	end

	local drawn = { bumpers = {} } :: any

	for _, t in hole.tris do
		half("CornerShadow", t, 1.4, "low", 5)
		half("Corner", t, 0, "wall", 9)
	end
	for _, r in hole.blocks do
		box("BlockShadow", r.x, r.y + 1.4, r.w, r.h, "low", 5)
		box("Block", r.x, r.y, r.w, r.h, "wall", 9)
	end

	local mover = hole.mover
	if mover then
		-- the track it slides along
		for i = 0, 14 do
			local x = mover.x + mover.w / 2 + mover.dx * i / 14
			local y = mover.y + mover.h / 2 + mover.dy * i / 14
			disc(x, y, 0.8, "arrow", 6)
		end
		-- orange, so it is never taken for a still one
		local carriage = Kit.group({
			Name = "Mover",
			Position = place(mover.x, mover.y),
			Size = place(mover.w, mover.h),
			ZIndex = 9,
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
			{ Name = "Bumper", BackgroundTransparency = 1, ZIndex = 9, Parent = layer }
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

	local cup = disc(hole.cup.x, hole.cup.y, Holes.CUP, "cup", 10)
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
