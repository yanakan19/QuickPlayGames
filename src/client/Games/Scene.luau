--!strict
-- The painted place behind a match, in the manner of the Cup Pong room, and the
-- framed board a game is played on. Plain frames laid out by scale, drawn once and
-- never moved, so it costs nothing while playing. The colours are the place's own,
-- the same in both themes; anything with words on it keeps the theme's colours.
local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)

local Scene = {}

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

local function part(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	colour: Color3,
	props: Kit.Props?
): Frame
	local all: Kit.Props = {
		Name = name,
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundColor3 = colour,
		Parent = parent,
	}
	for key, value in props or {} do
		all[key] = value
	end
	return Kit.new("Frame", all)
end

-- Top to bottom, one colour into another.
local function fade(frame: Frame, top: string, bottom: string)
	frame.BackgroundColor3 = WHITE
	Kit.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(hex(top), hex(bottom)),
		Parent = frame,
	})
end

-- A round thing of a fixed size, its middle at a share of the parent.
local function round(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	colour: Color3
): Frame
	return Kit.new("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = colour,
		Corner = 1,
		Parent = parent,
	})
end

-- A striped wall, wood panelling and a boarded floor.
local function wall(root: Frame, base: string, stripe: string)
	part(root, "Wall", 0, 0, 1, 0.62, hex(base))
	for i = 0, 8 do
		part(root, "Stripe", (i + 0.4) / 9, 0, 0.014, 0.62, hex(stripe))
	end
	part(root, "Dado", 0, 0.5, 1, 0.14, hex("7C4A2A"))
	for i = 1, 11 do
		part(root, "Groove", i / 12, 0.5, 0.005, 0.14, hex("55301A"))
	end
	part(root, "Rail", 0, 0.492, 1, 0.012, hex("4A2717"))
	part(root, "Floor", 0, 0.64, 1, 0.36, hex("D9A866"))
	part(root, "Skirting", 0, 0.636, 1, 0.012, hex("4A2717"))
	local y = 0.68
	for i = 1, 5 do
		part(root, "Seam", 0, y, 1, 0.004, hex("B07F42"))
		y += 0.035 + i * 0.012
	end
end

-- A table top seen from above: planks, darker towards the edges.
local function planks(root: Frame, base: string, seam: string)
	part(root, "Top", 0, 0, 1, 1, hex(base))
	for i = 1, 6 do
		part(root, "Plank", i / 7, 0, 0.005, 1, hex(seam))
		part(root, "Knot", (i - 0.6) / 7, (i * 0.37) % 1, 0.05, 0.006, hex(seam), { Corner = 1 })
	end
	local shade = part(root, "Shade", 0, 0, 1, 1, BLACK)
	Kit.new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.7),
			NumberSequenceKeypoint.new(0.3, 1),
			NumberSequenceKeypoint.new(0.7, 1),
			NumberSequenceKeypoint.new(1, 0.65),
		}),
		Parent = shade,
	})
end

-- Day outdoors: sky, a sun, clouds and two hills.
local function sky(root: Frame)
	fade(part(root, "Sky", 0, 0, 1, 1, WHITE), "6DB6F2", "D6F0FF")
	round(root, "Sun", 0.86, 0.13, 46, 46, hex("FFE27A"))
	for i, at in { { 0.16, 0.16 }, { 0.68, 0.27 }, { 0.3, 0.72 } } do
		local size = 22 + i * 4
		round(root, "Cloud", at[1], at[2], size * 3, size, WHITE)
		round(root, "Puff", at[1], at[2] - 0.012, size * 1.5, size * 1.4, WHITE)
	end
	for i, colour in { "5BAE5F", "3F9150" } do
		part(
			root,
			"Hill",
			if i == 1 then -0.3 else 0.35,
			0.82 + i * 0.03,
			1.1,
			0.4,
			hex(colour),
			{ Corner = 1 }
		)
	end
	part(root, "Grass", 0, 0.93, 1, 0.07, hex("347F45"))
end

