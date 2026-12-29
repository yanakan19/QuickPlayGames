--!strict
-- Basketball seen from behind the thrower. Drag up and let go: the drag points
-- where the ball goes and its length is how hard. Every throw is flown here, with
-- the judging the server uses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Replay = require(script.Parent.Replay)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.Basketball.Rules)
local Types = require(ReplicatedStorage.Shared.Types)
local Watch = require(ReplicatedStorage.Shared.Watch)

local WIDE, TALL = 100, 130 -- court units shown
local HEAD = 50 -- the two rows of shots
local BALL_X, BALL_Y = 50, 112
local ACROSS = 40 -- court units from the middle to aim 1
local PULL = 60 -- court units of drag for the hardest throw
local CANCEL = 0.12 -- a weaker drag than this is a change of mind
local RIM_WIDE = 20 -- the rim of the nearest hoop
local FLIGHT = 1
local AFTER = 0.55
local ORANGE = Color3.fromHex("F5821F")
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

	local floor = box("Floor", 50, 111, 100, 38, 1)
	Theme.bind(floor, { BackgroundColor3 = "well" })
	Kit.new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = floor })

	-- The hoop: post, board, the square on it, rim and net.
	local post = box("Post", 50, 60, 3, 40, 2)
	Theme.bind(post, { BackgroundColor3 = "quiet" })
	local board = box("Backboard", 50, 30, 32, 22, 3)
	board.BackgroundColor3 = WHITE
	Kit.new("UIStroke", { Thickness = 2, Theme = { Color = "text" }, Parent = board })
	Kit.new("UICorner", { CornerRadius = UDim.new(0, 4), Parent = board })
	local square = box("Square", 50, 34, 13, 10, 4)
	square.BackgroundTransparency = 1
	Kit.new("UIStroke", { Thickness = 2, Color = ORANGE, Parent = square })
	local net: { Frame } = {}
	for i = 1, 5 do
		net[i] = box("Net" .. i, 50, 46, 0.7, 11, 9)
		Theme.bind(net[i], { BackgroundColor3 = "quiet" })
	end
	local band = box("NetBand", 50, 48, 10, 0.7, 9)
	Theme.bind(band, { BackgroundColor3 = "quiet" })
	local back = box("RimBack", 50, 39, RIM_WIDE, 1.2, 5)
	local front = box("RimFront", 50, 41.5, RIM_WIDE, 1.8, 10)
	for _, part in { back, front } do
		part.BackgroundColor3 = ORANGE
		Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = part })
	end

	-- Where a hoop is drawn: its rim's middle and how big (farther is higher and smaller).
	local function seen(hoop: any): (number, number, number)
		return BALL_X + hoop.x * ACROSS, 52 - 18 * hoop.far, 1 - 0.3 * hoop.far
	end
	local shownHoop = { x = state.hoop.x, far = state.hoop.far }
	local function drawHoop(hoop: any)
		shownHoop = { x = hoop.x, far = hoop.far }
		local x, y, s = seen(hoop)
		post.Position, post.Size = at(x, (y + 92) / 2), span(2.5 * s, 92 - y)
		board.Position, board.Size = at(x, y - 12 * s), span(32 * s, 22 * s)
		square.Position, square.Size = at(x, y - 7 * s), span(13 * s, 10 * s)
		back.Position, back.Size = at(x, y - 1.2 * s), span(RIM_WIDE * s, 1.2 * s)
		front.Position, front.Size = at(x, y + 1.2 * s), span(RIM_WIDE * s, 1.8 * s)
		for i, strand in net do
			local side = (i - 3) / 2
			strand.Position = at(x + side * 7.4 * s, y + 7 * s)
			strand.Size = span(0.7 * s, 11 * s)
			strand.Rotation = side * 14
		end
		band.Position, band.Size = at(x, y + 8 * s), span(14 * s, 0.7 * s)
	end

	-- The ball: yours blue, theirs coral; with colour-blind symbols, a dot and a diamond.
	local ball = box("Ball", BALL_X, BALL_Y, 1, 1, 12)
	ball.BackgroundTransparency = 1
	local skin = Kit.new("Frame", { Size = UDim2.fromScale(1, 1), Corner = 100, ZIndex = 12, Parent = ball })
	Kit.new("UIStroke", { Thickness = 2, Color = WHITE, Parent = skin })
	local mark = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.28, 0.28),
		BackgroundColor3 = WHITE,
		ZIndex = 13,
		Parent = ball,
	})
	local round = Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = mark })

	if ctx.colourBlind ~= true then
		mark.BackgroundColor3 = Color3.new()
		mark.BackgroundTransparency = 0.82
	end
	local function dress(owner: number)
		local me = owner == seat
		local plain = me or ctx.colourBlind ~= true
		Theme.bind(skin, { BackgroundColor3 = if me then "you" else "opp" })
		mark.Rotation = if plain then 0 else 45
		round.CornerRadius = UDim.new(if plain then 1 else 0, 0)
	end
	-- `size` is across in court units; behind = true once it is falling through the hoop.
	local function placeBall(x: number, y: number, size: number, behind: boolean?)
		ball.Position, ball.Size = at(x, y), span(size, size)
		local z = if behind then 7 else 12
		ball.ZIndex, skin.ZIndex, mark.ZIndex = z, z, z + 1
		ball.Visible = true
	end

	local function restBall()
		if flying or state.done or state.turn == 0 then
			ball.Visible = false
			return
		end
		dress(state.turn)
		placeBall(BALL_X, BALL_Y, 15)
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

	local function hideAim()
		arrow.Visible, head.Visible = false, false
		fill.Size = UDim2.fromScale(1, 0)
	end

	local function drawAim(aim: number, power: number)
		if power < CANCEL then
			hideAim()
			return
		end
		-- the arrow points where the ball will pass at the hoop's height
		local _, y = seen(shownHoop)
		local tx, ty = aim * ACROSS, y - BALL_Y
		local far = math.sqrt(tx * tx + ty * ty)
		local length = 8 + power * 40
		local x1, y1 = BALL_X + tx / far * length, BALL_Y + ty / far * length
		arrow.Position = at((BALL_X + x1) / 2, (BALL_Y + y1) / 2)
		arrow.Size = UDim2.fromOffset(length * scale, math.max(3, scale * 1.4))
		arrow.Rotation = math.deg(math.atan2(y1 - BALL_Y, x1 - BALL_X))
		head.Position = at(x1, y1)
		arrow.Visible, head.Visible = true, true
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
	Theme.bind(hint, { TextColor3 = "quiet" })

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
		local how, across, deep = Rules.judge(event.hoop, event.aim, event.power)
		local made = Rules.scores(how)
		local hx, hy, s = seen(event.hoop)
		local rim = RIM_WIDE * s / 2
		local size = 9 * s
		-- where the ball arrives: inside the rim when it scores, on it or past it when not
		local ex = hx + across * rim * 0.62
		local ey = hy - 1
		if how == "board" then
			ex, ey = hx + across * rim * 0.4, hy - 9 * s
		elseif how == "short" then
			ey = hy + math.min(-deep * 5, 24)
		elseif how == "long" then
			ex, ey = hx + across * rim * 0.3, hy - math.min(5 + deep * 2.5, 18) * s
		end
		if how == "left" or how == "right" then
			ex = hx + math.clamp(across * rim * 0.62, -36, 36)
		end
		Sound.play("place")
		if Motion.reduced() then
			placeBall(if made then hx else ex, if made then hy + 8 * s else ey, size, made)
			task.wait(FLIGHT)
		else
			if
				not over(FLIGHT, run, function(u)
					placeBall(
						BALL_X + (ex - BALL_X) * u,
						BALL_Y + (ey - BALL_Y) * u - 34 * 4 * u * (1 - u),
						15 + (size - 15) * u,
						false
					)
				end)
			then
				return
			end
		end
		if not still(run) then
			return
		end
		said.Text = SAID[how] or ""
		Theme.bind(said, { TextColor3 = if made then "good" else "quiet" })
		Sound.play(if made then "good" else "tap")
		if Motion.reduced() then
			task.wait(AFTER)
		elseif made then
			over(AFTER, run, function(u)
				-- off the board first if it went that way, then down through the net
				local t = math.min(u * 2, 1)
				local x, y = ex + (hx - ex) * t, ey + (hy - ey) * t
				if u > 0.5 then
					y = hy + (u - 0.5) * 34 * s
				end
				placeBall(x, y, size, u > 0.45)
			end)
		else
			local away = if across < 0 then -1 else 1
			over(AFTER, run, function(u)
				placeBall(
					ex + away * u * (if how == "short" then 4 else 14),
					ey + (100 - ey) * u * u - 8 * 4 * u * (1 - u),
					size + u * 3,
					false
				)
			end)
		end
		if still(run) then
			task.wait(0.35)
		end
		if still(run) then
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
		placeBall(BALL_X, BALL_Y, 15)
		local shown = Replay.play("Basketball", events, current, function(sample)
			drawAim(sample[1] / 1000, sample[2] / 1000)
		end)
		if not shown and current() then
			if Motion.reduced() then
				drawAim(event.aim, event.power)
				task.wait(0.6)
			else
				over(0.6, run, function(u)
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
		local _, y = seen(shownHoop)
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
		tick.Visible = true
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
			ball.Visible = false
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
