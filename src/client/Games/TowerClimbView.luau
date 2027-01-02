--!strict
-- Tower Climb: your tower on the left, theirs on the right, and under them the bar
-- with the swinging marker. Filled ledges are safe, yellow ones can still be lost.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Person = require(script.Parent.Parent.Ui.Person)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.TowerClimb.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local WIDE, TALL = 100, 112 -- units shown above the buttons
local BASE, ROOF = 82, 14 -- the ground and the top ledge
local BAR_Y, BAR_WIDE = 105, 90
local BUTTONS = 60
local TALLNESS = 22 -- a climber's height, in the same units

local pose, blend = Person.pose, Person.blend

-- Seen from behind on the ladder: one hand high with the other foot up, then the
-- other way about.
local LEFT = pose({
	armL = -163,
	elbowL = -184,
	armR = 112,
	elbowR = 196,
	legL = -8,
	kneeL = -2,
	legR = 62,
	kneeR = -34,
	squash = 0.35,
	lean = -4,
})
local RIGHT = pose({
	armL = -112,
	elbowL = -196,
	armR = 163,
	elbowR = 184,
	legL = -62,
	kneeL = 34,
	legR = 8,
	kneeR = 2,
	squash = 0.35,
	lean = 4,
})
-- Waiting: hanging from one hand, turned to look out of the screen.
local HANG = pose({
	armL = -160,
	elbowL = -188,
	armR = 34,
	elbowR = 6,
	legL = -10,
	kneeL = -3,
	legR = 34,
	kneeR = -20,
	squash = 0.2,
	lean = 9,
	head = -14,
	look = 1,
})
local SLIP = pose({
	armL = -150,
	elbowL = -168,
	armR = 150,
	elbowR = 168,
	legL = -34,
	kneeL = 6,
	legR = 34,
	kneeR = -6,
	head = 8,
})
local CATCH = pose({
	armL = -166,
	elbowL = -186,
	armR = 166,
	elbowR = 186,
	legL = -55,
	kneeL = 30,
	legR = 55,
	kneeR = -30,
	squash = 0.7,
})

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

	type Tower = {
		x: number,
		ledges: { Frame },
		climber: Person.Rig,
		name: TextLabel,
		height: number, -- where they are drawn, between ledges while moving
		pose: Person.Pose,
		moving: boolean,
	}
	local towers: { Tower } = {}
	local function plain(
		name: string,
		x: number,
		y: number,
		w: number,
		h: number,
		z: number,
		colour: Color3
	): Frame
		local frame = box(name, x, y, w, h, z)
		frame.BackgroundColor3 = colour
		return frame
	end
	-- the sky, a few clouds, and the grass they stand on
	local sky = plain("Sky", 50, (BASE + 3) / 2, 100, BASE + 3, 1, Color3.new(1, 1, 1))
	round(sky, 0.04)
	Kit.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(92, 150, 214), Color3.fromRGB(196, 226, 244)),
		Parent = sky,
	})
	for _, c in { { 9, 22, 12 }, { 50, 40, 10 }, { 91, 14, 11 }, { 50, 8, 8 } } do
		round(plain("Cloud", c[1], c[2], c[3], 4, 1, Color3.fromRGB(240, 247, 255)), 1)
		round(plain("Cloud", c[1] + 1, c[2] - 1.8, c[3] * 0.55, 4.5, 1, Color3.fromRGB(240, 247, 255)), 1)
	end
	local ground = plain("Ground", 50, BASE + 3.5, 100, 5, 2, Color3.fromRGB(72, 160, 86))
	round(ground, 0.4)
	for owner = 1, 2 do
		local me = owner == seat
		local x = if me then 27 else 73
		local stone =
			plain("Tower", x, (BASE + ROOF) / 2 + 1, 36, BASE - ROOF + 2, 2, Color3.fromRGB(150, 146, 156))
		Kit.new("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(178, 178, 190)),
			Parent = stone,
		})
		for n = 0, 3 do
			plain("Merlon", x - 14.5 + n * 9.7, ROOF - 1.5, 7, 4, 2, Color3.fromRGB(136, 132, 144))
		end
		for n = 1, 8 do
			local y = ROOF + n * (BASE - ROOF) / 9
			plain("Mortar", x, y, 36, 0.35, 2, Color3.fromRGB(116, 112, 126))
			for k = 0, 3 do
				plain(
					"Mortar",
					x - 13 + k * 9 + (n % 2) * 4,
					y - 3.6,
					0.35,
					7,
					2,
					Color3.fromRGB(116, 112, 126)
				)
			end
		end
		for side = -1, 1, 2 do
			local post = plain(
				"Post",
				x + side * 11,
				(BASE + ROOF) / 2,
				2,
				BASE - ROOF + 4,
				3,
				Color3.fromRGB(128, 86, 48)
			)
			round(post, 0.4)
		end
		local ledges = {}
		for i = 1, top do
			local ledge = box(
				(if me then "MyLedge" else "TheirLedge") .. i,
				x,
				level(i),
				21,
				math.min(1.6, step * 0.4),
				4
			)
			round(ledge, 0.5)
			ledges[i] = ledge
		end
		-- the flag over the top ledge
		local pole = box("Pole", x + 14, ROOF - 6, 0.9, 11, 4)
		pole.BackgroundColor3 = Color3.fromRGB(245, 245, 250)
		local flag = box("Flag", x + 11, ROOF - 9.5, 6, 4, 4)
		Theme.bind(flag, { BackgroundColor3 = if me then "you" else "opp" })
		local climber = Person.new(field, if me then "MyClimber" else "TheirClimber", 6, {
			shirt = Theme.color(if me then "you" else "opp"),
			shorts = Color3.fromRGB(126, 128, 138),
			socks = Color3.fromRGB(116, 118, 128),
			boots = Color3.fromRGB(244, 244, 248),
			hair = if me then Color3.fromRGB(64, 40, 26) else Color3.fromRGB(28, 24, 28),
			trousers = true,
			behind = true,
		})
		local name = words("Name" .. owner, 15, field)
		name.Position, name.Size = at(x, BASE + 9), span(44, 7)
		name.FontFace = Theme.Title
		Theme.bind(name, { TextColor3 = if me then "you" else "opp" })
		towers[owner] = {
			x = x,
			ledges = ledges,
			climber = climber,
			name = name,
			height = 0,
			pose = HANG,
			moving = false,
		}
	end

	-- Draws a climber with the lower foot on the ledge they are at.
	local function draw(owner: number)
		local tower = towers[owner]
		local w, h = field.Size.X.Offset, field.Size.Y.Offset
		if w <= 0 then
			return
		end
		tower.climber.dress(Theme.color(if owner == seat then "you" else "opp"))
		local tall = TALLNESS * h / TALL
		local j = Person.joints(tower.pose, tall)
		local rung = level(tower.height) * h / TALL
		tower.climber.draw(
			tower.pose,
			Vector2.new(tower.x / WIDE * w, rung - math.max(j.footL.Y, j.footR.Y)),
			tall
		)
	end

	local function stand(owner: number, height: number, stance: Person.Pose)
		towers[owner].height, towers[owner].pose = height, stance
		draw(owner)
	end

	-- On the ladder with both hands, by which rung it is; or hanging and looking out.
	local function gripping(height: number): Person.Pose
		return if height % 2 == 0 then LEFT else RIGHT
	end
	local function resting(owner: number): Person.Pose
		local climbing = not state.done and state.turn == owner
		return if climbing then gripping(towers[owner].height) else HANG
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
			towers[owner].moving = false
			towers[owner].height = state.height[owner]
			stand(owner, state.height[owner], resting(owner))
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

	local swayed = 0
	maid:add(RunService.RenderStepped:Connect(function(dt: number)
		-- those waiting ease into looking out, and sway a little: redrawn 30 times a
		-- second, which looks the same for half the work (the marker runs every frame)
		local time = os.clock()
		local since = time - swayed
		local due = since >= 1 / 31
		if due then
			swayed = time
		end
		for owner, tower in (if due then towers else {}) :: typeof(towers) do
			if not tower.moving then
				local goal = resting(owner)
				if not Motion.reduced() then
					local sway = math.sin(time * 2 + owner * 2)
					local breathing = table.clone(goal)
					breathing.lean += sway * 2.5
					if goal == HANG then
						breathing.armR += sway * 7
						breathing.legR += sway * 5
					end
					tower.pose = blend(tower.pose, breathing, math.min(1, since * 7))
				else
					tower.pose = goal
				end
				draw(owner)
			end
		end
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
		local tower = towers[owner]
		tower.moving = true
		if event.gain > 0 then
			say(if event.gain == 2 then "Perfect! Two ledges" else "Up one", "good")
			Sound.play("good", "ladder")
			local safe = state.safe[owner]
			for height = event.from + 1, event.to do
				-- reach with one hand and the other foot, then pull the body up
				local from, to = tower.pose, gripping(height)
				if
					not over(0.42, run, function(u)
						local pull = math.clamp((u - 0.3) / 0.7, 0, 1)
						stand(
							owner,
							height - 1 + pull * pull * (3 - 2 * pull),
							blend(from, to, math.min(1, u * 1.6))
						)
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
			local held = tower.pose
			-- the foot goes, arms fly up
			if not over(0.35, run, function(u)
				stand(owner, from, blend(held, SLIP, u))
			end) then
				return
			end
			if
				not over(0.7, run, function(u)
					local kick = table.clone(SLIP)
					local wave = math.sin(u * 22) * (1 - u) * 22
					kick.legL += wave
					kick.legR += wave
					kick.armL -= wave
					kick.armR -= wave
					stand(owner, from + (to - from) * u * u, kick)
				end)
			then
				return
			end
			paintTower(owner, to, to)
			-- caught: the knees take it, then settle
			if not over(0.2, run, function(u)
				stand(owner, to, blend(SLIP, CATCH, u))
			end) then
				return
			end
			if
				not over(0.35, run, function(u)
					stand(owner, to, blend(CATCH, gripping(to), u * u * (3 - 2 * u)))
				end)
			then
				return
			end
		end
		tower.moving = false
	end

	local function layout()
		local size = root.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local scale = math.min(size.X / WIDE, (size.Y - BUTTONS) / TALL)
		local w, h = math.floor(scale * WIDE), math.floor(scale * TALL)
		-- Centre what is drawn: the sky starts at the top and the buttons end 52 under.
		local y = math.floor((size.Y - h - 52) / 2)
		field.Size = UDim2.fromOffset(w, h)
		field.Position = UDim2.fromOffset(size.X // 2, y)
		local wide = math.min(size.X - 8, math.max(w, 300))
		local left = (size.X - wide) // 2
		local half = (wide - 10) // 2
		climbButton.Size = UDim2.fromOffset(half, 48)
		restButton.Size = UDim2.fromOffset(half, 48)
		draw(1)
		draw(2)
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
