--!strict
-- Shuffleboard from above, your end at the bottom. Drag an arrow out from your
-- puck to where it should stop (or tap the spot), then press Launch: the throw that
-- would rest at the arrow's tip with nothing in the way is worked out for you, and
-- whatever is in the way is hit. Drag along your line, or tap it, to move where you
-- throw from. A throw is replayed with the same Physics the server runs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local LineBoard = require(script.Parent.LineBoard)
local Pictures = require(script.Parent.Pictures)
local Replay = require(script.Parent.Replay)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Physics = require(ReplicatedStorage.Shared.Games.Shuffleboard.Physics)
local Rules = require(ReplicatedStorage.Shared.Games.Shuffleboard.Rules)
local Types = require(ReplicatedStorage.Shared.Types)
local Watch = require(ReplicatedStorage.Shared.Watch)

local WIDE, TALL = 104, 132 -- board units shown: the board and both throwing lines
local ROW = 22 -- the pucks still to throw, above and below
local BAR = 54 -- the Launch button
local PIPS = 114 -- a name and four counters
local BAND = 216 -- those, with "First to 100" beside them
local STRIP = 52 -- a press lower than this may slide the puck along the line
-- The painted board and its white lines look the same in both themes.
local BLUE = Color3.fromHex("5681BA")
local GREEN = Color3.fromHex("5EB865")
local WHITE = Color3.fromHex("F4F6FA")
local WOOD = Color3.fromHex("8E5328")
local DARK = Color3.fromHex("1D1928")

-- Where the six numbers are written: distance from the middle by ring.
local LABEL_AT = { 42.5, 27.5, 12.5 }

