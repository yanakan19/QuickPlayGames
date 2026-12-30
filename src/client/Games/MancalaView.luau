--!strict
-- A wooden board held upright. Your six pits run down the left, your store is at
-- the bottom, theirs run up the right and their store is at the top, so stones go
-- counter-clockwise. Everything here counts places from your side (1..6 your
-- pits, 7 your store), whichever seat you are.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Pictures = require(script.Parent.Pictures)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.Mancala.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local View = {}

-- wood, glass and slate keep their own colours in both themes
local WOOD = Color3.fromRGB(222, 198, 150)
local WOOD_EDGE = Color3.fromRGB(140, 108, 68)
local HOLLOW = Color3.fromRGB(196, 165, 114)
local INK = Color3.fromRGB(84, 62, 34)
local SLATE = Color3.fromRGB(96, 108, 116)
local CHALK = Color3.fromRGB(246, 248, 250)
local GLASS = { Color3.fromRGB(58, 108, 205), Color3.fromRGB(52, 57, 68), Color3.fromRGB(192, 197, 206) }
local ROOM, STORE_ROOM = 15, 36 -- stones drawn; the count says the rest

type Place = {
	frame: Frame,
	stroke: UIStroke,
	count: TextLabel,
	stones: { GuiObject },
}

local function isStore(i: number): boolean
	return i % 7 == 0
end

-- Where stone `n` of a place lies, in fractions of it: a heap that grows outwards.
local function spotOf(i: number, n: number): UDim2
	if isStore(i) then
		local x, y = (n * 0.618 + i * 0.13) % 1, (n * 0.755 + 0.4) % 1
		return UDim2.fromScale(0.5 + (x - 0.5) * 0.66, 0.5 + (y - 0.5) * 0.44)
	end
	local turn, out = n * 2.4 + i, 0.095 * math.sqrt(n - 0.4)
	return UDim2.fromScale(0.5 + math.cos(turn) * out, 0.5 + math.sin(turn) * out)
end

