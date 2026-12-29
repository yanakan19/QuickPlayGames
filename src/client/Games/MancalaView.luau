--!strict
-- Your six pits run along the bottom, theirs along the top, the two stores lie
-- between. Stones go counter-clockwise: right along your row, into your store,
-- left along theirs. Everything here counts places from your side (1..6 your
-- pits, 7 your store), whichever seat you are.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.Mancala.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local View = {}

local PIT_WIDTH, PIT_HEIGHT = 0.15, 0.33
local STORE_WIDTH, STORE_HEIGHT = 0.485, 0.19
local STONE: { Theme.Token } = { "brand", "good", "near" }

type Place = {
	frame: Frame,
	stroke: UIStroke,
	count: TextLabel,
	stones: { Frame },
}

local function isStore(i: number): boolean
	return i % 7 == 0
end

-- The middle of a place, in fractions of the board.
local function centre(i: number): (number, number)
	if i == 7 then
		return 0.75, 0.475
	elseif i == 14 then
		return 0.25, 0.475
	elseif i < 7 then
		return (i - 0.5) / 6, 1 - PIT_HEIGHT / 2
	end
	return (13.5 - i) / 6, PIT_HEIGHT / 2
end

local function at(i: number): UDim2
	return UDim2.fromScale(centre(i))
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

	local root = maid:add(Kit.group({
		Name = "Mancala",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = ctx.parent,
	}, { Kit.new("UIAspectRatioConstraint", { AspectRatio = 1 }) }))

	local places: { Place } = {}
	for i = 1, 14 do
		local store = isStore(i)
		local ours = i <= 7
		local frame: Frame = Kit.new("Frame", {
			Name = "Place" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at(i),
			Size = if store
				then UDim2.fromScale(STORE_WIDTH, STORE_HEIGHT)
				else UDim2.fromScale(PIT_WIDTH, PIT_HEIGHT),
			Corner = if store then 24 else 20,
			Theme = { BackgroundColor3 = if ours then "youSoft" else "oppSoft" },
			Parent = root,
		})
		local stroke: UIStroke = Kit.new("UIStroke", {
			Thickness = 1.5,
			Theme = { Color = if ours then "you" else "opp" },
			Parent = frame,
		})
		local count: TextLabel = Kit.text("0", if store then Theme.Size.Title else Theme.Size.Heading, {
			Name = "Count",
			FontFace = Theme.Title,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = if i == 7
				then UDim2.fromScale(0.72, 0.36)
				elseif i == 14 then UDim2.fromScale(0, 0.36)
				elseif ours then UDim2.fromScale(0, 0.76)
				else UDim2.fromScale(0, 0.02),
			Size = if store then UDim2.fromScale(0.28, 0.62) else UDim2.fromScale(1, 0.22),
			ZIndex = 2,
			Parent = frame,
		})
		if store then
			Kit.text(if ours then "You" else "Them", Theme.Size.Label, {
				Name = "Owner",
				FontFace = Theme.Title,
				TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromScale(if ours then 0.72 else 0, 0.06),
				Size = UDim2.fromScale(0.28, 0.3),
				Theme = { TextColor3 = if ours then "you" else "opp" },
				Parent = frame,
			})
		end
		places[i] = { frame = frame, stroke = stroke, count = count, stones = {} }
	end

	-- Colour-blind symbols: a circle on your store, a diamond on theirs.
	for _, i in if ctx.colourBlind == true then { 7, 14 } else {} do
		Kit.new("Frame", {
			Name = "Shape",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(if i == 7 then 0.96 else 0.04, 0.88),
			Size = UDim2.fromOffset(8, 8),
			Rotation = if i == 7 then 0 else 45,
			Corner = if i == 7 then 1 else 0,
			Theme = { BackgroundColor3 = if i == 7 then "you" else "opp" },
			Parent = places[i].frame,
		})
	end

	-- Stones are made as they are first needed and then kept.
	local function stoneAt(i: number, n: number): Frame
		local spot = places[i]
		local stone = spot.stones[n]
		if stone then
			return stone
		end
		local x: number, y: number, width: number
		if isStore(i) then
			local column, row = (n - 1) % 8, (n - 1) // 8
			x = (if i == 7 then 0.09 else 0.35) + column * 0.08
			y = 0.22 + row * 0.28
			width = 0.07
		else
			local column, row = (n - 1) % 3, (n - 1) // 3
			x = 0.22 + column * 0.28
			y = (if i < 7 then 0.13 else 0.33) + row * 0.135
			width = 0.25
		end
		stone = Kit.new("Frame", {
			Name = "Stone",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(width, width),
			SizeConstraint = Enum.SizeConstraint.RelativeXY,
			Corner = 1,
			Theme = { BackgroundColor3 = STONE[(n + i) % 3 + 1] },
			Parent = spot.frame,
		}, { Kit.square() })
		spot.stones[n] = stone
		return stone
	end

	local function fill(i: number)
		local spot = places[i]
		local n = shown[i]
		local room = if isStore(i) then 24 else 15
		for k = 1, math.min(n, room) do
			stoneAt(i, k).Visible = true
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

	local note: TextLabel = Kit.text("", Theme.Size.Body, {
		Name = "Note",
		FontFace = Theme.Title,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromScale(0, 0.575),
		Size = UDim2.fromScale(1, 0.09),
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
			Kit.new("UICorner", { CornerRadius = UDim.new(0, 22) }),
			Kit.new("UIStroke", { Thickness = 4, Theme = { Color = "accent" } }),
		})
		return frame
	end
	local target, source = ring("Hint"), ring("Source")

	local function showRing(frame: Frame, i: number?)
		frame.Visible = i ~= nil
		if i then
			local size = places[i].frame.Size
			frame.Position = at(i)
			frame.Size = size + UDim2.fromOffset(4, 4)
		end
	end

	-- The stones being carried, with how many are left.
	local hand: Frame = Kit.new("Frame", {
		Name = "Hand",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(34, 34),
		Corner = 1,
		ZIndex = 5,
		Visible = false,
		Theme = { BackgroundColor3 = "ink" },
		Parent = root,
	})
	local carried: TextLabel = Kit.text("", Theme.Size.Body, {
		FontFace = Theme.Title,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 5,
		Theme = { TextColor3 = "onInk" },
		Parent = hand,
	})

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
			places[i].stroke.Thickness = if canPlay() and shown[i] > 0 then 3.5 else 1.5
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
			hand.Position = at(move.from)
			hand.Visible = true
			carried.Text = tostring(total)
		end
		for k, i in move.path do
			if not still then
				Motion.to(hand, step * 0.8, { Position = at(i) }, Enum.EasingStyle.Sine)
				task.wait(step)
				if stale() then
					return
				end
				carried.Text = tostring(total - k)
				Sound.play("place")
			end
			shown[i] += 1
			fill(i)
		end
		hand.Visible = false
		if still then
			Sound.play("place")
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
				hand.Position = at(captured.opposite)
				hand.Visible = true
				carried.Text = tostring(captured.count)
				Motion.to(hand, 0.25, { Position = at(store) }, Enum.EasingStyle.Sine)
				task.wait(0.28)
				if stale() then
					return
				end
				hand.Visible = false
			end
			shown[store] += captured.count
			fill(store)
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
		local x = (position.X - root.AbsolutePosition.X) / math.max(1, root.AbsoluteSize.X)
		local y = (position.Y - root.AbsolutePosition.Y) / math.max(1, root.AbsoluteSize.Y)
		-- Letting go away from your row cancels.
		if x < 0 or x >= 1 or y < 1 - PIT_HEIGHT - 0.03 or y > 1.05 then
			return nil
		end
		return math.floor(x * 6) + 1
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
			Position = UDim2.fromScale((pit - 1) / 6, 1 - PIT_HEIGHT),
			Size = UDim2.fromScale(1 / 6, PIT_HEIGHT),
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

	redraw(ctx.state)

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
