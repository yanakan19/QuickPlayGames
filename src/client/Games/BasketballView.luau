--!strict
-- Basketball seen from behind the thrower. Drag up and let go: the drag points
-- where the ball goes and its length is how hard. Every throw is flown here, with
-- the judging the server uses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Pictures = require(script.Parent.Pictures)
local Replay = require(script.Parent.Replay)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Physics = require(ReplicatedStorage.Shared.Games.Basketball.Physics)
local Types = require(ReplicatedStorage.Shared.Types)
local Watch = require(ReplicatedStorage.Shared.Watch)

local WIDE, TALL = 100, 130 -- court units shown
local HEAD = 66 -- the two rows of shots
local BALL_X, BALL_Y = Physics.BALL_X, Physics.BALL_Y
local ACROSS = Physics.ACROSS
local PULL = 60 -- court units of drag for the hardest throw
local CANCEL = 0.12 -- a weaker drag than this is a change of mind
local ORANGE = Color3.fromHex("F5821F")
local SEAM = Color3.fromHex("1B0F0A")
local WHITE = Color3.fromHex("F4F6FA")

local SAID: { [string]: string } = {
	swish = "Swish!",
	["in"] = "In!",
	board = "Off the board and in!",
	rim = "Off the rim",
	short = "Too short",
	long = "Too long",
	left = "Too far left",
	right = "Too far right",
}