local View = {}

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat = ctx.seat
	local side = if seat == 1 then 1 else -1 -- the board is turned for seat 2
	local state: any = ctx.state
	local mine = false
	local awaiting = false -- our throw is out and the server has not confirmed it
	local flying = false
	local generation = 0
	local alive = true
	local lineX = 0 -- where our next puck waits, as we see it
	local scale = 1 -- pixels per board unit
	local recorder = Watch.recorder("Shuffleboard") -- what the other player will see
	local pictures = Pictures.has("play-shuffle")

	local root = maid:add(Kit.group({ Name = "Shuffleboard", ClipsDescendants = true, Parent = ctx.parent }))
	local field = Kit.group({ Name = "Field", AnchorPoint = Vector2.new(0.5, 0.5), Parent = root })

	local function at(x: number, y: number): UDim2
		return UDim2.fromScale(0.5 + x / WIDE, 0.5 + y / TALL)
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

	-- The throwing lines, then the board.
	for _, y in { -Physics.LINE, Physics.LINE } do
		local line = box("Line", 0, y, 96, 0.8, 1)
		Theme.bind(line, { BackgroundColor3 = "quiet" })
		line.BackgroundTransparency = 0.5
	end
	if pictures then
		Pictures.new("shuffleBoard", {
			Name = "Board",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at(0, 0),
			Size = span(104, 104),
			ZIndex = 2,
			Parent = field,
		})
	else
		-- the wooden edge, then felt lit from the top left
		local edge = box("Edge", 0, 0, 104, 104, 1)
		edge.BackgroundColor3 = WOOD
		Kit.new("UICorner", { CornerRadius = UDim.new(0.025, 0), Parent = edge })
		Kit.new("UIStroke", { Thickness = 1.5, Color = DARK, Parent = edge })
		local board = box("Board", 0, 0, 100, 100, 2)
		board.BackgroundColor3 = Color3.new(1, 1, 1)
		Kit.new("UIGradient", {
			Rotation = 60,
			Color = ColorSequence.new(Color3.fromHex("6C9BD6"), BLUE:Lerp(DARK, 0.25)),
			Parent = board,
		})
	end
	-- The green wedges, shown on whichever inner pair is the 10.
	local wedges: { GuiObject } = {}
	for i, turn in { 90, 0, -90, 180 } do -- top, left, bottom, right
		local wedge: GuiObject
		if pictures then
			local label = Pictures.new("shuffleWedge", {
				Name = "Wedge" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = at(0, 0),
				Size = span(40, 40),
				Rotation = turn,
				ZIndex = 3,
				Parent = field,
			})
			wedge = label
		else
			local group = Kit.group({ Name = "Wedge" .. i, ZIndex = 3, Parent = field })
			local parts = 14
			for k = 1, parts do
				local far = Physics.INNER * (k - 0.5) / parts
				local along, across = Physics.INNER / parts + 0.3, 2 * far
				local strip = if i % 2 == 0
					then box("Strip", if i == 2 then -far else far, 0, along, across, 3, group)
					else box("Strip", 0, if i == 1 then -far else far, across, along, 3, group)
				strip.BackgroundColor3 = GREEN
			end
			wedge = group
		end
		wedges[i] = wedge
	end
	local diagonals: { Frame } = {}
	if not pictures then
		for _, half in { Physics.HALF, Physics.MIDDLE, Physics.INNER } do
			for way = -1, 1, 2 do
				box("Edge", way * half, 0, 1, half * 2 + 1, 4).BackgroundColor3 = WHITE
				box("Edge", 0, way * half, half * 2 + 1, 1, 4).BackgroundColor3 = WHITE
			end
		end
		for i = 1, 2 do
			local line = box("Diagonal", 0, 0, 100, 1, 4)
			line.BackgroundColor3 = WHITE
			line.Rotation = if i == 1 then 45 else -45
			diagonals[i] = line
		end
	end

	-- The numbers: facing zones carry the same one, so no turning is needed.
	local numbers: { TextLabel } = {}
	local numberZone: { number } = {}
	for ring = 1, 3 do
		local far = LABEL_AT[ring]
		for i, spot in { { 0, -far }, { -far, 0 }, { 0, far }, { far, 0 } } do
			local label = Kit.text("", 20, {
				Name = `Number{ring}_{i}`,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = at(spot[1], spot[2]),
				Size = span(14, 11),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextTruncate = Enum.TextTruncate.None,
				FontFace = Theme.Title,
				TextColor3 = WHITE,
				Theme = {},
				ZIndex = 5,
				Parent = field,
			})
			Kit.new("UIStroke", { Thickness = 1.5, Color = DARK, Transparency = 0.35, Parent = label })
			table.insert(numbers, label)
			table.insert(numberZone, (ring - 1) * 2 + (if i % 2 == 1 then 1 else 2))
		end
	end

	local function showNumbers(zones: { number })
		for i, label in numbers do
			label.Text = tostring(zones[numberZone[i]])
		end
		for i, wedge in wedges do
			wedge.Visible = zones[if i % 2 == 1 then 5 else 6] == 10
		end
	end

	-- Pucks ----------------------------------------------------------------

	-- With colour-blind symbols, yours have a round middle, theirs a diamond.
	local function makePuck(owner: number): Frame
		local me = owner == seat
		local puck = Kit.new("Frame", {
			Name = if me then "MyPuck" else "TheirPuck",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 8,
			Parent = field,
		})
		if pictures then
			Pictures.new("shuffleShadow", {
				Position = UDim2.fromScale(0.04, 0.12),
				ZIndex = 8,
				Parent = puck,
			})
			local art =
				Pictures.new(if me then "shufflePuckYou" else "shufflePuckOpp", { ZIndex = 9, Parent = puck })
			if ctx.colourBlind ~= true then
				Pictures.cover(art, me, 0.5, 0.5, 0.42, 10)
			end
		else
			local function disc(size: number, z: number, corner: number): Frame
				return Kit.new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(size, size),
					Corner = corner,
					ZIndex = z,
					Parent = puck,
				})
			end
			local shade = disc(1.04, 8, 1)
			shade.Position = UDim2.fromScale(0.55, 0.61)
			shade.BackgroundColor3 = Color3.new()
			shade.BackgroundTransparency = 0.6
			local rim = disc(1, 9, 1)
			rim.BackgroundColor3 = WHITE
			Kit.new("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("8B91A3")),
				Parent = rim,
			})
			Kit.new("UIStroke", { Thickness = 1, Theme = { Color = "edge" }, Parent = rim })
			Theme.bind(disc(0.72, 10, 1), { BackgroundColor3 = if me then "you" else "opp" })
			if ctx.colourBlind == true then
				local mark = disc(if me then 0.28 else 0.25, 11, if me then 1 else 0)
				mark.BackgroundColor3 = WHITE
				mark.Rotation = if me then 0 else 45
			else
				LineBoard.divot(puck, 0.34, 11)
			end
		end
		return puck
	end

	-- four of each seat on the board at most, and one waiting to be thrown
	local pool: { { Frame } } = { {}, {} }
	for owner = 1, 2 do
		for _ = 1, Rules.EACH do
			table.insert(pool[owner], makePuck(owner))
		end
	end
	local waiting = { makePuck(1), makePuck(2) }

	local function place(puck: Frame, x: number, y: number)
		puck.Position = at(x * side, y * side)
		puck.Size = span(Physics.RADIUS * 2, Physics.RADIUS * 2)
		puck.Visible = true
	end

	-- Shows these pucks and returns the frame of each, in order.
	local function drawPucks(pucks: { any }): { Frame }
		local used = { 0, 0 }
		local frames = {}
		for i, puck in pucks do
			used[puck.seat] += 1
			local frame = pool[puck.seat][used[puck.seat]]
			place(frame, puck.x, puck.y)
			frames[i] = frame
		end
		for owner = 1, 2 do
			for i = used[owner] + 1, Rules.EACH do
				pool[owner][i].Visible = false
			end
		end
		return frames
	end

	-- "+7" over each scoring puck when a round ends
	local points: { TextLabel } = {}
	for i = 1, 2 * Rules.EACH do
		local label = Kit.text("", 14, {
			Name = "Points" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = span(16, 10),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.None,
			FontFace = Theme.Title,
			BackgroundTransparency = 0,
			Visible = false,
			ZIndex = 14,
			Theme = { TextColor3 = "onColor" },
			Parent = field,
		})
		Kit.new("UICorner", { CornerRadius = UDim.new(0.4, 0), Parent = label })
		points[i] = label
	end

	-- Aim ------------------------------------------------------------------

	-- The aim: an arrow from the puck whose tip is where it should stop.
	local function bar(name: string, z: number, parent: Instance): (Frame, UIStroke)
		local made = Kit.new("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Corner = 1,
			ZIndex = z,
			Theme = { BackgroundColor3 = "accent" },
			Parent = parent,
		})
		return made, Kit.new("UIStroke", { Thickness = 1.5, Color = DARK, Parent = made })
	end
	local shaft = bar("Arrow", 12, field)
	shaft.Visible = false
	-- the head turns with the arrow; its two barbs meet at its middle, the tip
	local marker =
		Kit.group({ Name = "Target", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 13, Parent = field })
	marker.Size = span(Physics.RADIUS * 2, Physics.RADIUS * 2)
	marker.Visible = false
	for way = -1, 1, 2 do
		local barb = bar("Barb", 13, marker)
		local lean = math.rad(38) * way
		barb.Position = UDim2.fromScale(0.5 - 0.3 * math.cos(lean), 0.5 - 0.3 * math.sin(lean))
		barb.Size = UDim2.fromScale(0.72, 0.19)
		barb.Rotation = 38 * way
	end
	local target: Vector2? = nil -- ours, as we see the board

	-- Words ----------------------------------------------------------------

	local function words(
		name: string,
		size: number,
		align: Enum.TextXAlignment,
		token: Theme.Token
	): TextLabel
		return Kit.text("", size, {
			Name = name,
			TextXAlignment = align,
			TextTruncate = Enum.TextTruncate.None,
			Theme = { TextColor3 = token },
			Parent = root,
		})
	end
	type Row = { frame: Frame, name: TextLabel, pips: { Frame } }
	local function row(owner: number): Row
		local me = owner == seat
		local frame = Kit.group({ Name = if me then "MyRow" else "TheirRow", Parent = root })
		local name = words("Name", 14, Enum.TextXAlignment.Left, if me then "you" else "opp")
		name.Parent = frame
		name.Text = if me then "You" else "Them"
		name.Size = UDim2.fromOffset(40, ROW)
		local pips = {}
		for i = 1, Rules.EACH do
			local pip = Kit.new("Frame", {
				Name = "Pip" .. i,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 42 + (i - 1) * 18, 0.5, 0),
				Size = UDim2.fromOffset(14, 14),
				Corner = if me then 1 else 3,
				Theme = { BackgroundColor3 = if me then "you" else "opp" },
				Parent = frame,
			})
			pips[i] = pip
		end
		return { frame = frame, name = name, pips = pips }
	end
	local rows = { row(1), row(2) }
	local goal = words("Goal", 14, Enum.TextXAlignment.Right, "quiet")
	local round = words("Round", 14, Enum.TextXAlignment.Right, "quiet")

	local hint = words("Hint", 13, Enum.TextXAlignment.Center, "onInk")
	hint.AnchorPoint = Vector2.new(0.5, 0.5)
	hint.AutomaticSize = Enum.AutomaticSize.XY
	hint.Size = UDim2.new()
	hint.ZIndex = 20
	hint.BackgroundTransparency = 0.05
	Theme.bind(hint, { BackgroundColor3 = "ink" })
	Kit.new("UICorner", { CornerRadius = UDim.new(0, 12), Parent = hint })
	Kit.pad(10, 5).Parent = hint

	local notice: string? = nil -- a round's score, over the hint
	local thrownHere = false -- the hint has done its work after the first throw

	local function canThrow(): boolean
		return mine and state.turn == seat and not flying and not awaiting and not state.done
	end

	local launch: TextButton
	local function showLaunch()
		local ready = canThrow() and target ~= nil
		launch.Active = ready
		launch.AutoButtonColor = ready
		launch.BackgroundTransparency = if ready then 0 else 0.55
		launch.TextTransparency = if ready then 0 else 0.4
		launch.Visible = not state.done
	end

	local function showHint()
		local text = ""
		if notice then
			text = notice
		elseif canThrow() and not thrownHere then
			text = if target
				then "Press Launch, or drag the arrow"
				else "Drag an arrow to where it should stop\nSlide the puck on the line to move"
		end
		hint.Text = text
		hint.Visible = text ~= ""
		if launch then
			showLaunch()
		end
	end

	local function showSides()
		for owner = 1, 2 do
			for i, pip in rows[owner].pips do
				pip.BackgroundTransparency = if i <= state.left[owner] then 0 else 0.8
			end
		end
		goal.Text = `First to {state.target}`
		round.Text = `Round {state.round}`
	end

	-- The puck waiting at the line of whoever throws next.
	local function showWaiting()
		for owner = 1, 2 do
			local frame = waiting[owner]
			if flying or state.done or state.turn ~= owner or (owner == seat and awaiting) then
				frame.Visible = false
			else
				local x = if owner == seat then lineX else 0
				local y = if owner == seat then Physics.LINE else -Physics.LINE
				place(frame, x * side, y * side)
			end
		end
	end

	local function refresh()
		showNumbers(state.zones)
		drawPucks(state.pucks)
		showSides()
		showWaiting()
		showHint()
	end

	local aim: { number }? = nil -- the arrow drawn now: from x, y to x, y
	local function hideAim()
		aim = nil
		marker.Visible, shaft.Visible = false, false
	end

	local function mark(fx: number, fy: number, x: number, y: number)
		aim = { fx, fy, x, y }
		local dx, dy = x - fx, y - fy
		local far = math.sqrt(dx * dx + dy * dy)
		local ux, uy = Physics.unit(dx, dy)
		local turn = math.deg(math.atan2(uy, ux))
		marker.Position = at(x, y)
		marker.Rotation = turn
		marker.Visible = true
		-- from the puck's edge to just short of the tip
		local long = far - Physics.RADIUS - 1
		local middle = Physics.RADIUS + long / 2
		shaft.Position = at(fx + ux * middle, fy + uy * middle)
		shaft.Size = UDim2.fromOffset(math.max(0, long) * scale, math.max(3, scale * 1.6))
		shaft.Rotation = turn
		shaft.Visible = long > 0
	end

	local function markTarget(goalAt: Vector2)
		mark(lineX, Physics.LINE, goalAt.X, goalAt.Y)
	end

	-- The throw from our line that comes to rest on `goalAt` if nothing is hit. A
	-- very flat one is not allowed, so the puck moves along the line to suit.
	local function solve(goalAt: Vector2): (number, number, number)
		local up = Physics.LINE - goalAt.Y
		lineX = math.clamp(lineX, goalAt.X - up * 3, goalAt.X + up * 3)
		lineX = math.clamp(lineX, -Physics.REACH, Physics.REACH)
		local dx, dy = goalAt.X - lineX, goalAt.Y - Physics.LINE
		local far = math.sqrt(dx * dx + dy * dy)
		dx, dy = Physics.unit(dx, dy)
		-- the fixed steps carry a puck half a step further than the sum says
		far -= math.sqrt(120 * far) * Physics.STEP / 2
		return dx, dy, Physics.powerFor(far)
	end

	-- Animation ------------------------------------------------------------

	-- Slides one throw to rest. Yields.
	local function play(
		before: { any },
		owner: number,
		x: number,
		y: number,
		dx: number,
		dy: number,
		strength: number
	)
		local run = generation
		flying = true
		notice = nil
		hideAim()
		showWaiting()
		showHint()
		local sim = Physics.start(before, owner, x, y, dx, dy, strength)
		local all = {}
		for i, body in sim.bodies do
			all[i] = { x = body.x, y = body.y, seat = body.seat }
		end
		local frames = drawPucks(all)
		Sound.play("place", "puck")
		local began, clicks, lastClick = os.clock(), 0, 0
		while alive and generation == run and not sim.done do
			if Motion.reduced() then
				Physics.run(sim)
				-- no sliding, but the same time passes
				task.wait(sim.time)
				if not alive or generation ~= run then
					return
				end
			else
				task.wait()
				if not alive or generation ~= run then
					return
				end
				local due = os.clock() - began
				while sim.time < due and not sim.done do
					Physics.step(sim)
				end
			end
			for i, body in sim.bodies do
				if body.on then
					place(frames[i], body.x, body.y)
				else
					frames[i].Visible = false
				end
			end
			if sim.clicks > clicks and os.clock() - lastClick > 0.08 then
				clicks, lastClick = sim.clicks, os.clock()
				Sound.play("tap", "puck")
			end
		end
		if alive and generation == run then
			flying = false
		end
	end

	-- Their aim before their throw: what they did, or else (the CPU) the arrow
	-- drawn out to the strength used. Seen from here it starts at the far line.
	local function watch(events: { Types.Event }, event: any)
		local run = generation
		local function current(): boolean
			return alive and generation == run
		end
		local far = waiting[event.seat]
		-- as we see it their throw comes down the board, so dy is positive
		local function show(x: number, dx: number, dy: number, strength: number)
			place(far, x * side, -Physics.LINE * side)
			local long = Physics.NEAR + (Physics.FAR - Physics.NEAR) * strength
			mark(x, -Physics.LINE, x + dx * long, -Physics.LINE + dy * long)
		end
		flying = true
		showHint()
		local x, dx, dy = event.x * side, event.dx * side, event.dy * side
		local seen = Replay.play("Shuffleboard", events, current, function(sample)
			show(-sample[1] / 10, -sample[2] / 1000, -sample[3] / 1000, sample[4] / 1000)
		end)
		if not seen and current() then
			if Motion.reduced() then
				show(x, dx, dy, 0)
				task.wait(0.5)
			else
				local began = os.clock()
				while current() and os.clock() - began < 0.5 do
					show(x, dx, dy, event.power * math.min((os.clock() - began) / 0.4, 1))
					task.wait()
				end
			end
		end
		if current() then
			hideAim()
			flying = false
		end
	end

	-- The end of a round: what each puck scored, then a clean board. Yields.
	local function tally(result: any)
		local run = generation
		flying = true
		showWaiting()
		drawPucks(result.pucks)
		local shown = 0
		for _, puck in result.pucks do
			if puck.points > 0 then
				shown += 1
				local label = points[shown]
				label.Text = "+" .. puck.points
				label.Position = at(puck.x * side, puck.y * side - 8)
				Theme.bind(label, { BackgroundColor3 = if puck.seat == seat then "you" else "opp" })
				label.Visible = true
				Motion.pop(label, 0.7)
			end
		end
		local them = 3 - seat
		notice = `You +{result.points[seat]}   Them +{result.points[them]}`
		showHint()
		Sound.play("good")
		task.wait(2.2)
		if alive and generation == run then
			for _, label in points do
				label.Visible = false
			end
			notice = nil
			flying = false
		end
	end

	-- Input ----------------------------------------------------------------

	local pad = Kit.new("TextButton", {
		Name = "Touch",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, -BAR),
		ZIndex = 30,
		Parent = root,
	})

	local held: InputObject? = nil
	local mode = "" -- "slide" along the line or "mark" the arrow's tip
	local pressAt = Vector2.zero

	local function point(input: InputObject): Vector2
		return Vector2.new(input.Position.X, input.Position.Y)
	end
	local function toBoard(screen: Vector2): (number, number)
		local middle = field.AbsolutePosition + field.AbsoluteSize / 2
		return (screen.X - middle.X) / scale, (screen.Y - middle.Y) / scale
	end

	local function sample(): { number }
		local dx, dy, strength = 0, -1, 0
		if target then
			dx, dy, strength = solve(target)
		end
		return { lineX * 10, dx * 1000, dy * 1000, strength * 1000 }
	end

	local function showTarget()
		if target then
			solve(target)
			markTarget(target)
		end
		showWaiting()
		showHint()
		recorder.add(os.clock(), sample())
	end

	local function slide(screen: Vector2)
		local x = toBoard(screen)
		lineX = math.clamp(x, -Physics.REACH, Physics.REACH)
		showTarget()
	end

	local function aimAt(screen: Vector2)
		local x, y = toBoard(screen)
		local edge = Physics.HALF
		-- off the board changes nothing
		if math.abs(x) <= edge + 4 and math.abs(y) <= edge + 4 then
			target = Vector2.new(math.clamp(x, -edge, edge), math.clamp(y, -edge, edge))
			showTarget()
		end
	end

	local function drag(to: Vector2)
		local moved = to - pressAt
		if mode == "" then
			if moved.Magnitude < 8 then
				return
			end
			local _, y = toBoard(pressAt)
			mode = if y > STRIP and math.abs(moved.X) > math.abs(moved.Y) then "slide" else "mark"
		end
		if mode == "slide" then
			slide(to)
		else
			aimAt(to)
		end
	end

	local function drop()
		held, mode = nil, ""
	end

	-- Puts the arrow away, once it is thrown or no longer ours to use.
	local function forget()
		drop()
		target = nil
		hideAim()
	end

	maid:add(pad.InputBegan:Connect(function(input: InputObject)
		local source = input.UserInputType
		if held or not canThrow() then
			return
		end
		if source ~= Enum.UserInputType.MouseButton1 and source ~= Enum.UserInputType.Touch then
			return
		end
		held, mode, pressAt = input, "", point(input)
	end))

	local function follows(input: InputObject): boolean
		local current = held
		if not current then
			return false
		end
		if current.UserInputType == Enum.UserInputType.Touch then
			return input == current
		end
		return input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.MouseButton1
	end

	maid:add(UserInputService.InputChanged:Connect(function(input: InputObject)
		if follows(input) then
			drag(point(input))
		end
	end))

	maid:add(UserInputService.InputEnded:Connect(function(input: InputObject)
		if not follows(input) then
			return
		end
		local kind = mode
		drop()
		if canThrow() and kind == "" then
			-- a tap: on the line it moves the puck, on the board it marks the spot
			local _, y = toBoard(point(input))
			if y > STRIP then
				slide(point(input))
			else
				aimAt(point(input))
			end
		end
	end))

	launch = Kit.button("Launch", "main", function()
		local goal = target
		if not canThrow() or not goal then
			return
		end
		local dx, dy, strength = solve(goal)
		local action = {
			n = state.thrown,
			x = lineX,
			dx = dx,
			dy = dy,
			power = strength,
			watch = recorder.take(sample()),
		}
		awaiting, thrownHere = true, true
		forget()
		showLaunch()
		local x, y, wx, wy = Rules.world(seat, action)
		local before = state.pucks
		task.spawn(play, before, seat, x, y, wx, wy, strength)
		ctx.act(action)
	end, {
		Name = "Launch",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -2),
		ZIndex = 31,
		Parent = root,
	})

	-- Layout ---------------------------------------------------------------

	local function layout()
		local size = root.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		-- the board sits in the middle, with as much room over it as Launch takes under it
		scale = math.min(size.X / WIDE, (size.Y - 2 * BAR - 2 * ROW) / TALL)
		local w, h = math.floor(scale * WIDE), math.floor(scale * TALL)
		field.Size = UDim2.fromOffset(w, h)
		field.Position = UDim2.fromOffset(size.X // 2, size.Y // 2)
		launch.Size = UDim2.fromOffset(math.min(size.X - 8, 320), BAR - 6)
		local top = (size.Y - h) // 2 - ROW
		-- The rows are as wide as the board, but never narrower than the counters
		-- and the words beside them need, so a small board does not crowd them.
		local band = math.max(w, math.min(size.X, BAND))
		local left = (size.X - band) // 2
		for owner = 1, 2 do
			local frame = rows[owner].frame
			frame.Position = UDim2.fromOffset(left + 4, if owner == seat then top + ROW + h else top)
			frame.Size = UDim2.fromOffset(PIPS, ROW)
		end
		goal.Position = UDim2.fromOffset(left + PIPS + 4, top)
		goal.Size = UDim2.fromOffset(band - PIPS - 8, ROW)
		round.Position = UDim2.fromOffset(left + PIPS + 4, top + ROW + h)
		round.Size = goal.Size
		-- over the far throwing line, which holds nothing while you aim, but never
		-- over the counters above the board
		hint.Position =
			UDim2.fromOffset(size.X // 2, math.max(size.Y // 2 - math.floor(scale * 58), top + ROW + 20))
		local textSize = math.clamp(math.floor(scale * 7.5), 13, 34)
		for _, label in numbers do
			label.TextSize = textSize
		end
		for _, label in points do
			label.TextSize = math.clamp(math.floor(scale * 6), 12, 28)
		end
		-- a diagonal is as long in pixels as the board's, whatever the field's shape
		for _, line in diagonals do
			line.Size = UDim2.fromOffset(scale * 141, math.max(1, scale))
		end
		drop()
		if target then
			markTarget(target)
		elseif aim then
			mark(aim[1], aim[2], aim[3], aim[4])
		end
		showHint()
	end

	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()
	task.defer(function()
		if alive then
			layout()
		end
	end)
	refresh()

	-- Updates --------------------------------------------------------------

	local function update(value: any, events: { Types.Event })
		for _, event in events do
			if event.kind == "resync" then
				generation += 1
				flying, awaiting = false, false
				notice = nil
				forget()
				for _, label in points do
					label.Visible = false
				end
				drop()
				recorder.clear()
				state = value
				refresh()
				return
			end
		end
		for _, event in events do
			if event.kind ~= "throw" then
				continue
			end
			if event.seat == seat and awaiting then
				while flying and alive do
					task.wait()
				end
				awaiting = false
			else
				-- theirs, or ours played for us when the clock ran out
				forget()
				if event.seat ~= seat then
					watch(events, event)
					if not alive then
						return
					end
				end
				play(event.before, event.seat :: number, event.x, event.y, event.dx, event.dy, event.power)
			end
			if not alive then
				return
			end
			if event.tally then
				tally(event.tally)
			end
		end
		if not alive then
			return
		end
		state = value
		refresh()
	end

	return {
		update = update,
		setTurn = function(value: boolean)
			mine = value
			if not value then
				forget()
			end
			if not flying then
				showWaiting()
				showHint()
			end
		end,
		destroy = function()
			alive = false
			generation += 1
			maid:clean()
		end,
	}
end

return View
