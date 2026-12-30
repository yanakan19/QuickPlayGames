--!strict
-- A grid of cards. Faces are only known once the server shows them, so a tap just
-- presses the card and it turns over when the flip comes back.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.MemoryMatch.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local View = {}

local TURN = 0.09 -- half a flip
local READ = 1.05 -- how long two cards that differ stay up

-- Cards look the same in both themes, like real ones, so the symbols keep their
-- colours and contrast.
local FACE = Color3.fromHex("FFF9EC")
local BACK_TOP, BACK_BOTTOM = Color3.fromHex("7652DC"), Color3.fromHex("4C30A4")
local RIM = Color3.fromHex("241640")

local RED = Color3.fromHex("DC3B30")
local ORANGE = Color3.fromHex("EC7410")
local YELLOW = Color3.fromHex("D69A00")
local GREEN = Color3.fromHex("17924A")
local TEAL = Color3.fromHex("078C99")
local BLUE = Color3.fromHex("2866D8")
local PURPLE = Color3.fromHex("7C3FD0")
local PINK = Color3.fromHex("D93684")
local BROWN = Color3.fromHex("8A5630")
local NAVY = Color3.fromHex("2B2470")

-- Symbols are drawn on a 100 x 100 square from discs, blocks and round-ended bars.
local function block(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	corner: number?,
	rotation: number?
): Frame
	local frame = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x / 100, y / 100),
		Size = UDim2.fromScale(w / 100, h / 100),
		Rotation = rotation or 0,
		BackgroundColor3 = color,
		Parent = parent,
	})
	if corner then
		Kit.new("UICorner", { CornerRadius = UDim.new(corner, 0), Parent = frame })
	end
	return frame
end

local function dot(parent: Instance, x: number, y: number, d: number, color: Color3)
	block(parent, x, y, d, d, color, 0.5)
end

local function bar(
	parent: Instance,
	x1: number,
	y1: number,
	x2: number,
	y2: number,
	thick: number,
	color: Color3
)
	local dx, dy = x2 - x1, y2 - y1
	local length = math.sqrt(dx * dx + dy * dy) + thick
	block(parent, (x1 + x2) / 2, (y1 + y2) / 2, length, thick, color, 0.5, math.deg(math.atan2(dy, dx)))
end

local function path(parent: Instance, points: { { number } }, thick: number, color: Color3)
	for i = 1, #points - 1 do
		bar(parent, points[i][1], points[i][2], points[i + 1][1], points[i + 1][2], thick, color)
	end
end

