--!strict
-- Brick Breaker Race. My ball is played here with the same Rules the server runs,
-- so where it goes never waits for the network. Theirs is shown small on top, a
-- moment late, so that news of their catches arrives before it is needed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.BrickBreaker.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local W, H = Rules.W, Rules.H
local ROW: { Theme.Token } = { "brand", "good", "accent", "near", "brand", "good" }
local BEHIND = 0.35 -- how late theirs is shown
local STRIP = 76 -- pixels kept for theirs

local View = {}

local function copy(from: any): Rules.Player
	local out = table.clone(from)
	out.wall = table.clone(from.wall)
	out.from = table.clone(from.from)
	return out
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat, other = ctx.seat, 3 - ctx.seat
	local state: any = ctx.state
	local alive, mine = true, false
	local solo: boolean = state.solo == true
	local top = if solo then 0 else STRIP -- practice has no rival wall
	local me = copy(state.players[seat])
	local them = copy(state.players[other])
	local before: Rules.Player? = nil -- their last flight, until the new one begins
	local pending = 0

	local root = maid:add(Kit.group({ Name = "BrickBreaker", Parent = ctx.parent }))

	-- Theirs -------------------------------------------------------------------
	local strip = Kit.group({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(172, STRIP - 6),
		Visible = not solo,
		Parent = root,
	})
	local rival = Kit.new("Frame", {
		Name = "Rival",
		Size = UDim2.fromOffset(92, STRIP - 6),
		Corner = 10,
		Theme = { BackgroundColor3 = "card" },
		Parent = strip,
	})
	Kit.new("UIStroke", { Thickness = 2, Theme = { Color = "opp" }, Parent = rival })
	local small =
		Kit.group({ Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 1, -8), Parent = rival })
	local theirBricks: { Frame } = {}
	for i = 1, Rules.COLS * Rules.ROWS do
		local row, col = (i - 1) // Rules.COLS, (i - 1) % Rules.COLS
		theirBricks[i] = Kit.new("Frame", {
			Position = UDim2.fromScale(col / Rules.COLS, (Rules.TOP + row * Rules.BRICK) / H),
			Size = UDim2.new(1 / Rules.COLS, -1, Rules.BRICK / H, -1),
			Theme = { BackgroundColor3 = "opp" },
			Parent = small,
		})
	end
	local theirBall = Kit.new("Frame", {
		Name = "TheirBall",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(5, 5),
		Corner = 1,
		ZIndex = 2,
		Theme = { BackgroundColor3 = "text" },
		Parent = small,
	})
	local theirPaddle = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.new(Rules.PADDLE / W, 0, 0, 3),
		Theme = { BackgroundColor3 = "opp" },
		Parent = small,
	})
	local who = Kit.text("Them", 14, {
		Name = "Who",
		Position = UDim2.fromOffset(100, 0),
		Size = UDim2.fromOffset(72, STRIP - 6),
		Theme = { TextColor3 = "opp" },
		Parent = strip,
	})

	-- Mine ----------------------------------------------------------------------
	local area = Kit.group({
		Position = UDim2.fromOffset(0, top),
		Size = UDim2.new(1, 0, 1, -top),
		Parent = root,
	})
	local field = Kit.new("Frame", {
		Name = "Field",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Corner = 12,
		ClipsDescendants = true,
		BackgroundColor3 = Color3.fromHex("1B1450"), -- a night arcade, in both themes
		Parent = area,
	})
	Kit.new("UIAspectRatioConstraint", { AspectRatio = W / H, Parent = field })
	Kit.outline(field)

	local bricks: { Frame } = {}
	local dying: { [number]: number } = {} -- brick -> age
	for i = 1, Rules.COLS * Rules.ROWS do
		local row, col = (i - 1) // Rules.COLS, (i - 1) % Rules.COLS
		bricks[i] = Kit.new("Frame", {
			Name = "Brick",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((col + 0.5) / Rules.COLS, (Rules.TOP + (row + 0.5) * Rules.BRICK) / H),
			Corner = 4,
			Theme = { BackgroundColor3 = ROW[row + 1] },
			Parent = field,
		})
		Kit.new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 205)),
			Parent = bricks[i],
		})
	end
	local function whole(i: number)
		dying[i] = nil
		bricks[i].Size = UDim2.new(1 / Rules.COLS, -3, Rules.BRICK / H, -3)
		bricks[i].BackgroundTransparency = 0
		bricks[i].Visible = me.wall[i]
	end
	local paddle = Kit.new("Frame", {
		Name = "Paddle",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromScale(Rules.PADDLE / W, 3.5 / H),
		Corner = 1,
		Theme = { BackgroundColor3 = "you" },
		Parent = field,
	})
	local ball = Kit.new("Frame", {
		Name = "Ball",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(2 * Rules.R / W, 2 * Rules.R / H),
		Corner = 1,
		ZIndex = 3,
		BackgroundColor3 = Color3.fromHex("FFF3C4"),
		Parent = field,
	})
	local note = Kit.text("Drag to move", 16, {
		Name = "Note",
		Position = UDim2.fromScale(0, 0.62),
		Size = UDim2.fromScale(1, 0.1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Color3.fromHex("C9BEF7"),
		Parent = field,
	})

	local x, target = W / 2, W / 2
	local lost: { x: number, t: number }? = nil
	local held = 0 -- arrow keys

	local function adopt()
		me = copy(state.players[seat])
		pending = 0
		x = me.paddle
		target = x
		for i in bricks do
			whole(i)
		end
	end

	local function break_(ids: { number })
		for _, i in ids do
			if Motion.reduced() then
				bricks[i].Visible = false
			else
				dying[i] = 0
			end
		end
		if #ids > 0 then
			Sound.play("place", "brick")
		end
	end

	local function step(dt: number)
		local now = ctx.now()
		if mine then
			target = math.clamp(target + held * Rules.MOVE * dt, Rules.PADDLE / 2, W - Rules.PADDLE / 2)
			local most = Rules.MOVE * math.min(dt, 0.1)
			x += math.clamp(target - x, -most, most)
		end
		paddle.Position = UDim2.fromScale(x / W, Rules.LINE / H)

		-- my ball
		if mine and me.cleared < 0 and not state.over then
			break_(Rules.count(me, state.total, math.min(now, Rules.duration)))
			local down = me.t0 + Rules.flight(me, state.total).time
			if now >= down and down <= Rules.duration then
				local n, at = me.n, Rules.flight(me, state.total).x
				local hits, caught = Rules.land(me, state.seed, state.total, x)
				break_(hits)
				if caught then
					Sound.play("tap", "bounce")
				else
					lost = { x = at, t = down }
					Sound.play("bad")
					Motion.shake(field)
				end
				pending += 1
				ctx.act({ n = n, x = x })
			end
		end
		local fall = lost
		if fall and now < fall.t + 0.3 then
			ball.Visible = true
			ball.Position = UDim2.fromScale(fall.x / W, (Rules.LINE + (now - fall.t) * 60) / H)
		elseif me.cleared >= 0 or now < me.t0 then
			-- waiting to be served
			ball.Visible = me.cleared < 0
			ball.Position = UDim2.fromScale(me.x0 / W, (Rules.LINE - Rules.R) / H)
		else
			lost = nil
			ball.Visible = true
			local bx, by = Rules.at(Rules.flight(me, state.total), now - me.t0)
			ball.Position = UDim2.fromScale(bx / W, by / H)
		end
		for i, age in dying do
			local t = (age + dt) / 0.18
			if t >= 1 then
				dying[i] = nil
				bricks[i].Visible = false
			else
				dying[i] = age + dt
				bricks[i].Size =
					UDim2.new((1 + t * 0.3) / Rules.COLS, -3, (1 + t * 0.3) * Rules.BRICK / H, -3)
				bricks[i].BackgroundTransparency = t
			end
		end

		-- theirs
		local shown = now - BEHIND
		local view = them
		local old = before
		if old and shown < them.t0 then
			view = old
		end
		local flight = Rules.flight(view, state.total)
		local at = math.clamp(shown - view.t0, 0, flight.time)
		local left = table.clone(view.from)
		for _, hit in flight.hits do
			if hit.t <= at and shown >= view.t0 then
				left[hit.i] = false
			end
		end
		for i, brick in theirBricks do
			brick.Visible = left[i]
		end
		local bx, by = Rules.at(flight, at)
		theirBall.Position = UDim2.fromScale(bx / W, by / H)
		local px = theirPaddle.Position.X.Scale
		local toward = if at > flight.time * 0.5 then flight.x else view.paddle
		px += (toward / W - px) * math.min(1, dt * 8)
		theirPaddle.Position = UDim2.fromScale(px, Rules.LINE / H)

		note.Visible = me.cleared >= 0 or (not solo and them.cleared >= 0) or state.over or now < 4
		note.Text = if me.cleared >= 0
			then "Wall cleared!"
			elseif not solo and them.cleared >= 0 then "They cleared theirs"
			elseif state.over then "Time!"
			else "Drag to move"
		local count = 0
		for i in theirBricks do
			count += if left[i] then 1 else 0
		end
		who.Text = `Them\n{count} left`
	end

	-- Input --------------------------------------------------------------------
	local zone = Kit.new("TextButton", {
		Name = "Zone",
		BackgroundTransparency = 1,
		Text = "",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 10,
		Parent = root,
	})
	local dragging: InputObject? = nil
	local function point(at: Vector3)
		local wide = field.AbsoluteSize.X
		if wide > 0 then
			target = math.clamp(
				(at.X - field.AbsolutePosition.X) / wide * W,
				Rules.PADDLE / 2,
				W - Rules.PADDLE / 2
			)
		end
	end
	maid:add(zone.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			dragging = input
			point(input.Position)
		end
	end))
	maid:add(UserInputService.InputChanged:Connect(function(input: InputObject)
		-- a mouse steers without being held down
		if input.UserInputType == Enum.UserInputType.MouseMovement or (dragging and input == dragging) then
			point(input.Position)
		end
	end))
	maid:add(UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == dragging then
			dragging = nil
		end
	end))
	local function key(code: Enum.KeyCode): number
		return if code == Enum.KeyCode.Left or code == Enum.KeyCode.A then -1 else 1
	end
	Keys.bind(maid, { Enum.KeyCode.Left, Enum.KeyCode.A, Enum.KeyCode.Right, Enum.KeyCode.D }, function(code)
		held = key(code)
	end, function(code)
		if held == key(code) then
			held = 0
		end
	end)

	adopt()
	theirPaddle.Position = UDim2.fromScale(0.5, Rules.LINE / H)
	step(0)
	maid:add(RunService.Heartbeat:Connect(step))

	local function update(value: any, events: { Types.Event })
		local old = them
		state = value
		ctx.state = value
		them = copy(state.players[other])
		if them.n ~= old.n then
			before = old
		end
		for _, event in events do
			if event.kind == "resync" then
				adopt()
				return
			elseif event.kind == "land" and event.seat == seat then
				pending = math.max(0, pending - 1)
			end
		end
		local real = state.players[seat]
		if pending == 0 and (real.n > me.n or (real.n == me.n and math.abs(real.t0 - me.t0) > 0.01)) then
			adopt()
		end
		if state.over then
			for _, hits in { Rules.count(me, state.total, Rules.duration) } do
				break_(hits)
			end
			Motion.wait(0.6)
		end
	end

	return {
		update = function(value: any, events: { Types.Event })
			if alive then
				update(value, events)
			end
		end,
		setTurn = function(value: boolean)
			mine = value
			held = 0
		end,
		destroy = function()
			alive = false
			maid:clean()
		end,
	}
end

return View