local function night(root: Frame)
	fade(part(root, "Sky", 0, 0, 1, 1, WHITE), "171044", "3B2A7A")
	for i = 1, 24 do
		local x, y = (i * 0.618) % 1, (i * 0.379) % 0.86
		local size = 2 + i % 3
		round(root, "Star", x, y, size, size, hex("FFF3C4"))
	end
	round(root, "Moon", 0.84, 0.12, 40, 40, hex("F4EFD8"))
	round(root, "Crater", 0.855, 0.11, 10, 10, hex("D9D2B4"))
	part(root, "Ground", 0, 0.92, 1, 0.08, hex("120C33"))
	for i = 0, 7 do
		local h = 0.04 + (i % 3) * 0.025
		part(root, "Tower", i / 8 + 0.01, 0.92 - h, 0.09, h, hex("120C33"))
	end
end

local function sea(root: Frame)
	fade(part(root, "Water", 0, 0, 1, 1, WHITE), "3E9BD0", "14507E")
	for i = 1, 22 do
		part(root, "Wave", (i * 0.618) % 0.9, i / 23, 0.08, 0.005, hex("8FD0F0"), { Corner = 1 })
	end
end

-- A classroom: a painted wall, framed charts and a chalk ledge.
local function school(root: Frame)
	part(root, "Wall", 0, 0, 1, 0.66, hex("3F7D78"))
	for i, at in { 0.04, 0.72 } do
		local frame = part(root, "Chart", at, 0.06 + i * 0.02, 0.24, 0.13, hex("F4EBD2"), { Corner = 4 })
		Kit.new("UIStroke", { Thickness = 4, Color = hex("7C4A2A"), Parent = frame })
		for line = 1, 3 do
			part(frame, "Ink", 0.14, line * 0.22, 0.72 - line * 0.1, 0.07, hex("3B3355"), { Corner = 1 })
		end
	end
	part(root, "Ledge", 0, 0.66, 1, 0.018, hex("9A6235"))
	part(root, "Panelling", 0, 0.678, 1, 0.322, hex("6B3F24"))
	for i = 1, 9 do
		part(root, "Groove", i / 10, 0.678, 0.006, 0.322, hex("4A2717"))
	end
end

export type Place = "warm" | "cool" | "green" | "wood" | "dark" | "sky" | "night" | "sea" | "school"

local PLACES: { [string]: (Frame) -> () } = {
	warm = function(root)
		wall(root, "A9604C", "C07A60")
	end,
	cool = function(root)
		wall(root, "4E6E96", "5F80A8")
	end,
	green = function(root)
		wall(root, "3E7A5E", "4C8C6E")
	end,
	wood = function(root)
		planks(root, "B57B46", "8F5A30")
	end,
	dark = function(root)
		planks(root, "5C3824", "3E2415")
	end,
	sky = sky,
	night = night,
	sea = sea,
	school = school,
}

export type Rim = "wood" | "felt" | "paper" | "metal" | "slate" | "none"

-- The rim's colour and the line along its inner edge.
local RIMS: { [string]: { string } } = {
	wood = { "8A5330", "D9A866" },
	felt = { "2F7D55", "1F5A3C" },
	paper = { "EFE3C6", "C9B58C" },
	metal = { "66728C", "AEB9CF" },
	slate = { "39424F", "8A5330" },
}

