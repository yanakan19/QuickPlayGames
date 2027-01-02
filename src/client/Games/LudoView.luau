--!strict
-- Ludo: the cross-shaped board, your yard always bottom left, a die and a Roll
-- button. Tokens hop square by square; one caught flies back to its yard. When
-- there is a choice the tokens that can move are ringed: tap one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.Ludo.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local GRID = 15
local DARK = Color3.fromHex("2A1B45")
local CREAM = Color3.fromHex("FFF9EC")
local STAR = Color3.fromHex("C9BCA0")
-- yours, theirs, and the two yards nobody uses
local MINE = { Color3.fromHex("3E86F0"), Color3.fromHex("1B4C9E"), Color3.fromHex("BBD6FF") }
local THEIRS = { Color3.fromHex("E8503F"), Color3.fromHex("98231A"), Color3.fromHex("FFC5BD") }
local SPARE = { Color3.fromHex("E8D9B5"), Color3.fromHex("BBA879"), Color3.fromHex("F6EDD6") }
local PIPS = {
	{ 5 },
	{ 1, 9 },
	{ 1, 5, 9 },
	{ 1, 3, 7, 9 },
	{ 1, 3, 5, 7, 9 },
	{ 1, 3, 4, 6, 7, 9 },
}

-- The track, column and row from the top left, from seat 1's first square on.
local TRACK: { { number } } = {}
do
	local x, y = 6, 13
	table.insert(TRACK, { x, y })
	-- runs of {steps, across, down}
	for _, run in
		{
			{ 4, 0, -1 },
			{ 1, -1, -1 },
			{ 5, -1, 0 },
			{ 2, 0, -1 },
			{ 5, 1, 0 },
			{ 1, 1, -1 },
			{ 5, 0, -1 },
			{ 2, 1, 0 },
			{ 5, 0, 1 },
			{ 1, 1, 1 },
			{ 5, 1, 0 },
			{ 2, 0, 1 },
			{ 5, -1, 0 },
			{ 1, -1, 1 },
			{ 5, 0, 1 },
			{ 2, -1, 0 },
		}
	do
		for _ = 1, run[1] do
			x, y = x + run[2], y + run[3]
			table.insert(TRACK, { x, y })
		end
	end
end

-- The corners of the yards: seat 1 bottom left, seat 2 top right.
local YARDS = { { 0, 9 }, { 9, 0 } }
local NESTS = { { 1.9, 1.9 }, { 4.1, 1.9 }, { 1.9, 4.1 }, { 4.1, 4.1 } }

