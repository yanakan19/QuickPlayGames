--!strict
-- How Lane Dodger looks: the road, its verges, the cars and what blocks a lane.
-- Pieces of the play-road sheet (docs/art/icons/play-road.js) once it has an id,
-- and frames until then. The road keeps its colours in every theme.
local Kit = require(script.Parent.Parent.Ui.Kit)
local Pictures = require(script.Parent.Pictures)
local Theme = require(script.Parent.Parent.Ui.Theme)

local RoadArt = {}
local parkedCars = 0

RoadArt.ASPHALT = Color3.fromHex("43464E")
RoadArt.VERGE = 0.08 -- of the road's width, each side
RoadArt.KINDS = 4 -- barrier, cones, roadworks, parked car

local WHITE = Color3.fromHex("F2F3F5")
local BLACK = Color3.fromHex("14151A")
local GLASS = Color3.fromHex("22344A")
local ORANGE = Color3.fromHex("FF7A1A")
local AMBER = Color3.fromHex("FFC93C")
local RED = Color3.fromHex("E5342B")
local STONE = Color3.fromHex("C9CBD0")
local GRASS = Color3.fromHex("4E8B3C")
local LEAF = Color3.fromHex("2F6B2E")

-- A rectangle by its middle, as shares of its parent.
local function part(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	colour: Color3,
	z: number,
	round: number?,
	turn: number?
): Frame
	local frame = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundColor3 = colour,
		Rotation = turn or 0,
		ZIndex = z,
		Parent = parent,
	})
	if round and round > 0 then
		Kit.new("UICorner", { CornerRadius = UDim.new(round, 0), Parent = frame })
	end
	return frame
end

-- Dark at the sides and bright down the middle, so a flat shape looks rounded.
local function rounded(object: GuiObject)
	local side, mid = Color3.fromHex("8C8C8C"), Color3.new(1, 1, 1)
	Kit.new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, side),
			ColorSequenceKeypoint.new(0.35, mid),
			ColorSequenceKeypoint.new(0.65, mid),
			ColorSequenceKeypoint.new(1, side),
		}),
		Parent = object,
	})
end

-- A car from above, nose up, out of frames. `paint` colours the body.
local function drawCar(frame: Frame, paint: Color3 | Theme.Token, fade: number, z: number, stripes: boolean)
	local function add(x: number, y: number, w: number, h: number, c: Color3, over: number, round: number?)
		local made = part(frame, x, y, w, h, c, z + over, round)
		made.BackgroundTransparency = fade
		return made
	end
	local shadow = add(0.58, 0.54, 0.92, 0.98, BLACK, 0, 0.25)
	shadow.BackgroundTransparency = math.max(0.6, fade + 0.3)
	for _, x in { 0.1, 0.9 } do
		for _, y in { 0.22, 0.77 } do
			add(x, y, 0.2, 0.18, BLACK, 0, 0.3)
		end
	end
	local body = add(0.5, 0.5, 0.82, 0.96, if typeof(paint) == "Color3" then paint else WHITE, 1, 0.24)
	if typeof(paint) ~= "Color3" then
		Theme.bind(body, { BackgroundColor3 = paint })
	end
	rounded(body)
	if stripes then
		for _, x in { 0.41, 0.59 } do
			add(x, 0.5, 0.08, 0.92, WHITE, 2)
		end
	end
	for _, x in { 0.05, 0.95 } do
		add(x, 0.34, 0.1, 0.05, BLACK, 2, 0.4) -- mirrors
	end
	add(0.5, 0.34, 0.66, 0.15, GLASS, 3, 0.3) -- windscreen
	add(0.5, 0.54, 0.62, 0.3, BLACK, 3, 0.18)
	local roof = add(0.5, 0.54, 0.52, 0.25, if typeof(paint) == "Color3" then paint else WHITE, 4, 0.2)
	if typeof(paint) ~= "Color3" then
		Theme.bind(roof, { BackgroundColor3 = paint })
	end
	rounded(roof)
	add(0.5, 0.74, 0.58, 0.08, GLASS, 3, 0.3) -- rear window
	for _, x in { 0.24, 0.76 } do
		add(x, 0.045, 0.2, 0.035, Color3.fromHex("FFF6C9"), 4, 0.5) -- headlights
		add(x, 0.955, 0.2, 0.03, RED, 4, 0.5) -- tail lights
	end
end

local function holder(parent: Instance, name: string, w: number, h: number, z: number): Frame
	return Kit.group({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(w, h),
		ZIndex = z,
		Parent = parent,
	})
end

-- A player's car: "you" or "opp" paint, `fade` to see through it.
function RoadArt.car(parent: Instance, name: string, token: Theme.Token, fade: number, z: number): Frame
	local frame = holder(parent, name, 0.135, 0.18, z)
	if Pictures.has("play-road") then
		Pictures.new(if token == "you" then "roadCarYou" else "roadCarOpp", {
			ImageTransparency = fade,
			ZIndex = z,
			Parent = frame,
		})
	else
		drawCar(frame, token, fade, z, token == "you")
	end
	return frame