-- Each game's place, and the rim of its board. "none": the game paints its own
-- table or room to the edge and has no loose words.
local GAMES: { [string]: { string } } = {
	FourInARow = { "warm", "wood" },
	FiveInARow = { "green", "wood" },
	TicTacToe = { "wood", "slate" },
	UltimateTicTacToe = { "wood", "slate" },
	DotsAndBoxes = { "dark", "paper" },
	Filler = { "cool", "wood" },
	SeaBattle = { "sea", "metal" },
	Chess = { "dark", "wood" },
	Checkers = { "dark", "wood" },
	Reversi = { "cool", "felt" },
	Mancala = { "warm", "none" },
	MemoryMatch = { "wood", "felt" },
	TwentyOne = { "green", "felt" },
	CrazyEights = { "green", "felt" },
	GoFish = { "cool", "felt" },
	SnakesAndLadders = { "wood", "wood" },
	Ludo = { "wood", "wood" },
	PenaltyShootout = { "sky", "wood" },
	MiniGolf = { "sky", "wood" },
	Pool = { "dark", "wood" },
	Shuffleboard = { "warm", "wood" },
	AirHockey = { "night", "metal" },
	Basketball = { "sky", "wood" },
	Bowling = { "cool", "wood" },
	CupPong = { "warm", "none" },
	CupPongAim = { "warm", "none" },
	TableTennis = { "warm", "none" },
	Darts = { "green", "wood" },
	Archery = { "sky", "wood" },
	TankDuel = { "night", "metal" },
	Knockout = { "sea", "metal" },
	StackUp = { "sky", "wood" },
	BlockTower = { "cool", "wood" },
	ReactionDuel = { "night", "metal" },
	TowerClimb = { "sky", "wood" },
	StopTheClock = { "warm", "wood" },
	BrickBreaker = { "night", "metal" },
	LaneDodger = { "sky", "metal" },
	BumbleDash = { "sky", "wood" },
	FruitSlicer = { "wood", "wood" },
	WordGuess = { "dark", "paper" },
	WordHunt = { "dark", "wood" },
	Anagrams = { "wood", "paper" },
	WordBits = { "dark", "wood" },
	WordCross = { "cool", "paper" },
	WordRescue = { "sky", "paper" },
	Hangman = { "sky", "paper" },
	WordChain = { "wood", "paper" },
	Backwords = { "green", "paper" },
	NameThemAll = { "warm", "paper" },
	MathBattle = { "school", "slate" },
	Flags = { "school", "wood" },
	CountryShapes = { "school", "paper" },
	Capitals = { "school", "paper" },
	MapPin = { "cool", "wood" },
	HigherLower = { "school", "wood" },
	EmojiRiddles = { "warm", "wood" },
	MysteryAnimal = { "sky", "wood" },
	ElementSymbols = { "school", "metal" },
	OddOneOut = { "cool", "wood" },
	Game2048 = { "warm", "wood" },
	ColourConnect = { "dark", "metal" },
	ColourSort = { "cool", "wood" },
	Sudoku = { "wood", "paper" },
	Minesweeper = { "sky", "wood" },
}

-- How far the board reaches past what the game has drawn.
Scene.MARGIN = 14

-- Paint the game's place over the whole of `parent`, behind everything else.
function Scene.backdrop(parent: Instance, gameId: string): Frame
	local root = Kit.new("Frame", {
		Name = "Backdrop",
		-- past the safe area too, under Roblox's own buttons
		Position = UDim2.fromOffset(0, -96),
		Size = UDim2.new(1, 0, 1, 136),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 0,
		Parent = parent,
	})
	local spec = GAMES[gameId]
	local paint = PLACES[if spec then spec[1] else "warm"]
	paint(root)
	return root
end

-- The board behind a game: a shadow, a rim of its material and a surface in the
-- theme's own colour. Nil for a game that paints its own. Size it to what
-- the game has drawn and MARGIN.
function Scene.board(parent: Instance, gameId: string): Frame?
	local spec = GAMES[gameId]
	local rim = RIMS[if spec then spec[2] else "wood"]
	if not rim then
		return nil
	end
	local root = Kit.group({ Name = "Table", Parent = parent })
	part(root, "Shadow", 0, 0, 1, 1, BLACK, {
		Position = UDim2.fromOffset(0, 5),
		BackgroundTransparency = 0.65,
		Corner = Theme.Corner.card + 4,
	})
	local edge = part(root, "Rim", 0, 0, 1, 1, hex(rim[1]), { Corner = Theme.Corner.card + 4 })
	local surface = Kit.new("Frame", {
		Name = "Surface",
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 1, -12),
		Corner = Theme.Corner.card,
		Theme = { BackgroundColor3 = "bg" },
		Parent = edge,
	})
	Kit.new("UIStroke", { Thickness = 2, Color = hex(rim[2]), Parent = surface })
	return root
end

-- A wooden chess or draughts square, the same in both themes.
function Scene.square(light: boolean): Color3
	return hex(if light then "E8C894" else "9C6A42")
end

-- A green felt cell, and the dark wood or felt showing between cells.
Scene.felt = hex("2F8A5C")
Scene.feltGap = hex("1F5A3C")

-- Make a flat button or tile look like a solid piece: a darker lip along its foot
-- and light along its top. Both are drawn under whatever is written on it.
function Scene.solid(piece: GuiObject, corner: number?)
	local radius = corner or Theme.Corner.key
	Kit.new("Frame", {
		Name = "Lip",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 5),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.78,
		Corner = math.min(radius, 5),
		Parent = piece,
	})
	Kit.new("Frame", {
		Name = "Gloss",
		Position = UDim2.fromOffset(4, 2),
		Size = UDim2.new(1, -8, 0, 3),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.55,
		Corner = 1,
		Parent = piece,
	})
end

return Scene
