--!strict
-- Snakes and Ladders: the board of a hundred squares, a die and a Roll button.
-- The die tumbles, the token hops square by square, then climbs or slides.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pictures = require(script.Parent.Pictures)
local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.SnakesAndLadders.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local SNAKES = { "2F9E5B", "8B5CF6", "D9772B", "2B8FBF", "C2477F" }
local WOOD = Color3.fromHex("B5793A")
local PIPS = {
	{ 5 },
	{ 1, 9 },
	{ 1, 5, 9 },
	{ 1, 3, 7, 9 },
	{ 1, 3, 5, 7, 9 },
	{ 1, 3, 4, 6, 7, 9 },
}

local View = {}

-- The middle of square n, as parts of the board. 0 is just off it, by square 1.
local function spot(n: number): Vector2
	if n <= 0 then
		return Vector2.new(0.05, 1.045)
	end
	local row, col = (n - 1) // 10, (n - 1) % 10
	if row % 2 == 1 then
		col = 9 - col
	end
	return Vector2.new((col + 0.5) / 10, 1 - (row + 0.5) / 10)
end

-- A point `t` of the way along the snake or ladder that starts at `from`.
local function along(from: number, to: number, t: number): Vector2
	local a, b = spot(from), spot(to)
	local at = a:Lerp(b, t)
	if Rules.SNAKES[from] then
		local d = (b - a).Unit
		at += Vector2.new(-d.Y, d.X) * math.sin(t * math.pi * 3) * 0.035
	end
	return at
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local me: number = ctx.seat
	local state: any = ctx.state
	local them: string = (ctx :: any).opponent or "Them"
	local active, alive, moving, sent = false, true, false, false
	local shown = table.clone(state.at)

	local root =
		maid:add(Kit.group({ Name = "SnakesAndLadders", ClipsDescendants = true, Parent = ctx.parent }))
	local board = Kit.new("Frame", { Name = "Table", Theme = { BackgroundColor3 = "card" }, Parent = root })
	Kit.outline(board)
	local side = 300
	local pictures = Pictures.has("play-snakes")
	if pictures then
		-- the squares, ladders and snakes are all painted on it
		Pictures.new("snakeBoard", { Name = "Art", Size = UDim2.fromScale(1, 1), Parent = board })
	end

	for n = 1, if pictures then 0 else 100 do
		local at = spot(n)
		local row, col = (n - 1) // 10, math.floor(at.X * 10)
		Kit.new("TextLabel", {
			Name = "Square" .. n,
			Position = UDim2.fromScale(at.X - 0.05, at.Y - 0.05),
			Size = UDim2.fromScale(0.1, 0.1),
			BorderSizePixel = 0,
			Text = tostring(n),
			BackgroundTransparency = 0,
			TextSize = 9,
			FontFace = Theme.Medium,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Theme = {
				BackgroundColor3 = if (row + col) % 2 == 0 then "well" else "card",
				TextColor3 = "quiet",
			},
			Parent = board,
		})
	end
	local paths = Kit.group({ Name = "Paths", Parent = board })

	local function bar(a: Vector2, b: Vector2, thick: number, colour: Color3, z: number)
		local d, mid = b - a, (a + b) / 2
		Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(mid.X, mid.Y),
			Size = UDim2.fromOffset(d.Magnitude + thick * 0.6, thick),
			Rotation = math.deg(math.atan2(d.Y, d.X)),
			BackgroundColor3 = colour,
			BorderSizePixel = 0,
			Corner = 1,
			ZIndex = z,
			Parent = paths,
		})
	end

	local function drawPaths()
		paths:ClearAllChildren()
		if pictures then
			return
		end
		local cell = side / 10
		for foot, top in Rules.LADDERS do
			local a, b = spot(foot) * side, spot(top) * side
			local d = (b - a).Unit
			local out = Vector2.new(-d.Y, d.X) * cell * 0.22
			local length = (b - a).Magnitude
			local rungs = math.max(2, math.floor(length / (cell * 0.55)))
			for i = 1, rungs do
				local at = a:Lerp(b, (i - 0.5) / rungs)
				bar(at - out, at + out, math.max(2, cell * 0.1), WOOD, 1)
			end
			bar(a - out, b - out, math.max(2, cell * 0.13), WOOD, 2)
			bar(a + out, b + out, math.max(2, cell * 0.13), WOOD, 2)
		end
		local heads = {}
		for head in Rules.SNAKES do
			table.insert(heads, head)
		end
		table.sort(heads)
		for index, head in heads do
			local tail = Rules.SNAKES[head]
			local colour = Color3.fromHex(SNAKES[(index - 1) % #SNAKES + 1])
			local parts = math.clamp(math.floor((spot(head) - spot(tail)).Magnitude * 36), 5, 18)
			local last = along(head, tail, 0) * side
			for i = 1, parts do
				local at = along(head, tail, i / parts) * side
				bar(last, at, math.max(3, cell * (0.34 - 0.22 * i / parts)), colour, 3)
				last = at
			end
			local at = spot(head) * side
			local face = Kit.new("Frame", {
				Name = "Snake" .. head,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(at.X, at.Y),
				Size = UDim2.fromOffset(cell * 0.56, cell * 0.56),
				BackgroundColor3 = colour,
				Corner = 1,
				ZIndex = 4,
				Parent = paths,
			})
			for _, x in { 0.3, 0.7 } do
				Kit.new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(x, 0.38),
					Size = UDim2.fromScale(0.22, 0.22),
					BackgroundColor3 = Color3.new(1, 1, 1),
					Corner = 1,
					ZIndex = 5,
					Parent = face,
				})
			end
		end
	end

	local tokens: { Frame } = {}
	for seat = 1, 2 do
		local token = Kit.new("Frame", {
			Name = "Token" .. seat,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Corner = 1,
			ZIndex = 8 + seat,
			Theme = { BackgroundColor3 = if seat == me then "you" else "opp" },
			Parent = board,
		})
		if pictures then
			token.BackgroundTransparency = 1
			Pictures.new(if seat == me then "snakeTokenYou" else "snakeTokenOpp", {
				Name = "Art",
				AnchorPoint = Vector2.new(0.5, 0.6),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1.6, 1.6),
				ZIndex = 8 + seat,
				Parent = token,
			})
		else
			Kit.new("UIStroke", { Thickness = 2, Theme = { Color = "card" }, Parent = token })
		end
		tokens[seat] = token
	end

	-- Where a resting token goes: side by side if they share a square.
	local function rest(seat: number): Vector2
		local at = spot(shown[seat])
		if shown[1] == shown[2] then
			at += Vector2.new(if seat == 1 then -0.022 else 0.022, 0)
		end
		return at
	end
	local function settle(tween: boolean)
		for seat, token in tokens do
			local at = rest(seat)
			local goal = UDim2.fromScale(at.X, at.Y)
			if tween then
				Motion.to(token, 0.2, { Position = goal })
			else
				token.Position = goal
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
	local dieArt: ImageLabel? = nil
	if pictures then
		die.BackgroundTransparency = 1
		local stroke = die:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke:Destroy()
		end
		dieArt = Pictures.new("die1", { Name = "Art", Size = UDim2.fromScale(1.1, 1.1), Parent = die })
	end
	local function face(value: number)
		if dieArt then
			Pictures.show(dieArt, "die" .. math.clamp(value, 1, 6))
			return
		end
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

	local function buttons()
		local can = active and state.turn == me and not sent and not moving
		rollButton.Active = can
		rollButton.BackgroundTransparency = if can then 0 else 0.7
		rollButton.TextTransparency = if can then 0 else 0.5
	end
	local function words()
		if state.winner then
			note.Text = if state.winner == me
				then "You reach 100!"
				elseif state.winner == 0 then "Level"
				else them .. " reaches 100"
		else
			note.Text = if state.turn == me then "Roll the die" else them .. " to roll"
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
	Keys.bind(maid, { Enum.KeyCode.Space, Enum.KeyCode.R }, function()
		roll()
	end)

	-- Every frame for `seconds`, with 0..1.
	local function animate(seconds: number, step: (number) -> ())
		local elapsed = 0
		while elapsed < seconds and alive do
			elapsed += task.wait()
			step(math.min(1, elapsed / seconds))
		end
	end

	local function show(event: Types.Event)
		local seat: number, value: number = event.seat :: number, event.die
		local token = tokens[seat]
		local who = if seat == me then "You roll " else them .. " rolls "
		note.Text = who
		Theme.bind(note, { TextColor3 = if seat == me then "you" else "opp" })
		Sound.play("tap", "dice")
		if Motion.reduced() then
			face(value)
			Motion.wait(0.1)
		else
			die.Rotation = 0
			Motion.to(die, Rules.DIE - 0.15, { Rotation = 360 }, Enum.EasingStyle.Cubic)
			local n = value
			for _ = 1, 6 do
				n = n % 6 + 1
				face(n)
				task.wait(0.08)
			end
			face(value)
			task.wait(Rules.DIE - 0.48)
		end
		if not alive then
			return
		end
		note.Text = who .. value
		local from: number, to: number, final: number = event.from, event.to, event.final
		if to == from then
			note.Text = who .. value .. ". Needs " .. (Rules.LAST - from) .. " exactly"
			Motion.shake(token)
			Motion.wait(0.4)
			return
		end
		if Motion.reduced() then
			shown[seat] = final
			settle(true)
			Motion.wait(0.1)
			return
		end
		for n = from + 1, to do
			local a, b = spot(n - 1), spot(n)
			animate(Rules.HOP, function(t)
				local at = a:Lerp(b, t)
				token.Position = UDim2.fromScale(at.X, at.Y - math.sin(t * math.pi) * 0.04)
			end)
			Sound.play("place", "wood")
		end
		if final ~= to then
			local up = final > to
			note.Text = who .. value .. (if up then ". Up the ladder!" else ". Down the snake!")
			Sound.play(if up == (seat == me) then "good" else "bad", if up then "ladder" else "snake")
			animate(Rules.SLIDE, function(t)
				local at = along(to :: number, final, t * t * (3 - 2 * t))
				token.Position = UDim2.fromScale(at.X, at.Y)
			end)
		end
		shown[seat] = final
		settle(true)
	end

	local function layout()
		local size = root.AbsoluteSize
		if size.X <= 0 then
			return
		end
		local BELOW = 64
		side = math.floor(math.min(size.X - 6, (size.Y - BELOW - 30) / 1.07, 620) / 10) * 10
		local top = math.max(2, (size.Y - math.floor(side * 1.07) - 82) // 2)
		board.Position = UDim2.fromOffset((size.X - side) // 2, top)
		board.Size = UDim2.fromOffset(side, side)
		local token = math.floor(side * 0.062)
		for _, each in tokens do
			each.Size = UDim2.fromOffset(token, token)
		end
		for _, child in board:GetChildren() do
			if child:IsA("TextLabel") then
				child.TextSize = math.max(8, side // 36)
			end
		end
		local y = top + math.floor(side * 1.07) + 2
		note.Position = UDim2.fromOffset(0, y)
		note.Size = UDim2.new(1, 0, 0, 20)
		local width = math.min(side, 340)
		below.Position = UDim2.fromOffset((size.X - width) // 2, y + 24)
		below.Size = UDim2.fromOffset(width, 56)
		die.AnchorPoint = Vector2.new(0.5, 0.5)
		die.Position = UDim2.fromOffset(28, 28)
		die.Size = UDim2.fromOffset(52, 52)
		rollButton.Position = UDim2.fromOffset(68, 0)
		rollButton.Size = UDim2.new(1, -68, 0, 56)
		drawPaths()
		settle(false)
	end
	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()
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
					show(event)
					Motion.wait(0.15)
				end
				if not alive then
					return
				end
			end
			moving, sent = false, false
			shown = table.clone(state.at)
			settle(true)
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