-- One glass pebble and the shadow under it.
local function pebble(kind: number, props: { [string]: any }): GuiObject
	if Pictures.has("mancala-bits") then
		return Pictures.new("pebble" .. kind, props)
	end
	local parent = props.Parent
	props.Parent = nil
	props.BackgroundTransparency = 1
	local holder = Kit.new("Frame", props) :: Frame
	local function disc(x: number, y: number, w: number, h: number, colour: Color3, see: number): Frame
		return Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(w, h),
			BackgroundColor3 = colour,
			BackgroundTransparency = see,
			Corner = 1,
			ZIndex = props.ZIndex or 1,
			Parent = holder,
		}) :: Frame
	end
	disc(0.56, 0.6, 0.82, 0.8, Color3.fromRGB(60, 40, 16), 0.55)
	local body = disc(0.47, 0.46, 0.82, 0.78, Color3.new(1, 1, 1), 0)
	Kit.new("UIGradient", {
		Rotation = 60,
		Color = ColorSequence.new(
			GLASS[kind]:Lerp(Color3.new(1, 1, 1), 0.3),
			GLASS[kind]:Lerp(Color3.new(), 0.45)
		),
		Parent = body,
	})
	disc(0.34, 0.3, 0.22, 0.14, Color3.new(1, 1, 1), 0.25)
	holder.Parent = parent
	return holder
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local current: any = ctx.state
	local mine = false
	local busy = false -- an update is being shown
	local animating = false
	local predicted: number? = nil -- pit of my move, shown before the server confirms it
	local generation = 0 -- a redraw makes running animations give up
	local shown: { number } = {}
	local moved = false

	local hover: number? = nil
	local press: InputObject? = nil
	local aim: number? = nil

	-- The other side's numbering is half a turn away.
	local function place(i: number): number
		return if ctx.seat == 1 then i else (i + 6) % 14 + 1
	end
	local function fromMySide(pits: { number }): { number }
		local out = table.create(14, 0)
		for i = 1, 14 do
			out[place(i)] = pits[i]
		end
		return out
	end

	local root = maid:add(Kit.group({ Name = "Mancala", Parent = ctx.parent }))
	Kit.new("Frame", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = SLATE,
		Corner = 16,
		ZIndex = 0,
		Parent = root,
	})

	local shadow = Kit.new("Frame", {
		Name = "BoardShadow",
		BackgroundColor3 = Color3.new(),
		BackgroundTransparency = 0.7,
		Corner = 14,
		Parent = root,
	}) :: Frame
	local board: GuiObject
	if Pictures.has("mancala-board") then
		board = Pictures.new("mancalaBoard", { Name = "Board", Parent = root })
	else
		board = Kit.new("Frame", {
			Name = "Board",
			BackgroundColor3 = Color3.new(1, 1, 1),
			Corner = 12,
			Parent = root,
		}) :: Frame
		Kit.new("UIGradient", {
			Rotation = 25,
			Color = ColorSequence.new(WOOD:Lerp(Color3.new(1, 1, 1), 0.25), WOOD:Lerp(WOOD_EDGE, 0.3)),
			Parent = board,
		})
		Kit.new("UIStroke", { Thickness = 2, Color = WOOD_EDGE, Parent = board })
	end

	local places: { Place } = {}
	for i = 1, 14 do
		local store = isStore(i)
		local ours = i <= 7
		local frame: Frame = Kit.new("Frame", {
			Name = "Place" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Corner = 1,
			Parent = root,
		})
		if Pictures.has("mancala-bits") then
			frame.BackgroundTransparency = 1
			Pictures.new(if store then "mancalaStore" else "mancalaPit", { Name = "Hollow", Parent = frame })
		else
			-- carved: shaded under the top lip, lit on the far side
			Kit.new("UIGradient", {
				Rotation = 65,
				Color = ColorSequence.new(HOLLOW:Lerp(INK, 0.4), HOLLOW:Lerp(Color3.new(1, 1, 1), 0.35)),
				Parent = frame,
			})
		end
		local stroke: UIStroke = Kit.new("UIStroke", {
			Thickness = 3,
			Transparency = 1,
			Theme = { Color = "you" },
			Parent = frame,
		})
		local count: TextLabel = Kit.text("0", 16, {
			Name = "Count",
			FontFace = Theme.Title,
			TextXAlignment = Enum.TextXAlignment.Center,
			AnchorPoint = Vector2.new(if ours then 1 else 0, 0.5),
			Theme = {},
			TextColor3 = INK,
			ZIndex = 3,
			Parent = frame,
		})
		if store then
			-- A badge at the store's end, in its owner's colour.
			count.AnchorPoint = Vector2.new(if ours then 0 else 1, 0.5)
			count.Position = UDim2.new(if ours then 0 else 1, 0, 0.5, 0)
			count.BackgroundTransparency = 0
			Theme.bind(count, { BackgroundColor3 = if ours then "you" else "opp", TextColor3 = "onColor" })
			Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = count })
		else
			count.Position = UDim2.new(if ours then 0 else 1, if ours then -1 else 1, 0.5, 0)
			count.TextXAlignment = if ours then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		end
		places[i] = { frame = frame, stroke = stroke, count = count, stones = {} }
	end

	-- Who has which side, beside it. Theirs is a diamond, so colour is not the only sign.
	local function chip(ours: boolean): Frame
		local frame: Frame = Kit.new("Frame", {
			Name = if ours then "YouChip" else "ThemChip",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(62, 24),
			Corner = 1,
			Theme = { BackgroundColor3 = if ours then "you" else "opp" },
			Parent = root,
		})
		-- a circle for you and a diamond for them, with colour-blind symbols
		Kit.new("Frame", {
			Visible = ctx.colourBlind == true,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(8, 8),
			Rotation = if ours then 0 else 45,
			Corner = if ours then 1 else nil,
			Theme = { BackgroundColor3 = "onColor" },
			Parent = frame,
		})
		Kit.text(if ours then "You" else "Them", 13, {
			Position = UDim2.fromOffset(21, 0),
			Size = UDim2.new(1, -23, 1, 0),
			FontFace = Theme.Title,
			Theme = { TextColor3 = "onColor" },
			Parent = frame,
		})
		return frame
	end
	local youChip, themChip = chip(true), chip(false)

	local stoneSize, storeStone = 16, 16

	-- Stones are made as they are first needed and then kept.
	local function stoneAt(i: number, n: number): GuiObject
		local spot = places[i]
		local stone = spot.stones[n]
		if stone then
			return stone
		end
		local px = if isStore(i) then storeStone else stoneSize
		local kind = (n * 5 + i) % 7
		stone = pebble(if kind < 3 then 1 elseif kind < 6 then 2 else 3, {
			Name = "Stone",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = spotOf(i, n),
			Size = UDim2.fromOffset(px, px),
			Visible = false,
			ZIndex = 2,
			Parent = spot.frame,
		})
		spot.stones[n] = stone
		return stone
	end

	-- A `dropped` stone arrives from the hand, over the middle, and settles in place.
	local function fill(i: number, dropped: boolean?)
		local spot = places[i]
		local n = shown[i]
		local room = if isStore(i) then STORE_ROOM else ROOM
		for k = 1, math.min(n, room) do
			local stone = stoneAt(i, k)
			if dropped and (k == n or not stone.Visible) then
				stone.Position = UDim2.fromScale(0.5, 0.5)
				Motion.to(stone, 0.22, { Position = spotOf(i, k) })
			end
			stone.Visible = true
		end
		for k = n + 1, #spot.stones do
			spot.stones[k].Visible = false
		end
		spot.count.Text = tostring(n)
	end

	local function fillAll()
		for i = 1, 14 do
			fill(i)
		end
	end

	local note: TextLabel = Kit.text("", 14, {
		Name = "Note",
		FontFace = Theme.Title,
		AnchorPoint = Vector2.new(0.5, 0.5),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		Theme = {},
		TextColor3 = CHALK,
		ZIndex = 4,
		Parent = root,
	})

	local function ring(name: string): Frame
		local frame = Kit.group({
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 3,
			Visible = false,
			Parent = root,
		}, {
			Kit.new("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Kit.new("UIStroke", { Thickness = 4, Theme = { Color = "accent" } }),
		})
		return frame
	end
	local target, source = ring("Hint"), ring("Source")

	local function showRing(frame: Frame, i: number?)
		frame.Visible = i ~= nil
		if i then
			frame.Position = places[i].frame.Position
			frame.Size = places[i].frame.Size + UDim2.fromOffset(4, 4)
		end
	end

	-- The stones being carried, with how many are left.
	local hand: Frame = Kit.group({
		Name = "Hand",
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 5,
		Visible = false,
		Parent = root,
	})
	local held: { GuiObject } = {}
	for k, offset in { { 0.3, 0.4 }, { 0.62, 0.34 }, { 0.48, 0.62 }, { 0.72, 0.62 }, { 0.3, 0.68 } } do
		held[k] = pebble((k - 1) % 3 + 1, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(offset[1], offset[2]),
			Size = UDim2.fromScale(0.45, 0.45),
			ZIndex = 5,
			Parent = hand,
		})
	end
	local carried: TextLabel = Kit.text("", 14, {
		FontFace = Theme.Title,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.95, 0.1),
		Size = UDim2.fromOffset(22, 20),
		BackgroundTransparency = 0,
		ZIndex = 6,
		Theme = { BackgroundColor3 = "ink", TextColor3 = "onInk" },
		Parent = hand,
	})
	Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = carried })
	local function carry(count: number)
		carried.Text = tostring(count)
		for k, stone in held do
			stone.Visible = k <= count
		end
	end

	-- Layout: the pits take at least a fingertip each, the stores what is left.
	local left, width, top, pitch = 0, 0, 0, 44
	local function centre(i: number): UDim2
		return places[i].frame.Position
	end

	local function arrange()
		local w, h = root.AbsoluteSize.X, root.AbsoluteSize.Y
		if w <= 0 or h <= 0 then
			return
		end
		width = math.floor(math.max(132, math.min(w - 148, h * 0.44)))
		left = math.floor((w - width) / 2)
		pitch = math.max(44, math.floor(h * 0.122))
		local store = math.floor((h - 6 * pitch - 12) / 2)
		if store < 24 then
			store = 24
			pitch = math.floor((h - 60) / 6)
		end
		local tall = 2 * store + 6 * pitch + 12
		local y0 = math.floor((h - tall) / 2)
		top = y0 + 6 + store
		local across = math.floor(math.min(pitch - 3, width * 0.4 - 4))
		stoneSize = math.floor(across * 0.42)
		storeStone = math.floor(math.min(stoneSize, store * 0.6))

		board.Position, board.Size = UDim2.fromOffset(left, y0), UDim2.fromOffset(width, tall)
		shadow.Position, shadow.Size = UDim2.fromOffset(left + 6, y0 + 7), UDim2.fromOffset(width, tall)
		local text = math.clamp(across // 3, 14, 24)
		for i, spot in places do
			local ours = i <= 7
			if isStore(i) then
				local y = if ours then top + 6 * pitch + store / 2 else y0 + 6 + store / 2
				spot.frame.Position = UDim2.fromOffset(w / 2, y)
				spot.frame.Size = UDim2.fromOffset(math.floor(width * 0.84), store - 2)
				local badge = math.clamp(store - 8, 18, 30)
				spot.count.Size = UDim2.fromOffset(badge + 6, badge)
			else
				local row = if ours then i else 14 - i
				local x = left + width * (if ours then 0.3 else 0.7)
				spot.frame.Position = UDim2.fromOffset(x, top + (row - 0.5) * pitch)
				spot.frame.Size = UDim2.fromOffset(across, across)
				spot.count.Size = UDim2.fromOffset(math.floor(width * 0.3 - across / 2) - 1, text + 4)
			end
			spot.count.TextSize = text
			local px = if isStore(i) then storeStone else stoneSize
			for _, stone in spot.stones do
				stone.Size = UDim2.fromOffset(px, px)
			end
		end
		hand.Size = UDim2.fromOffset(across, across)

		youChip.Position = UDim2.fromOffset(left / 2, top + 4.5 * pitch)
		themChip.Position = UDim2.fromOffset(w - left / 2, top + 1.5 * pitch)
		note.Position = UDim2.fromOffset(w - left / 2, top + 4 * pitch)
		note.Size = UDim2.fromOffset(left - 10, 110)
		for pit = 1, 6 do
			local button = root:FindFirstChild("Pit" .. pit) :: GuiObject?
			if button then
				button.Position = UDim2.fromOffset(left, top + (pit - 1) * pitch)
				button.Size = UDim2.fromOffset(width // 2, pitch)
			end
		end
	end

	local function canPlay(): boolean
		return mine
			and not busy
			and not animating
			and not predicted
			and not current.done
			and current.turn == ctx.seat
	end

	-- Where the last stone of the pit under the finger would land.
	local function refresh()
		local pit: number? = if press then aim else hover
		if not canPlay() or (pit and shown[pit] == 0) then
			pit = nil
		end
		for i = 1, 6 do
			places[i].stroke.Transparency = if canPlay() and shown[i] > 0 then 0 else 1
		end
		if not pit then
			showRing(target, nil)
			if not animating and not busy then
				note.Text = if canPlay() and not moved then "Tap one of your pits" else ""
			end
			return
		end
		local move = Rules.sow(table.clone(shown), 1, pit)
		local last = move.path[#move.path]
		showRing(target, last)
		note.Text = if move.again
			then "Ends in your store: go again"
			elseif move.captured then `Captures {move.captured.count} stones`
			elseif move.over then "Ends the game"
			else "Last stone lands here"
	end

	-- `move` must already be counted from my side.
	local function animate(move: any)
		local own = generation
		local function stale(): boolean
			return own ~= generation
		end
		animating, moved = true, true
		local ours = move.from <= 7
		showRing(target, nil)
		showRing(source, move.from)
		note.Text = ""
		local total = #move.path
		local step = Rules.stepTime(total)
		local still = Motion.reduced()
		shown[move.from] = 0
		fill(move.from)
		if not still then
			hand.Position = centre(move.from)
			hand.Visible = true
			carry(total)
		end
		for k, i in move.path do
			if not still then
				Motion.to(hand, step * 0.8, { Position = centre(i) }, Enum.EasingStyle.Sine)
				task.wait(step)
				if stale() then
					return
				end
				carry(total - k)
				Sound.play("place", "stone")
			end
			shown[i] += 1
			fill(i, not still)
		end
		hand.Visible = false
		if still then
			Sound.play("place", "stone")
			showRing(target, move.path[total])
			-- Nothing travels, but there is the same time to take it in.
			task.wait(total * step)
			if stale() then
				return
			end
		end

		local captured = move.captured
		if captured then
			local store = if ours then 7 else 14
			note.Text = if ours then `You captured {captured.count}` else `They captured {captured.count}`
			showRing(source, captured.opposite)
			showRing(target, captured.pit)
			task.wait(0.3)
			if stale() then
				return
			end
			shown[captured.pit], shown[captured.opposite] = 0, 0
			fill(captured.pit)
			fill(captured.opposite)
			if not still then
				hand.Position = centre(captured.opposite)
				hand.Visible = true
				carry(captured.count)
				Motion.to(hand, 0.25, { Position = centre(store) }, Enum.EasingStyle.Sine)
				task.wait(0.28)
				if stale() then
					return
				end
				hand.Visible = false
			end
			shown[store] += captured.count
			fill(store, not still)
			Sound.play(if ours then "good" else "bad")
		elseif move.again then
			note.Text = if ours then "Go again!" else "They go again"
		end
		showRing(target, nil)

		if #move.swept > 0 then
			task.wait(0.3)
			if stale() then
				return
			end
			note.Text = "A row is empty: the rest are collected"
			for _, sweep in move.swept do
				-- `seat` here is already mine (1) or theirs (2).
				local store = sweep.seat * 7
				for _, i in sweep.pits do
					shown[i] = 0
					fill(i)
				end
				shown[store] += sweep.count
				fill(store)
				Motion.pulse(places[store].frame, 1, 1.06)
			end
			task.wait(0.5)
			if stale() then
				return
			end
		end
		-- Their starting pit stays marked, to show what they did.
		showRing(source, if ours then nil else move.from)
		animating = false
	end

	local function localMove(move: Rules.Move): any
		local path = {}
		for k, i in move.path do
			path[k] = place(i)
		end
		local swept = {}
		for k, sweep in move.swept do
			local pits = {}
			for n, i in sweep.pits do
				pits[n] = place(i)
			end
			swept[k] = {
				seat = if sweep.seat == ctx.seat then 1 else 2,
				pits = pits,
				count = sweep.count,
			}
		end
		local captured = move.captured
		return {
			from = place(move.from),
			path = path,
			again = move.again,
			captured = if captured
				then {
					pit = place(captured.pit),
					opposite = place(captured.opposite),
					count = captured.count,
				}
				else nil,
			swept = swept,
		}
	end

	local function redraw(state: any)
		generation += 1
		animating = false
		predicted = nil
		hand.Visible = false
		shown = fromMySide(state.pits)
		fillAll()
		showRing(target, nil)
		local last = if state.last ~= 0 then place(state.last) else nil
		showRing(source, if last and last > 7 then last else nil)
		moved = state.last ~= 0
	end

	local function play(pit: number)
		if not canPlay() or shown[pit] == 0 then
			return
		end
		local move = Rules.sow(table.clone(shown), 1, pit)
		predicted = pit
		animating = true
		hover = nil
		task.spawn(animate, move) -- shown at once; the server confirms
		ctx.act({ pit = pit })
		refresh()
	end

	local function pitAt(position: Vector3): number?
		local x = position.X - root.AbsolutePosition.X - left
		local row = math.floor((position.Y - root.AbsolutePosition.Y - top) / pitch) + 1
		-- Letting go away from your column cancels.
		if x < -30 or x >= width / 2 or row < 1 or row > 6 then
			return nil
		end
		return row
	end

	local function pressed(input: InputObject): boolean
		local held = press
		if not held then
			return false
		end
		if held.UserInputType == Enum.UserInputType.Touch then
			return input == held
		end
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.MouseMovement
	end

	for pit = 1, 6 do
		local button: TextButton = Kit.new("TextButton", {
			Name = "Pit" .. pit,
			BackgroundTransparency = 1,
			ZIndex = 6,
			Parent = root,
		})
		local function over(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseMovement then
				hover = pit
				refresh()
			end
		end
		button.InputBegan:Connect(function(input: InputObject)
			over(input)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
				press, aim = input, pit
				refresh()
			end
		end)
		button.InputChanged:Connect(over)
		button.MouseLeave:Connect(function()
			if hover == pit then
				hover = nil
				refresh()
			end
		end)
	end

	maid:add(UserInputService.InputChanged:Connect(function(input: InputObject)
		if pressed(input) then
			aim = pitAt(input.Position)
			refresh()
		end
	end))
	maid:add(UserInputService.InputEnded:Connect(function(input: InputObject)
		if not pressed(input) then
			return
		end
		local pit = pitAt(input.Position)
		press, aim = nil, nil
		if pit then
			play(pit)
		end
		refresh()
	end))

	arrange()
	redraw(ctx.state)
	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		arrange()
		showRing(source, nil)
		showRing(target, nil)
	end))

	local function update(state: any, events: { Types.Event })
		current = state
		busy = true
		for _, event in events do
			if event.kind == "resync" then
				redraw(state)
			elseif event.kind == "move" then
				local move = localMove(event.move)
				if event.seat == ctx.seat and predicted and move.from == predicted then
					while animating do
						task.wait()
					end
					predicted = nil
				else
					if predicted then
						-- Another pit was played for me: start from the truth.
						generation += 1
						predicted = nil
						hand.Visible = false
						shown[move.from] = #move.path
					end
					animate(move)
				end
			end
		end
		if not animating then
			shown = fromMySide(state.pits)
			fillAll()
		end
		busy = false
		refresh()
	end

	return {
		update = update,
		setTurn = function(value: boolean)
			mine = value
			refresh()
		end,
		destroy = function()
			generation += 1
			maid:clean()
		end,
	}
end

return require(script.Parent.RoundRestart)(View)