local SYMBOLS: { (Frame) -> () } = {
	function(root) -- sun
		dot(root, 50, 50, 40, ORANGE)
		for i = 0, 7 do
			local c, s = math.cos(i * math.pi / 4), math.sin(i * math.pi / 4)
			bar(root, 50 + c * 30, 50 + s * 30, 50 + c * 39, 50 + s * 39, 10, ORANGE)
		end
	end,
	function(root) -- ring
		dot(root, 50, 50, 80, BLUE)
		dot(root, 50, 50, 44, FACE)
	end,
	function(root) -- square
		block(root, 50, 50, 66, 66, GREEN, 0.14)
	end,
	function(root) -- triangle
		path(root, { { 50, 18 }, { 84, 78 }, { 16, 78 }, { 50, 18 } }, 14, TEAL)
	end,
	function(root) -- star
		local points = {}
		for i = 0, 5 do
			local angle = -math.pi / 2 + i * math.pi * 4 / 5
			table.insert(points, { 50 + math.cos(angle) * 40, 53 + math.sin(angle) * 40 })
		end
		path(root, points, 10, YELLOW)
	end,
	function(root) -- plus
		block(root, 50, 50, 78, 28, RED, 0.2)
		block(root, 50, 50, 28, 78, RED, 0.2)
	end,
	function(root) -- heart
		block(root, 50, 52, 42, 42, PINK, nil, 45)
		dot(root, 35.2, 37.2, 42, PINK)
		dot(root, 64.8, 37.2, 42, PINK)
	end,
	function(root) -- moon
		dot(root, 48, 50, 76, NAVY)
		dot(root, 66, 39, 62, FACE)
	end,
	function(root) -- lightning
		path(root, { { 62, 14 }, { 34, 53 }, { 66, 47 }, { 38, 86 } }, 14, YELLOW)
	end,
	function(root) -- arrow
		path(root, { { 50, 82 }, { 50, 20 } }, 15, TEAL)
		path(root, { { 23, 46 }, { 50, 19 }, { 77, 46 } }, 15, TEAL)
	end,
	function(root) -- three dots
		dot(root, 50, 29, 36, BROWN)
		dot(root, 29, 68, 36, BROWN)
		dot(root, 71, 68, 36, BROWN)
	end,
	function(root) -- stripes
		for _, y in { 27, 50, 73 } do
			block(root, 50, y, 72, 15, BLUE, 0.5)
		end
	end,
	function(root) -- diamond
		block(root, 50, 50, 54, 54, RED, 0.08, 45)
	end,
	function(root) -- flower
		for i = 0, 5 do
			local angle = i * math.pi / 3
			dot(root, 50 + math.cos(angle) * 25, 50 + math.sin(angle) * 25, 30, PURPLE)
		end
		dot(root, 50, 50, 30, YELLOW)
	end,
	function(root) -- drop
		block(root, 50, 40, 27, 27, BLUE, nil, 45)
		dot(root, 50, 59, 54, BLUE)
	end,
	function(root) -- house
		block(root, 50, 65, 50, 40, BROWN)
		path(root, { { 16, 49 }, { 50, 19 }, { 84, 49 } }, 14, RED)
		block(root, 50, 73, 15, 24, FACE)
	end,
	function(root) -- key
		dot(root, 30, 50, 44, NAVY)
		dot(root, 30, 50, 18, FACE)
		path(root, { { 46, 50 }, { 84, 50 } }, 13, NAVY)
		path(root, { { 70, 50 }, { 70, 68 } }, 11, NAVY)
		path(root, { { 84, 50 }, { 84, 68 } }, 11, NAVY)
	end,
	function(root) -- fish
		block(root, 73, 50, 30, 30, ORANGE, nil, 45)
		block(root, 43, 50, 62, 44, ORANGE, 0.5)
		dot(root, 28, 45, 11, FACE)
		dot(root, 28, 45, 5, NAVY)
	end,
}