local View = {}
View.TRACK = TRACK

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local me: number = ctx.seat
	local state: any = ctx.state
	local them: string = (ctx :: any).opponent or "Them"
	local active, alive, moving, sent = false, true, false, false
	local shown = { table.clone(state.at[1]), table.clone(state.at[2]) }

	local root = maid:add(Kit.group({ Name = "Ludo", ClipsDescendants = true, Parent = ctx.parent }))
	local board = Kit.new("Frame", {
		Name = "Table",
		BackgroundColor3 = CREAM,
		BorderSizePixel = 0,
		Corner = 8,
		Parent = root,
	})
	Kit.new("UIStroke", { Thickness = 4, Color = Color3.fromHex("8E5328"), Parent = board })

	-- The board is turned half way for seat 2.
	local function turned(x: number, y: number): (number, number)
		if me == 2 then
			return GRID - x, GRID - y
		end
		return x, y
	end
	-- A box by its corner in squares.
	local function box(x: number, y: number, w: number, h: number, colour: Color3, z: number): Frame
		local cx, cy = turned(x + w / 2, y + h / 2)
		return Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(cx / GRID, cy / GRID),
			Size = UDim2.fromScale(w / GRID, h / GRID),
			BackgroundColor3 = colour,
			BorderSizePixel = 0,
			ZIndex = z,
			Parent = board,
		})
	end
	local function round(frame: Frame, share: number)
		Kit.new("UICorner", { CornerRadius = UDim.new(share, 0), Parent = frame })
	end
	local function tile(x: number, y: number, colour: Color3): Frame
		local made = box(x + 0.04, y + 0.04, 0.92, 0.92, colour, 2)
		round(made, 0.18)
		Kit.new("UIStroke", { Thickness = 1, Color = DARK, Transparency = 0.6, Parent = made })
		return made
	end

	local function colours(seat: number): { Color3 }
		return if seat == me then MINE else THEIRS
	end

	-- The four yards.
	for _, yard in { { 0, 9, 1 }, { 9, 0, 2 }, { 0, 0, 0 }, { 9, 9, 0 } } do
		local paint = if yard[3] == 0 then SPARE else colours(yard[3])
		local outer = box(yard[1] + 0.15, yard[2] + 0.15, 5.7, 5.7, paint[1], 1)
		round(outer, 0.12)
		Kit.new("UIGradient", {
			Rotation = 60,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 200)),
			Parent = outer,
		})
		Kit.new("UIStroke", { Thickness = 2, Color = paint[2], Parent = outer })
		round(box(yard[1] + 0.9, yard[2] + 0.9, 4.2, 4.2, CREAM, 2), 0.14)
		for _, nest in NESTS do
			local ring = box(yard[1] + nest[1] - 0.7, yard[2] + nest[2] - 0.7, 1.4, 1.4, paint[3], 3)
			round(ring, 0.5)
			Kit.new("UIStroke", { Thickness = 2, Color = paint[2], Parent = ring })
		end
	end

	-- The track, the home runs and the middle.
	for i, at in TRACK do
		local square = i - 1
		local colour = Color3.new(1, 1, 1)
		for seat = 1, 2 do
			if square == Rules.START[seat] then
				colour = colours(seat)[1]
			end
		end
		local made = tile(at[1], at[2], colour)
		made.Name = "Square" .. square
		if Rules.SAFE[square] and colour == Color3.new(1, 1, 1) then
			for turn = 0, 1 do
				local cx, cy = at[1] + 0.5, at[2] + 0.5
				local arm = box(cx - 0.24, cy - 0.24, 0.48, 0.48, STAR, 3)
				arm.Rotation = turn * 45
			end
		end
	end
	for k = 1, 5 do
		tile(7, 14 - k, colours(1)[3])
		tile(7, k, colours(2)[3])
		tile(k, 7, SPARE[3])
		tile(14 - k, 7, SPARE[3])
	end
	local middle = box(6.05, 6.05, 2.9, 2.9, CREAM, 2)
	round(middle, 0.2)
	Kit.new("UIStroke", { Thickness = 2, Color = DARK, Transparency = 0.4, Parent = middle })
	for seat = 1, 2 do
		local y = if seat == 1 then 7.75 else 6.2
		round(box(6.7, y, 1.6, 1.05, colours(seat)[1], 3), 0.4)
	end

	-- Where the middle of a token at `progress` is, in squares.
	local function place(seat: number, token: number, progress: number): Vector2
		local x, y
		if progress == 0 then
			x, y = YARDS[seat][1] + NESTS[token][1], YARDS[seat][2] + NESTS[token][2]
		elseif progress <= 51 then
			local at = TRACK[(Rules.square(seat, progress) :: number) + 1]
			x, y = at[1] + 0.5, at[2] + 0.5
		elseif progress < Rules.HOME then
			local k = progress - 51
			x, y = 7.5, if seat == 1 then 14.5 - k else 0.5 + k
		else
			x, y = 6.65 + 0.57 * (token - 1), if seat == 1 then 8.25 else 6.75
		end
		return Vector2.new(turned(x, y))
	end

	-- A glossy pawn: shadow, base, head.
	local tokens: { { TextButton } } = { {}, {} }
	local rings: { Frame } = {}
	local chosen: (token: number) -> ()
	for seat = 1, 2 do
		local paint = colours(seat)
		for n = 1, 4 do
			local token = Kit.new("TextButton", {
				Name = `Token{seat}_{n}`,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromScale(1.05 / GRID, 1.05 / GRID),
				BackgroundTransparency = 1,
				Text = "",
				ZIndex = 8,
				Parent = board,
			})
			local function disc(x: number, y: number, size: number, colour: Color3, z: number): Frame
				local made = Kit.new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(x, y),
					Size = UDim2.fromScale(size, size),
					BackgroundColor3 = colour,
					Corner = 1,
					ZIndex = z,
					Parent = token,
				})
				return made
			end
			disc(0.56, 0.62, 0.82, Color3.new(), 8).BackgroundTransparency = 0.65
			local base = disc(0.5, 0.52, 0.82, paint[1], 9)
			Kit.new("UIStroke", { Thickness = 1.5, Color = DARK, Parent = base })
			local head = disc(0.5, 0.42, 0.52, paint[1], 10)
			Kit.new("UIStroke", { Thickness = 1.5, Color = paint[2], Parent = head })
			disc(0.42, 0.33, 0.18, Color3.new(1, 1, 1), 11).BackgroundTransparency = 0.2
			-- colour-blind: theirs carries a dot in the middle
			if seat ~= me and ctx.colourBlind == true then
				disc(0.5, 0.46, 0.2, DARK, 11)
			end
			local ring = disc(0.5, 0.5, 1.12, Color3.new(1, 1, 1), 7)
			ring.BackgroundTransparency = 1
			ring.Name = "Ring"
			Kit.new("UIStroke", { Thickness = 3, Theme = { Color = "accent" }, Parent = ring })
			ring.Visible = false
			if seat == me then
				rings[n] = ring
				maid:add(token.Activated:Connect(function()
					chosen(n)
				end))
			end
			tokens[seat][n] = token
		end
	end

	-- Tokens sharing a square stand a little apart.
	local function rest(seat: number, n: number): Vector2
		local at = place(seat, n, shown[seat][n])
		local progress = shown[seat][n]
		if progress == 0 or progress == Rules.HOME then
			return at
		end
		local mates, index = 0, 0
		for other = 1, 2 do
			for i = 1, 4 do
				if (place(other, i, shown[other][i]) - at).Magnitude < 0.1 then
					mates += 1
					if other == seat and i == n then
						index = mates
					end
				end
			end
		end
		if mates > 1 then
			at += Vector2.new((index - (mates + 1) / 2) * math.min(0.34, 0.9 / mates), 0)
		end
		return at
	end
	local function goTo(object: GuiObject, at: Vector2)
		object.Position = UDim2.fromScale(at.X / GRID, at.Y / GRID)
	end
	local function settle()
		for seat = 1, 2 do
			for n = 1, 4 do
				goTo(tokens[seat][n], rest(seat, n))
			end
		end
	end

	local below = Kit.group({ Name = "Controls", Parent = root })
	local die = Kit.new(
		"Frame",
		{ Name = "Die", Corner = 12, BackgroundColor3 = Color3.fromHex("FFFDF6"), Parent = below }
	)
	Kit.outline(die)
	local pips: { Frame } = {}
	for i = 1, 9 do
		pips[i] = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.23 + 0.27 * ((i - 1) % 3), 0.23 + 0.27 * ((i - 1) // 3)),
			Size = UDim2.fromScale(0.18, 0.18),
			BackgroundColor3 = Color3.fromHex("241640"),
			Corner = 1,
			Visible = false,
			Parent = die,
		})
	end
	local function face(value: number)
		local on = PIPS[value] or {}
		for i, pip in pips do
			pip.Visible = table.find(on, i) ~= nil
		end
	end
	local roll: () -> ()
	local rollButton = Kit.button("Roll", "main", function()
		roll()
	end, { Name = "Roll", Parent = below })
	local note = Kit.text("", 16, {
		Name = "Status",
		FontFace = Theme.Title,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = root,
	})

	local function mayAct(): boolean
		return active and not state.winner and state.turn == me and not sent and not moving
	end
	local function buttons()
		local can = mayAct() and not state.moving
		rollButton.Active = can
		rollButton.BackgroundTransparency = if can then 0 else 0.7
		rollButton.TextTransparency = if can then 0 else 0.5
		for n, ring in rings do
			ring.Visible = mayAct() and state.moving and Rules.target(state.at[me][n], state.die) ~= nil
			tokens[me][n].ZIndex = if ring.Visible then 9 else 8
		end
	end
	local function words()
		if state.winner then
			note.Text = if state.winner == me
				then "All four are home!"
				elseif state.winner == 0 then "Level"
				else them .. " gets all four home"
		elseif state.turn == me then
			note.Text = if state.moving then "Tap a ringed token" else "Roll the die"
		else
			note.Text = them .. "'s turn"
		end
		Theme.bind(note, { TextColor3 = if state.turn == me then "you" else "text" })
	end

	function roll()
		if not rollButton.Active then
			return
		end
		sent = true
		buttons()
		Sound.play("tap")
		ctx.act({ roll = true })
	end
	function chosen(n: number)
		if not mayAct() or not state.moving or not Rules.target(state.at[me][n], state.die) then
			return
		end
		sent = true
		buttons()
		Sound.play("tap")
		ctx.act({ token = n })
	end
	Keys.bind(maid, { Enum.KeyCode.Space, Enum.KeyCode.R }, function()
		roll()
	end)
	Keys.bind(
		maid,
		{ Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four },
		function(key)
			local order = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }
			chosen(table.find(order, key) :: number)
		end
	)

	-- Every frame for `seconds`, with 0..1.
	local function animate(seconds: number, step: (number) -> ())
		local elapsed = 0
		while elapsed < seconds and alive do
			elapsed += task.wait()
			step(math.min(1, elapsed / seconds))
		end
	end

	local function showRoll(event: Types.Event)
		local value: number = event.die
		local who = if event.seat == me then "You roll " else them .. " rolls "
		note.Text = who
		Theme.bind(note, { TextColor3 = if event.seat == me then "you" else "opp" })
		Sound.play("tap", "dice")
		if not Motion.reduced() then
			die.Rotation = 0
			Motion.to(die, Rules.DIE - 0.15, { Rotation = 360 }, Enum.EasingStyle.Cubic)
			local n = value
			for _ = 1, 5 do
				n = n % 6 + 1
				face(n)
				task.wait(0.08)
			end
			task.wait(Rules.DIE - 0.4)
		end
		if not alive then
			return
		end
		face(value)
		note.Text = who .. value .. (if event.stuck then ". No move" else "")
		if event.stuck then
			Motion.wait(0.6)
		end
	end

	local function showMove(event: Types.Event)
		local seat: number, n: number = event.seat :: number, event.token
		local from: number, to: number = event.from, event.to
		local token = tokens[seat][n]
		if not Motion.reduced() then
			local first = if from == 0 then to else from + 1
			local last = place(seat, n, from)
			for progress = first, to do
				local nextAt = place(seat, n, progress)
				local a = last
				animate(Rules.HOP, function(t)
					goTo(token, a:Lerp(nextAt, t) + Vector2.new(0, -math.sin(t * math.pi) * 0.45))
				end)
				last = nextAt
				Sound.play("place", "plastic")
				if not alive then
					return
				end
			end
		end
		shown[seat][n] = to
		local other = 3 - seat
		if #event.captured > 0 then
			Sound.play(if seat == me then "good" else "bad")
			local starts = {}
			for _, i in event.captured do
				starts[i] = place(other, i, shown[other][i])
				shown[other][i] = 0
			end
			if not Motion.reduced() then
				animate(Rules.BACK, function(t)
					for i, a in starts do
						local at = a:Lerp(place(other, i, 0), t)
						goTo(tokens[other][i], at + Vector2.new(0, -math.sin(t * math.pi) * 2))
					end
				end)
			end
		elseif to == Rules.HOME then
			Sound.play("good")
		end
		if alive then
			settle()
		end
	end

	local function layout()
		local size = root.AbsoluteSize
		if size.X <= 0 then
			return
		end
		local side = math.floor(math.min(size.X - 10, size.Y - 100, 620))
		local top = math.max(5, (size.Y - side - 86) // 2)
		board.Position = UDim2.fromOffset((size.X - side) // 2, top)
		board.Size = UDim2.fromOffset(side, side)
		local y = top + side + 8
		note.Position = UDim2.fromOffset(0, y)
		note.Size = UDim2.new(1, 0, 0, 20)
		local width = math.min(side, 340)
		below.Position = UDim2.fromOffset((size.X - width) // 2, y + 24)
		below.Size = UDim2.fromOffset(width, 52)
		die.AnchorPoint = Vector2.new(0.5, 0.5)
		die.Position = UDim2.fromOffset(28, 26)
		die.Size = UDim2.fromOffset(48, 48)
		rollButton.Position = UDim2.fromOffset(68, 0)
		rollButton.Size = UDim2.new(1, -68, 0, 52)
	end
	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()
	settle()
	face(if state.die > 0 then state.die else 1)
	words()
	buttons()

	return {
		update = function(newState: any, events: { Types.Event })
			state = newState
			moving = true
			buttons()
			for _, event in events do
				if event.kind == "roll" then
					showRoll(event)
				elseif event.kind == "move" then
					showMove(event)
				end
				if not alive then
					return
				end
			end
			moving, sent = false, false
			shown = { table.clone(state.at[1]), table.clone(state.at[2]) }
			settle()
			words()
			buttons()
		end,
		setTurn = function(value: boolean)
			active = value
			buttons()
		end,
		busy = function(): boolean
			return moving
		end,
		destroy = function()
			alive = false
			maid:clean()
		end,
	}
end

return View
