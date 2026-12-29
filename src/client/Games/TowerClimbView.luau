--!strict
-- Tower Climb: your tower on the left, theirs on the right, and under them the bar
-- with the swinging marker. Filled ledges are safe, yellow ones can still be lost.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.TowerClimb.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local WIDE, TALL = 100, 112 -- units shown above the buttons
local BASE, ROOF = 82, 14 -- the ground and the top ledge
local BAR_Y, BAR_WIDE = 105, 90
local BUTTONS = 60

local View = {}

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat = ctx.seat
	local state: any = ctx.state
	local mine = false
	local awaiting = false
	local busy = false -- something is being animated
	local generation = 0
	local alive = true
	local clock = 0 -- how long the marker has been swinging
	local marker = -1

	local root = maid:add(Kit.group({ Name = "TowerClimb", Parent = ctx.parent }))
	local field = Kit.group({ Name = "Field", AnchorPoint = Vector2.new(0.5, 0), Parent = root })

	local function at(x: number, y: number): UDim2
		return UDim2.fromScale(x / WIDE, y / TALL)
	end
	local function span(w: number, h: number): UDim2
		return UDim2.fromScale(w / WIDE, h / TALL)
	end
	local function box(
		name: string,
		x: number,
		y: number,
		w: number,
		h: number,
		z: number,
		parent: Instance?
	): Frame
		return Kit.new("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at(x, y),
			Size = span(w, h),
			BorderSizePixel = 0,
			ZIndex = z,
			Parent = parent or field,
		})
	end
	local function round(frame: Frame, radius: number)
		Kit.new("UICorner", { CornerRadius = UDim.new(radius, 0), Parent = frame })
	end
	local function words(name: string, size: number, parent: Instance): TextLabel
		return Kit.text("", size, {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.None,
			ZIndex = 8,
			Parent = parent,
		})
	end

	local top: number = state.top
	local step = (BASE - ROOF) / top
	local function level(height: number): number
		return BASE - height * step
	end

	type Tower = { x: number, ledges: { Frame }, climber: Frame, name: TextLabel }
	local towers: { Tower } = {}
	local ground = box("Ground", 50, BASE + 2.5, 96, 3, 2)
	Theme.bind(ground, { BackgroundColor3 = "quiet" })
	round(ground, 0.5)
	for owner = 1, 2 do
		local me = owner == seat
		local x = if me then 27 else 73
		for side = -1, 1, 2 do
			local post = box("Post", x + side * 13, (BASE + ROOF) / 2, 1.4, BASE - ROOF + 4, 2)
			Theme.bind(post, { BackgroundColor3 = "line" })
		end
		local ledges = {}
		for i = 1, top do
			local ledge = box(
				(if me then "MyLedge" else "TheirLedge") .. i,
				x,
				level(i),
				25,
				math.min(2, step * 0.5),
				3
			)
			round(ledge, 0.5)
			ledges[i] = ledge
		end
		-- the flag over the top ledge
		local pole = box("Pole", x + 10, ROOF - 5, 0.9, 10, 4)
		Theme.bind(pole, { BackgroundColor3 = "text" })
		local flag = box("Flag", x + 7, ROOF - 8, 6, 4, 4)
		Theme.bind(flag, { BackgroundColor3 = if me then "you" else "opp" })
		-- both round; with colour-blind symbols, theirs is a diamond
		local circle = me or ctx.colourBlind ~= true
		local climber = box(if me then "MyClimber" else "TheirClimber", x, BASE, 7, 7, 6)
		climber.BackgroundTransparency = 1
		local body = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(if circle then 1 else 0.8, if circle then 1 else 0.8),
			Rotation = if circle then 0 else 45,
			Corner = if circle then 100 else 3,
			ZIndex = 6,
			Theme = { BackgroundColor3 = if me then "you" else "opp" },
			Parent = climber,
		})
		Kit.new("UIStroke", { Thickness = 2, Theme = { Color = "onColor" }, Parent = body })
		for side = -1, 1, 2 do
			local eye = Kit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5 + side * 0.17, 0.42),
				Size = UDim2.fromScale(0.16, 0.22),
				Corner = 100,
				ZIndex = 7,
				Theme = { BackgroundColor3 = "onColor" },
				Parent = climber,
			})
			eye.Name = "Eye"
		end
		local name = words("Name" .. owner, 15, field)
		name.Position, name.Size = at(x, BASE + 8), span(44, 7)
		name.FontFace = Theme.Title
		Theme.bind(name, { TextColor3 = if me then "you" else "opp" })
		towers[owner] = { x = x, ledges = ledges, climber = climber, name = name }
	end

	local function stand(owner: number, height: number, hop: number?)
		local tower = towers[owner]
		tower.climber.Position = at(tower.x, level(height) - 4.6 - (hop or 0))
	end

	local function paintTower(owner: number, height: number, safe: number)
		local me = owner == seat
		for i, ledge in towers[owner].ledges do
			local token: Theme.Token = if i <= safe
				then (if me then "you" else "opp")
				elseif i <= height then "accent"
				else "line"
			Theme.bind(ledge, { BackgroundColor3 = token })
		end
		towers[owner].name.Text = `{if me then "You" else "Them"} {height}/{top}`
	end

	-- The bar.
	local bar = box("Bar", 50, BAR_Y, BAR_WIDE, 7, 4)
	Theme.bind(bar, { BackgroundColor3 = "well" })
	round(bar, 0.4)
	local green = box("Zone", 50, BAR_Y, 1, 7, 5)
	Theme.bind(green, { BackgroundColor3 = "good" })
	local sweet = box("Sweet", 50, BAR_Y, 1, 7, 6)
	sweet.BackgroundColor3 = Color3.new(1, 1, 1)
	sweet.BackgroundTransparency = 0.55
	local pin = box("Marker", 50, BAR_Y, 1.6, 11, 7)
	Theme.bind(pin, { BackgroundColor3 = "text" })
	round(pin, 0.5)

	local said = words("Said", 15, field)
	said.Position, said.Size = at(50, 96.5), span(100, 7)
	said.FontFace = Theme.Title

	local function showZone(streak: number)
		green.Size = span(BAR_WIDE * Rules.zone(streak), 7)
		sweet.Size = span(BAR_WIDE * Rules.sweet(streak), 7)
	end
	local function showMarker(value: number)
		marker = value
		pin.Position = at(50 + value * BAR_WIDE / 2, BAR_Y)
	end

	local function canPlay(): boolean
		return mine and state.turn == seat and not busy and not awaiting and not state.done
	end

	local climbButton: TextButton, restButton: TextButton
	local function showButtons()
		local can = canPlay()
		climbButton.BackgroundTransparency = if can then 0 else 0.6
		climbButton.TextTransparency = if can then 0 else 0.5
		local rest = can and state.streak > 0
		restButton.BackgroundTransparency = if rest then 0 else 0.6
		restButton.TextTransparency = if rest then 0 else 0.5
		restButton.Text = if rest then `Rest, keep {state.height[seat]}` else "Rest"
	end

	climbButton = Kit.button("Climb", "main", function()
		if not canPlay() then
			return
		end
		awaiting = true
		showButtons()
		ctx.act({ n = state.actions, at = marker })
	end, { Name = "Climb", ZIndex = 9, Parent = root })
	restButton = Kit.button("Rest", "plain", function()
		if not canPlay() or state.streak == 0 then
			return
		end
		awaiting = true
		showButtons()
		ctx.act({ n = state.actions, rest = true })
	end, { Name = "Rest", ZIndex = 9, Parent = root })

	local function refresh()
		for owner = 1, 2 do
			paintTower(owner, state.height[owner], state.safe[owner])
			stand(owner, state.height[owner])
		end
		showZone(state.streak)
		if not state.done and state.turn > 0 then
			said.Text = if state.turn == seat
				then (if state.streak == 0 then "Tap Climb in the green" else "Climb on, or rest?")
				else "Their turn"
			Theme.bind(said, { TextColor3 = "quiet" })
		end
		showButtons()
	end

	maid:add(RunService.RenderStepped:Connect(function(dt: number)
		if canPlay() then
			clock += dt
			local phase = (clock / Rules.period(state.streak)) % 1
			showMarker(if phase < 0.5 then phase * 4 - 1 else 3 - phase * 4)
		end
	end))

	local function still(run: number): boolean
		return alive and generation == run
	end
	local function over(seconds: number, run: number, draw: (u: number) -> ()): boolean
		if Motion.reduced() then
			task.wait(seconds)
			if still(run) then
				draw(1)
			end
			return still(run)
		end
		local began = os.clock()
		while still(run) do
			local u = math.min((os.clock() - began) / seconds, 1)
			draw(u)
			if u >= 1 then
				return true
			end
			task.wait()
		end
		return false
	end

	local function say(text: string, token: Theme.Token)
		said.Text = text
		Theme.bind(said, { TextColor3 = token })
	end

	-- One climb, miss or rest, from what was shown before. Yields.
	local function play(event: any)
		local run = generation
		local owner: number = event.seat
		local me = owner == seat
		showZone(event.streak)
		if event.kind == "rest" then
			say(if me then "You rest" else "They rest", "quiet")
			paintTower(owner, event.to, event.to)
			Sound.play("tap")
			task.wait(0.7)
			return
		end
		if not me then
			-- their marker swings in and stops where they tapped
			say("Their turn", "quiet")
			local from = if event.at > 0 then -1 else 1
			if not over(0.6, run, function(u)
				showMarker(from + (event.at - from) * u)
			end) then
				return
			end
		else
			showMarker(event.at)
		end
		task.wait(0.15)
		if not still(run) then
			return
		end
		if event.gain > 0 then
			say(if event.gain == 2 then "Perfect! Two ledges" else "Up one", "good")
			Sound.play("good")
			local safe = state.safe[owner]
			for height = event.from + 1, event.to do
				if
					not over(0.3, run, function(u)
						stand(owner, height - 1 + u, math.sin(u * math.pi) * 4)
					end)
				then
					return
				end
				paintTower(owner, height, safe)
			end
			task.wait(0.2)
		else
			say(if me then "Missed! Back down" else "They missed", "near")
			Sound.play("tap")
			local from, to = event.from, event.to
			task.wait(0.35)
			if not over(0.7, run, function(u)
				stand(owner, from + (to - from) * u * u)
			end) then
				return
			end
			paintTower(owner, to, to)
			task.wait(0.35)
		end
	end

	local function layout()
		local size = root.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local scale = math.min(size.X / WIDE, (size.Y - BUTTONS) / TALL)
		local w, h = math.floor(scale * WIDE), math.floor(scale * TALL)
		-- Centre what is drawn: the top 4 units are bare and the buttons end at 52.
		local y = math.floor((size.Y - h - 52 - 4 * scale) / 2)
		field.Size = UDim2.fromOffset(w, h)
		field.Position = UDim2.fromOffset(size.X // 2, y)
		local wide = math.min(size.X - 8, math.max(w, 300))
		local left = (size.X - wide) // 2
		local half = (wide - 10) // 2
		climbButton.Size = UDim2.fromOffset(half, 48)
		restButton.Size = UDim2.fromOffset(half, 48)
		climbButton.Position = UDim2.fromOffset(left, y + h + 4)
		restButton.Position = UDim2.fromOffset(left + half + 10, y + h + 4)
	end

	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()
	task.defer(function()
		if alive then
			layout()
		end
	end)
	showMarker(-1)
	refresh()

	local function update(value: any, events: { Types.Event })
		for _, event in events do
			if event.kind == "resync" then
				generation += 1
				busy, awaiting = false, false
				state = value
				refresh()
				return
			end
		end
		busy = true
		local run = generation
		for _, event in events do
			if event.kind == "climb" or event.kind == "rest" then
				play(event)
				if not still(run) then
					return
				end
			end
		end
		busy, awaiting = false, false
		if value.turn ~= state.turn then
			clock = 0
		end
		state = value
		refresh()
	end

	return {
		update = update,
		setTurn = function(value: boolean)
			mine = value
			showButtons()
		end,
		destroy = function()
			alive = false
			generation += 1
			maid:clean()
		end,
	}
end

return View