type Card = {
	button: TextButton,
	body: Frame,
	face: Frame,
	back: Frame,
	rim: UIStroke,
	badge: Frame?,
	symbol: number, -- drawn on the face, 0 before it has been seen
	up: boolean,
}

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local current = ctx.state
	local mine = false
	local pending = false -- a tap on its way
	local showing = false -- two cards that differ are still up
	local count: number = ctx.state.pairs * 2
	local columns: number = Rules.COLUMNS[ctx.state.pairs]
	local rows = count // columns

	local root = maid:add(Kit.group({
		Name = "MemoryMatch",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = ctx.parent,
	}, { Kit.new("UIAspectRatioConstraint", { AspectRatio = columns / rows }) }))

	local cards: { Card } = {}

	local function canPlay(): boolean
		return mine and not pending and not showing and not current.done and current.turn == ctx.seat
	end

	-- A spot on a card that has been won; theirs is a diamond with colour-blind symbols.
	local function claim(card: Card, seat: number)
		local yours = seat == ctx.seat
		local token: Theme.Token = if yours then "you" else "opp"
		Theme.bind(card.rim, { Color = token })
		card.rim.Thickness = 3
		if card.badge then
			return
		end
		local plain = yours or ctx.colourBlind ~= true
		local badge = Kit.new("Frame", {
			Name = "Badge",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.83, 0.83),
			Size = UDim2.fromScale(0.2, 0.2),
			Rotation = if plain then 0 else 45,
			Theme = { BackgroundColor3 = token },
			ZIndex = 3,
			Parent = card.face,
		})
		if plain then
			Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = badge })
		end
		card.badge = badge
	end

	local function unclaim(card: Card)
		card.rim.Color = RIM
		card.rim.Thickness = 2
		if card.badge then
			card.badge:Destroy()
			card.badge = nil
		end
	end

	local function paint(card: Card, symbol: number)
		if card.symbol == symbol then
			return
		end
		local old = card.face:FindFirstChild("Symbol")
		if old then
			old:Destroy()
		end
		local holder = Kit.group({
			Name = "Symbol",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.74, 0.74),
			Parent = card.face,
		})
		SYMBOLS[symbol](holder)
		card.symbol = symbol
	end

	local function face(card: Card, up: boolean)
		card.face.Visible = up
		card.back.Visible = not up
	end

	-- Turns a card to show `symbol`, or face down for 0.
	local function turn(card: Card, symbol: number, animate: boolean)
		local up = symbol ~= 0
		if up then
			paint(card, symbol)
		end
		card.button:SetAttribute("Symbol", symbol)
		if card.up == up then
			return
		end
		card.up = up
		if not animate or Motion.reduced() then
			card.body.Size = UDim2.fromScale(1, 1)
			face(card, up)
			return
		end
		Motion.to(
			card.body,
			TURN,
			{ Size = UDim2.fromScale(0, 1) },
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.In
		)
		task.delay(TURN, function()
			if card.body.Parent and card.up == up then
				face(card, up)
				Motion.to(card.body, TURN, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Sine)
			end
		end)
	end

	local function tap(cell: number)
		if not canPlay() or cards[cell].up then
			return
		end
		pending = true
		Motion.pulse(cards[cell].body, 1, 0.92)
		Sound.play("place", "cardFlip")
		ctx.act({ cell = cell })
	end

	-- A hair of space between cards, as a fraction of one card.
	local inset = 0.05
	for cell = 1, count do
		local column, row = (cell - 1) % columns, (cell - 1) // columns
		local button: TextButton = Kit.new("TextButton", {
			Name = "Card" .. cell,
			Position = UDim2.fromScale(column / columns, row / rows),
			Size = UDim2.fromScale(1 / columns, 1 / rows),
			BackgroundTransparency = 1,
			Parent = root,
		})
		local body = Kit.group({
			Name = "Body",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Parent = button,
		})
		local function side(name: string, color: Color3): (Frame, UIStroke)
			local frame = Kit.new("Frame", {
				Name = name,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1 - inset * 2, 1 - inset * 2),
				BackgroundColor3 = color,
				Corner = 8,
				Parent = body,
			})
			return frame, Kit.new("UIStroke", { Thickness = 2, Color = RIM, Parent = frame })
		end
		local front, rim = side("Face", FACE)
		local back = side("Back", Color3.new(1, 1, 1))
		Kit.new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(BACK_TOP, BACK_BOTTOM),
			Parent = back,
		})
		local motif = block(back, 50, 50, 30, 30, FACE, 0.12, 45)
		motif.BackgroundTransparency = 0.7
		front.Visible = false
		cards[cell] =
			{ button = button, body = body, face = front, back = back, rim = rim, symbol = 0, up = false }
		button.Activated:Connect(function()
			tap(cell)
		end)
	end

	local function redraw(state: any)
		showing = false
		for cell, card in cards do
			unclaim(card)
			turn(card, state.cards[cell], false)
			if state.owner[cell] ~= 0 then
				claim(card, state.owner[cell])
			end
		end
	end

	redraw(ctx.state)

	local function update(state: any, events: { Types.Event })
		current = state
		for _, event in events do
			if event.kind == "resync" then
				pending = false
				redraw(state)
			elseif event.kind == "flip" then
				if event.seat == ctx.seat then
					pending = false
				end
				turn(cards[event.cell], event.symbol, true)
				Motion.wait(TURN * 2)
			elseif event.kind == "pair" then
				for _, cell in event.cells do
					claim(cards[cell], event.seat :: number)
					Motion.pulse(cards[cell].body, 1, 1.1)
				end
				Sound.play(if event.seat == ctx.seat then "good" else "bad")
				Motion.wait(0.35)
			elseif event.kind == "miss" then
				showing = true
				-- Reading time, with less movement too.
				task.wait(READ)
				if not root.Parent then
					return
				end
				for _, cell in event.cells do
					turn(cards[cell], 0, true)
				end
				Motion.wait(TURN * 2)
				showing = false
			end
		end
	end

	return {
		update = update,
		setTurn = function(value: boolean)
			mine = value
		end,
		destroy = function()
			maid:clean()
		end,
	}
end

return View
