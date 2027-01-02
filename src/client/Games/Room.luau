--!strict
-- The room behind a picture game, as in Cup Pong: a striped wall, wood panelling
-- and a plank floor, or a felt table with a wooden rim. Plain frames laid out by
-- scale, so it costs little and follows whatever size it is given. The colours
-- are the room's own, the same in both themes.
local Kit = require(script.Parent.Parent.Ui.Kit)

local Room = {}

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

Room.wood = hex("4A2717")

local function part(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	colour: Color3,
	z: number
): Frame
	return Kit.new("Frame", {
		Name = name,
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundColor3 = colour,
		ZIndex = z,
		Parent = parent,
	})
end

local function group(parent: Instance, name: string): Frame
	return Kit.new("Frame", {
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 0,
		Parent = parent,
	})
end

-- `floorAt` is the share of the height where the floor starts. `cool` paints the
-- wall blue, so that wooden things stand out against it.
function Room.wall(parent: Instance, floorAt: number, cool: boolean?): Frame
	local room = group(parent, "Room")
	part(room, "Wall", 0, 0, 1, floorAt, hex(if cool then "4E6E96" else "A9604C"), 0)
	local stripe = hex(if cool then "5F80A8" else "C07A60")
	for i = 0, 6 do
		part(room, "Stripe", (i + 0.4) / 7, 0, 0.018, floorAt, stripe, 0)
	end
	local dado = floorAt * 0.74
	part(room, "Dado", 0, dado, 1, floorAt - dado, hex("7C4A2A"), 1)
	for i = 1, 11 do
		part(room, "Groove", i / 12, dado, 0.006, floorAt - dado, hex("55301A"), 1)
	end
	part(room, "Rail", 0, dado - 0.008, 1, 0.016, Room.wood, 2)
	part(room, "Floor", 0, floorAt, 1, 1 - floorAt, hex("D9A866"), 1)
	part(room, "Skirting", 0, floorAt - 0.008, 1, 0.016, Room.wood, 2)
	for i = 1, 3 do
		part(room, "Seam", 0, floorAt + (1 - floorAt) * i / 4, 1, 0.004, hex("B07F42"), 2)
	end
	return room
end

-- A green table seen from above, filling its parent.
function Room.felt(parent: Instance, corner: number): Frame
	local rim = Kit.new("Frame", {
		Name = "TableRim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = hex("7C4A2A"),
		Corner = corner,
		ZIndex = 0,
		Parent = parent,
	})
	Kit.new("Frame", {
		Name = "Felt",
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 1, -12),
		BackgroundColor3 = hex("2F7D55"),
		Corner = corner - 5,
		ZIndex = 0,
		Parent = rim,
	})
	return rim
end

return Room