local View = {}

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat = ctx.seat
	local state: any = ctx.state
	local mine = false
	local awaiting = false
	local flying = false
	local generation = 0
	local alive = true
	local scale = 1
	local last: number? = nil -- the strength of our last throw
	local recorder = Watch.recorder("Basketball")

	local root = maid:add(Kit.group({ Name = "Basketball", ClipsDescendants = true, Parent = ctx.parent }))
	local field = Kit.new("Frame", {
		Name = "Field",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = root,
	})

	local function at(x: number, y: number): UDim2
		return UDim2.fromScale(x / WIDE, y / TALL)
	end
	local function span(w: number, h: number): UDim2
		return UDim2.fromScale(w / WIDE, h / TALL)
	end
	local function box(name: string, x: number, y: number, w: number, h: number, z: number): Frame
		return Kit.new("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at(x, y),
			Size = span(w, h),
			BorderSizePixel = 0,
			ZIndex = z,
			Parent = field,
		})
	end

	-- The hall and its wooden floor.
	local floorLine = Physics.floor(1) - 10
	if Pictures.has("basket-court") then
		Pictures.new("basketCourt", { Name = "Court", ZIndex = 1, Parent = field })
		Kit.new("UICorner", { CornerRadius = UDim.new(0, 12), Parent = field:FindFirstChild("Court") })
	else
		local wall = box("Court", WIDE / 2, TALL / 2, WIDE, TALL, 1)
		wall.BackgroundColor3 = Color3.fromHex("1B264C")
		Kit.new("UICorner", { CornerRadius = UDim.new(0, 12), Parent = wall })
		local wood = box("Floor", WIDE / 2, (floorLine + TALL) / 2, WIDE, TALL - floorLine, 1)
		wood.BackgroundColor3 = Color3.fromHex("CF9150")
		Kit.new("UICorner", { CornerRadius = UDim.new(0, 12), Parent = wood })
		for i = 1, 9 do
			local seam = box("Plank" .. i, i * 10, (floorLine + TALL) / 2, 0.5, TALL - floorLine, 1)
			seam.BackgroundColor3 = Color3.fromHex("8C5A2B")
		end
		local key = box("Key", WIDE / 2, (floorLine + 108) / 2, 40, 108 - floorLine, 1)
		key.BackgroundColor3 = Color3.fromHex("3A5590")
		Kit.new("UIStroke", { Thickness = 2, Color = WHITE, Parent = key })
		local edge = box("Baseline", WIDE / 2, floorLine, WIDE, 0.8, 1)
		edge.BackgroundColor3 = WHITE
	end

	-- A see-through frame holding the piece `picture`, or nothing to hold yet.
	local function hoopPiece(name: string, z: number, picture: string): (Frame, boolean)
		local frame = box(name, 50, 40, 1, 1, z)
		frame.BackgroundTransparency = 1
		local drawn = Pictures.has("basket-bits")
		if drawn then
			Pictures.new(picture, { ZIndex = z, Parent = frame })
		end
		return frame, drawn
	end

	-- The hoop: post, glass board, rim in two halves and the net.
	local post = box("Post", 50, 60, 3, 40, 2)
	post.BackgroundColor3 = Color3.fromHex("39425E")
	local board, boardDrawn = hoopPiece("Backboard", 3, "basketBoard")
	local net, netDrawn = hoopPiece("Net", 9, "basketNet")
	local back = hoopPiece("RimBack", 5, "basketRimBack")
	local front = hoopPiece("RimFront", 10, "basketRimFront")
	if not boardDrawn then
		board.BackgroundTransparency = 0.45
		board.BackgroundColor3 = Color3.fromHex("CFE6FA")
		Kit.new("UIStroke", { Thickness = 3, Color = WHITE, Parent = board })
		Kit.new("UICorner", { CornerRadius = UDim.new(0, 4), Parent = board })
		local square = Kit.new("Frame", {
			Name = "Square",
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0.3, 0.5),
			Size = UDim2.fromScale(0.4, 0.43),
			ZIndex = 4,
			Parent = board,
		})
		Kit.new("UIStroke", { Thickness = 2, Color = ORANGE, Parent = square })
		for _, half in { back, front } do
			local bar = Kit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, if half == back then 0.26 else 0.74),
				Size = UDim2.fromScale(0.91, 0.34),
				BackgroundColor3 = ORANGE,
				Corner = 1,
				ZIndex = half.ZIndex,
				Parent = half,
			})
			bar.BorderSizePixel = 0
		end
	end
	if not netDrawn then
		for i = -3, 3 do
			local strand = Kit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5 + i * 0.135, 0),
				Size = UDim2.fromScale(0.035, 1),
				BackgroundColor3 = WHITE,
				Rotation = i * 6,
				ZIndex = 9,
				Parent = net,
			})
			strand.BorderSizePixel = 0
		end
		for i, wide in { 0.78, 0.62 } do
			local cord = Kit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, i * 0.38),
				Size = UDim2.fromScale(wide, 0.05),
				BackgroundColor3 = WHITE,
				ZIndex = 9,
				Parent = net,
			})
			cord.BorderSizePixel = 0
		end
	end

	local shownHoop = { x = state.hoop.x, far = state.hoop.far }
	local shownScale, hoopX, hoopY = 1, 50, 40
	-- `jolt` shakes the rim, `swing` stretches the net.
	local function hoopParts(jolt: number, swing: number)
		local x, y, s = hoopX, hoopY, shownScale
		back.Position, back.Size = at(x, y + jolt), span(22 * s, 5 * s)
		front.Position, front.Size = at(x, y + jolt), span(22 * s, 5 * s)
		net.Position = at(x, y + (6.5 + 6.5 * swing) * s + jolt)
		net.Size = span(20 * (1 - swing * 0.35) * s, 13 * (1 + swing) * s)
	end
	local function drawHoop(hoop: any)
		shownHoop = { x = hoop.x, far = hoop.far }
		hoopX, hoopY, shownScale = Physics.hoop(hoop)
		local x, y, s = hoopX, hoopY, shownScale
		local foot = Physics.floor(1) - 4
		post.Position, post.Size = at(x, (y - 12 * s + foot) / 2), span(2.6 * s, foot - y + 12 * s)
		board.Position, board.Size = at(x, y - 12 * s), span(32 * s, 22 * s)
		hoopParts(0, 0)
	end

	-- The ball: orange leather with black seams, ringed in its thrower's colour.
	local shadow = box("BallShadow", BALL_X, 124, 14, 3.4, 6)
	shadow.BackgroundColor3 = Color3.new(0, 0, 0)
	shadow.BackgroundTransparency = 0.62
	Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = shadow })
	local ball = box("Ball", BALL_X, BALL_Y, 1, 1, 12)
	ball.BackgroundTransparency = 1
	local skin = Kit.new("Frame", { Name = "Skin", Size = UDim2.fromScale(1, 1), ZIndex = 12, Parent = ball })
	skin.BackgroundTransparency = 1
	if Pictures.has("basket-bits") then
		Pictures.new("basketBall", { ZIndex = 12, Parent = skin })
		Pictures.new("basketLight", { Name = "Light", ZIndex = 13, Parent = ball })
	else
		skin.BackgroundTransparency = 0
		skin.BackgroundColor3 = ORANGE
		Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = skin })
		Kit.new("UIStroke", { Thickness = 1, Color = SEAM, Parent = skin })
		for _, size in { UDim2.fromScale(0.05, 1), UDim2.fromScale(1, 0.05) } do
			local line = Kit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = size,
				BackgroundColor3 = SEAM,
				ZIndex = 13,
				Parent = skin,
			})
			line.BorderSizePixel = 0
		end
		local curve = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.56, 0.84),
			BackgroundTransparency = 1,
			Corner = 1,
			ZIndex = 13,
			Parent = skin,
		})
		Kit.new("UIStroke", { Thickness = 1.5, Color = SEAM, Parent = curve })
	end
	local ring = Kit.new("Frame", {
		Name = "Ring",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 4, 1, 4),
		BackgroundTransparency = 1,
		Corner = 1,
		ZIndex = 14,
		Parent = ball,
	})
	local rim = Kit.new("UIStroke", { Thickness = 3, Parent = ring })

	-- Colour-blind symbols: their ball also carries a diamond.
	local mark: Frame? = nil
	if ctx.colourBlind == true then
		mark = Kit.new("Frame", {
			Name = "Mark",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.3, 0.3),
			Rotation = 45,
			Visible = false,
			ZIndex = 15,
			Theme = { BackgroundColor3 = "onColor" },
			Parent = ball,
		})
	end
	local function dress(owner: number)
		Theme.bind(rim, { Color = if owner == seat then "you" else "opp" })
		if mark then
			mark.Visible = owner ~= seat
		end
	end
	-- `size` is across in court units; behind = true once it is inside the net.
	local function placeBall(x: number, y: number, size: number, behind: boolean?, turned: number?)
		ball.Position, ball.Size = at(x, y), span(size, size)
		skin.Rotation = turned or 0
		local z = if behind then 7 else 12
		for _, thing in ball:GetDescendants() do
			if thing:IsA("GuiObject") then
				thing.ZIndex = if thing == skin or thing.Name == "" then z else z + 1
			end
		end
		ball.ZIndex = z
		ball.Visible = true
		-- the shadow comes forward or goes back with the ball, which its size tells
		local depth = math.clamp((Physics.BALL - size) / (Physics.BALL - 6), 0, 1)
		local ground = Physics.floor(depth)
		local high = math.clamp((ground - y - size / 2) / 60, 0, 0.8)
		shadow.Position = at(x, ground)
		shadow.Size = span(size * (1 - high * 0.5), size * 0.24 * (1 - high * 0.5))
		shadow.BackgroundTransparency = 0.55 + high * 0.4
		shadow.Visible = true
	end
	local function noBall()
		ball.Visible, shadow.Visible = false, false
	end

	local function restBall()
		if flying or state.done or state.turn == 0 then
			noBall()
			return
		end
		dress(state.turn)
		placeBall(BALL_X, BALL_Y, Physics.BALL)
	end

	-- Aim: an arrow from the ball, and a gauge of the strength beside it.
	local arrow = box("Aim", BALL_X, BALL_Y, 1, 1, 14)
	local head = box("AimHead", BALL_X, BALL_Y, 3.4, 3.4, 15)
	Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = head })
	for _, part in { arrow, head } do
		Theme.bind(part, { BackgroundColor3 = "accent" })
		Kit.new("UIStroke", { Thickness = 1, Theme = { Color = "edge" }, Parent = part })
		part.Visible = false
	end
	local gauge = box("Gauge", 93, 100, 5, 46, 6)
	Theme.bind(gauge, { BackgroundColor3 = "card" })
	Kit.new("UIStroke", { Thickness = 1, Theme = { Color = "edge" }, Parent = gauge })
	local fill = Kit.new("Frame", {
		Name = "Fill",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0),
		BorderSizePixel = 0,
		ZIndex = 7,
		Theme = { BackgroundColor3 = "accent" },
		Parent = gauge,
	})
	local tick = box("LastMark", 93, 100, 9, 0.8, 8)
	Theme.bind(tick, { BackgroundColor3 = "text" })
	tick.Visible = false
	gauge.Visible = false

	local function hideAim()
		arrow.Visible, head.Visible = false, false
		gauge.Visible, tick.Visible = false, false
		fill.Size = UDim2.fromScale(1, 0)
	end

	local function drawAim(aim: number, power: number)
		if power < CANCEL then
			hideAim()
			return
		end
		-- the arrow points where the ball will pass at the hoop's height
		local _, y = Physics.hoop(shownHoop)
		local tx, ty = aim * ACROSS, y - BALL_Y
		local far = math.sqrt(tx * tx + ty * ty)
		local length = 8 + power * 40
		local x1, y1 = BALL_X + tx / far * length, BALL_Y + ty / far * length
		arrow.Position = at((BALL_X + x1) / 2, (BALL_Y + y1) / 2)
		arrow.Size = UDim2.fromOffset(length * scale, math.max(3, scale * 1.4))
		arrow.Rotation = math.deg(math.atan2(y1 - BALL_Y, x1 - BALL_X))
		head.Position = at(x1, y1)
		arrow.Visible, head.Visible = true, true
		-- the strength gauge is only there while a throw is being aimed
		gauge.Visible = true
		tick.Visible = last ~= nil
		fill.Size = UDim2.fromScale(1, power)
	end

	-- Words and the two rows of throws -----------------------------------------

	local function words(name: string, size: number, align: Enum.TextXAlignment): TextLabel
		return Kit.text("", size, {
			Name = name,
			TextXAlignment = align,
			TextTruncate = Enum.TextTruncate.None,
			Parent = root,
		})
	end
	local rows: { { name: TextLabel, pips: { Frame }, frame: Frame } } = {}
	for owner = 1, 2 do
		local me = owner == seat
		local frame = Kit.group({ Name = if me then "MyRow" else "TheirRow", Parent = root })
		local name = words("Name", 15, Enum.TextXAlignment.Left)
		name.Parent = frame
		name.Size = UDim2.fromOffset(64, 22)
		name.FontFace = Theme.Title
		Theme.bind(name, { TextColor3 = if me then "you" else "opp" })
		rows[owner] = { name = name, pips = {}, frame = frame }
	end
	local count = words("Count", 14, Enum.TextXAlignment.Center)
	Theme.bind(count, { TextColor3 = "quiet" })

	local said = words("Said", 22, Enum.TextXAlignment.Center)
	said.FontFace = Theme.Title
	said.AnchorPoint = Vector2.new(0.5, 0.5)
	said.ZIndex = 20
	local hint = words("Hint", 13, Enum.TextXAlignment.Center)
	hint.AnchorPoint = Vector2.new(0.5, 0.5)
	hint.ZIndex = 20
	Theme.bind(hint, { TextColor3 = "onColor" })
	hint.TextStrokeTransparency = 0.4
	said.TextStrokeTransparency = 0.3

	local thrownHere = false

	local function canThrow(): boolean
		return mine and state.turn == seat and not flying and not awaiting and not state.done
	end
	local function showHint()
		hint.Text = if canThrow() and not thrownHere then "Drag up to throw" else ""
	end

	local rowWide = 200
	local function showScore()
		local total = math.max(state.balls, #state.shots[1], #state.shots[2])
		local step = math.min(18, (rowWide - 68) / total)
		for owner = 1, 2 do
			local row = rows[owner]
			row.name.Text = `{if owner == seat then "You" else "Them"} {state.score[owner]}`
			for i = 1, math.max(total, #row.pips) do
				local pip = row.pips[i]
				if not pip then
					pip = Kit.new("Frame", {
						Name = "Pip" .. i,
						AnchorPoint = Vector2.new(0.5, 0.5),
						Corner = if owner == seat then 100 else 3,
						Theme = { BackgroundColor3 = if owner == seat then "you" else "opp" },
						Parent = row.frame,
					})
					Kit.new("UIStroke", {
						Thickness = 1,
						Theme = { Color = if owner == seat then "you" else "opp" },
						Parent = pip,
					})
					row.pips[i] = pip
				end
				pip.Visible = i <= total
				pip.Position = UDim2.fromOffset(68 + (i - 0.5) * step, 11)
				pip.Size = UDim2.fromOffset(step - 3, step - 3)
				local made = state.shots[owner][i]
				-- filled: in. empty outline: missed. faint: still to come.
				pip.BackgroundTransparency = if made then 0 else 1
				local stroke = pip:FindFirstChildOfClass("UIStroke") :: UIStroke
				stroke.Transparency = if made == nil then 0.75 else 0
			end
		end
		local pair = state.taken // 2 + 1
		count.Text = if state.done
			then ""
			elseif pair > state.balls then "Level: one more each"
			else `Ball {pair} of {state.balls}`
	end

	local function refresh()
		showScore()
		drawHoop(state.hoop)
		restBall()
		showHint()
	end

	-- Flight ------------------------------------------------------------------

	local function still(run: number): boolean
		return alive and generation == run
	end
	-- Runs `draw` with u from 0 to 1. False if abandoned.
	local function over(seconds: number, run: number, draw: (u: number) -> ()): boolean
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

	local function fly(owner: number, event: any)
		local run = generation
		flying = true
		hideAim()
		said.Text = ""
		showHint()
		drawHoop(event.hoop)
		dress(owner)
		local path = Physics.path(event.hoop, event.aim, event.power)
		local function say()
			said.Text = SAID[path.how] or ""
			Theme.bind(said, { TextColor3 = if path.made then "good" else "onColor" })
			Sound.play(if path.made then "good" else "tap", if path.made then "swish" else nil)
		end
		Sound.play("place", "whoosh")
		if Motion.reduced() then
			local first = path.legs[1]
			placeBall(
				if path.made then path.hx else first.x,
				if path.made then path.hy + 8 * path.s else first.y,
				first.size,
				path.made
			)
			say()
			task.wait(0.9)
		else
			-- what the ball has met so far, and when the rim and the net last moved
			local reached, told = 1, false
			local jolted, swung = -1, -1
			local began = os.clock()
			local turned = 0
			while still(run) do
				local t = os.clock() - began
				local x, y, size, behind, leg = Physics.at(path, math.min(t, path.time))
				while reached < leg or (t >= path.time and reached == leg) do
					local hit = path.legs[reached].hit
					if hit == "rim" then
						jolted = t
						Sound.play("tap", "clang")
					elseif hit == "board" then
						Sound.play("tap", "rail")
					elseif hit == "net" then
						swung = t
					end
					-- the verdict lands as the ball goes through, or first hits the floor
					if not told and (hit == "net" or hit == "floor") then
						told = true
						say()
					end
					reached += 1
				end
				-- backspin, slowing once it is on the floor
				turned = -520 * math.min(t, 1.6) - 120 * math.max(0, t - 1.6)
				placeBall(x, y, size, behind, turned)
				local jolt = if jolted >= 0 and t - jolted < 0.3
					then math.sin((t - jolted) * 50) * (0.3 - (t - jolted)) * 4
					else 0
				local swing = if swung >= 0 and t - swung < 0.45
					then math.sin((t - swung) * 16) * (0.45 - (t - swung)) * 0.8
					else 0
				hoopParts(jolt, swing)
				if t >= path.time then
					break
				end
				task.wait()
			end
		end
		if still(run) then
			task.wait(0.1)
		end
		if still(run) then
			hoopParts(0, 0)
			said.Text = ""
			flying = false
		end
	end

	-- Their aim before their throw: what they did, or else (the CPU) the arrow
	-- drawn out to the strength used.
	local function watch(events: { Types.Event }, event: any)
		local run = generation
		local function current(): boolean
			return still(run)
		end
		flying = true
		showHint()
		drawHoop(event.hoop)
		dress(event.seat)
		placeBall(BALL_X, BALL_Y, Physics.BALL)
		local shown = Replay.play("Basketball", events, current, function(sample)
			drawAim(sample[1] / 1000, sample[2] / 1000)
		end)
		if not shown and current() then
			if Motion.reduced() then
				drawAim(event.aim, event.power)
				task.wait(0.4)
			else
				over(0.4, run, function(u)
					drawAim(event.aim, event.power * u)
				end)
			end
		end
		if current() then
			hideAim()
			flying = false
		end
	end

	-- Input -------------------------------------------------------------------

	local pad = Kit.new("TextButton", {
		Name = "Touch",
		Text = "",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 30,
		Parent = root,
	})
	local held: InputObject? = nil
	local pressAt = Vector2.zero
	local shot = { aim = 0, power = 0 }

	local function point(input: InputObject): Vector2
		return Vector2.new(input.Position.X, input.Position.Y)
	end
	local function drag(to: Vector2)
		local v = (to - pressAt) / scale
		if v.Y > -0.3 * v.Magnitude or v.Magnitude == 0 then
			shot.aim, shot.power = 0, 0 -- dragged back down: not a throw
			hideAim()
			return
		end
		local _, y = Physics.hoop(shownHoop)
		shot.aim = math.clamp(v.X / -v.Y * (BALL_Y - y) / ACROSS, -1, 1)
		shot.power = math.clamp(v.Magnitude / PULL, 0, 1)
		drawAim(shot.aim, shot.power)
		recorder.add(os.clock(), { shot.aim * 1000, shot.power * 1000 })
	end
	local function drop()
		held = nil
		shot.power = 0
		hideAim()
	end

	maid:add(pad.InputBegan:Connect(function(input: InputObject)
		local source = input.UserInputType
		if held or not canThrow() then
			return
		end
		if source == Enum.UserInputType.MouseButton1 or source == Enum.UserInputType.Touch then
			held, pressAt, shot.power = input, point(input), 0
		end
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
		local aim, power = shot.aim, shot.power
		drop()
		if not canThrow() or power < CANCEL then
			return
		end
		local action = {
			n = state.taken,
			aim = aim,
			power = power,
			watch = recorder.take({ aim * 1000, power * 1000 }),
		}
		awaiting, thrownHere, last = true, true, power
		tick.Position = at(93, 123 - 46 * power)
		task.spawn(fly, seat, { hoop = state.hoop, aim = aim, power = power })
		ctx.act(action)
	end))

	-- Layout ------------------------------------------------------------------

	local function layout()
		local size = root.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		scale = math.min(size.X / WIDE, (size.Y - HEAD) / TALL)
		local w, h = math.floor(scale * WIDE), math.floor(scale * TALL)
		local top = math.max(0, (size.Y - h - HEAD) // 2)
		rowWide = math.max(w, math.min(size.X, 300))
		local left = (size.X - rowWide) // 2
		for owner = 1, 2 do
			local frame = rows[owner].frame
			frame.Position = UDim2.fromOffset(left + 4, top + (if owner == seat then 0 else 22))
			frame.Size = UDim2.fromOffset(rowWide - 4, 22)
		end
		field.Size = UDim2.fromOffset(w, h)
		field.Position = UDim2.fromOffset(size.X // 2, top + HEAD)
		count.Position = UDim2.fromOffset(0, top + 44)
		count.Size = UDim2.fromOffset(size.X, 18)
		said.Position = UDim2.fromOffset(size.X // 2, top + HEAD + math.floor(scale * 72))
		said.Size = UDim2.fromOffset(size.X, 30)
		hint.Position = UDim2.fromOffset(size.X // 2, top + HEAD + math.floor(scale * 126))
		hint.Size = UDim2.fromOffset(size.X, 18)
		drop()
		showScore()
	end

	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()
	task.defer(function()
		if alive then
			layout()
		end
	end)
	refresh()

	local function update(value: any, events: { Types.Event })
		for _, event in events do
			if event.kind == "resync" then
				generation += 1
				flying, awaiting = false, false
				said.Text = ""
				recorder.clear()
				drop()
				state = value
				refresh()
				return
			end
		end
		for _, event in events do
			if event.kind ~= "shot" then
				continue
			end
			if event.seat == seat and awaiting then
				while flying and alive do
					task.wait()
				end
				awaiting = false
			else
				drop()
				if event.seat ~= seat then
					watch(events, event)
					if not alive then
						return
					end
				end
				fly(event.seat :: number, event)
			end
			if not alive then
				return
			end
		end
		state = value
		showScore()
		-- the hoop slides to its next place
		local from, to = shownHoop, state.hoop
		if (from.x ~= to.x or from.far ~= to.far) and not Motion.reduced() then
			flying = true
			noBall()
			local run = generation
			if
				not over(0.4, run, function(u)
					drawHoop({ x = from.x + (to.x - from.x) * u, far = from.far + (to.far - from.far) * u })
				end)
			then
				return
			end
			flying = false
		end
		refresh()
	end

	return {
		update = update,
		setTurn = function(value: boolean)
			mine = value
			if not value then
				drop()
			end
			if not flying then
				restBall()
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