end

-- What blocks a lane, by kind.
function RoadArt.obstacle(parent: Instance, kind: number): Frame
	local parked = kind == 4
	local frame =
		holder(parent, "Barrier", if parked then 0.135 else 0.24, if parked then 0.135 else 0.075, 2)
	if Pictures.has("play-road") then
		if parked then
			-- smaller than a player's, silver or gold, so the two are not mistaken
			parkedCars += 1
			local name = if parkedCars % 2 == 0 then "roadParkedB" else "roadParkedA"
			Pictures.new(name, { ZIndex = 2, Parent = frame })
		else
			local name = ({ "roadBarrier", "roadCones", "roadWorks" })[kind]
			Pictures.new(name, { ScaleType = Enum.ScaleType.Stretch, ZIndex = 2, Parent = frame })
		end
		return frame
	end
	if parked then
		drawCar(frame, STONE, 0, 2, false)
		return frame
	end
	local shadow = part(frame, 0.53, 0.62, 1, 0.8, BLACK, 2, 0.2)
	shadow.BackgroundTransparency = 0.65
	if kind == 1 then -- a concrete barrier with a reflector at each end
		rounded(part(frame, 0.5, 0.52, 0.98, 0.7, STONE, 3, 0.15))
		part(frame, 0.5, 0.36, 0.94, 0.26, WHITE, 4, 0.3)
		for _, x in { 0.14, 0.5, 0.86 } do
			part(frame, x, 0.68, 0.14, 0.2, RED, 4, 0.2)
		end
	elseif kind == 2 then -- three cones
		for _, x in { 0.17, 0.5, 0.83 } do
			part(frame, x, 0.55, 0.3, 0.94, BLACK, 3, 0.15)
			rounded(part(frame, x, 0.5, 0.26, 0.82, ORANGE, 4, 0.5))
			part(frame, x, 0.5, 0.17, 0.54, WHITE, 5, 0.5)
			part(frame, x, 0.5, 0.09, 0.3, ORANGE, 6, 0.5)
		end
	else -- a roadworks board with its lamps
		part(frame, 0.5, 0.56, 0.96, 0.62, AMBER, 3, 0.15)
		for i = 1, 4 do
			part(frame, i * 0.21 - 0.02, 0.56, 0.07, 0.62, BLACK, 4, 0, 28)
		end
		for _, x in { 0.07, 0.93 } do
			part(frame, x, 0.2, 0.13, 0.4, RED, 5, 0.5)
			part(frame, x, 0.18, 0.06, 0.18, AMBER, 6, 0.5)
		end
	end
	return frame
end

-- Verges, edge lines and lane markings. Returns how to roll them by a distance in
-- road lengths.
function RoadArt.road(road: Frame, lanes: number): (number) -> ()
	local edge = RoadArt.VERGE
	local dashes: { Frame } = {}
	for i = 1, (lanes - 1) * 7 do
		dashes[i] = part(road, 0, 0, 0.014, 0.075, WHITE, 1)
	end
	local bushes: { Frame } = {}
	for side = 1, 2 do
		local x = if side == 1 then edge / 2 else 1 - edge / 2
		part(road, x, 0.5, edge, 1, GRASS, 1)
		-- the kerb and the solid line beside it
		local kerb = if side == 1 then edge else 1 - edge
		local inward = if side == 1 then 1 else -1
		part(road, kerb, 0.5, 0.016, 1, STONE, 1)
		part(road, kerb + inward * 0.028, 0.5, 0.012, 1, WHITE, 1)
	end
	for i = 1, 10 do
		local bush = holder(road, "Bush", edge * 0.85, edge * 0.85 * 0.75, 3)
		if Pictures.has("play-road") then
			Pictures.new("roadBush", { ZIndex = 3, Parent = bush })
		else
			part(bush, 0.56, 0.58, 0.9, 0.9, BLACK, 3, 0.5).BackgroundTransparency = 0.7
			part(bush, 0.48, 0.48, 0.9, 0.9, LEAF, 4, 0.5)
			part(bush, 0.38, 0.36, 0.4, 0.4, GRASS, 5, 0.5)
		end
		bushes[i] = bush
	end

	local function roll(distance: number)
		local scroll = distance % (1 / 6)
		for i, dash in dashes do
			local line = (i - 1) % (lanes - 1) + 1
			local n = (i - 1) // (lanes - 1)
			dash.Position = UDim2.fromScale(edge + (1 - 2 * edge) * line / lanes, (n - 0.5) / 6 + scroll)
		end
		for i, bush in bushes do
			local side = (i - 1) % 2
			local y = ((i - 1) // 2 * 0.27 + side * 0.13 + distance) % 1.35 - 0.1
			bush.Position = UDim2.fromScale(if side == 0 then edge * 0.45 else 1 - edge * 0.45, y)
		end
	end
	roll(0)
	return roll
end

return RoadArt
