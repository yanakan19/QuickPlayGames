--!strict
-- Lane Dodger: one road, seen from above. Theirs is the see-through car: the same
-- blocks come down on both, so it can be drawn on the same road.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.LaneDodger.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local CAR_Y = 0.83 -- where the car sits, down the road
local SPEED = 0.42 -- road lengths a second
local BEHIND = 0.3 -- how late theirs is shown
local ROWS = 9 -- rows that can be on the road at once

local View = {}

type Car = { frame: Frame, x: number }

local function copy(from: any): Rules.Player
	local out = table.clone(from)
	out.moves = table.clone(from.moves)
	return out
end

local function middle(lane: number): number
	return (lane - 0.5) / Rules.LANES
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat, other = ctx.seat, 3 - ctx.seat
	local state: any = ctx.state
	local seed: number = state.seed
	local alive, mine = true, false
	local me = copy(state.players[seat])
	local pending = 0
	local crashAge = 9
	local travelled = 0

	local root = maid:add(Kit.group({ Name = "LaneDodger", Parent = ctx.parent }))
	local road = Kit.new("Frame", {
		Name = "Board",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Corner = 12,
		ClipsDescendants = true,
		Theme = { BackgroundColor3 = "well" },
		Parent = root,
	})
	Kit.new("UIAspectRatioConstraint", { AspectRatio = 0.75, Parent = road })
	Kit.outline(road)

	local dashes: { Frame } = {}
	for i = 1, (Rules.LANES - 1) * 7 do
		dashes[i] = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, 4, 0.07, 0),
			Corner = 2,
			Theme = { BackgroundColor3 = "line" },
			Parent = road,
		})
	end

	-- A barrier: dark, with two slanted stripes, so it reads without colour.
	local blocks: { { Frame } } = {}
	for row = 1, ROWS do
		blocks[row] = {}
		for lane = 1, Rules.LANES do
			local block = Kit.new("Frame", {
				Name = "Barrier",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromScale(0.27, 0.06),
				Corner = 6,
				ZIndex = 2,
				Visible = false,
				Theme = { BackgroundColor3 = "ink" },
				Parent = road,
			})
			for _, at in { 0.28, 0.68 } do
				Kit.new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(at, 0.5),
					Size = UDim2.fromScale(0.14, 0.7),
					Rotation = 20,
					ZIndex = 3,
					Theme = { BackgroundColor3 = "accent" },
					Parent = block,
				})
			end
			blocks[row][lane] = block
		end
	end

	local function car(name: string, token: Theme.Token, fade: number, z: number): Car
		local frame = Kit.new("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, CAR_Y),
			Size = UDim2.fromScale(0.19, 0.11),
			Corner = 10,
			ZIndex = z,
			BackgroundTransparency = fade,
			Theme = { BackgroundColor3 = token },
			Parent = road,
		})
		for _, part in { { 0.5, 0.3, 0.7, 0.22 }, { 0.5, 0.8, 0.6, 0.14 } } do
			Kit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(part[1], part[2]),
				Size = UDim2.fromScale(part[3], part[4]),
				Corner = 3,
				ZIndex = z,
				BackgroundTransparency = fade,
				Theme = { BackgroundColor3 = "card" },
				Parent = frame,
			})
		end
		return { frame = frame, x = 0.5 }
	end
	local ghost = car("TheirCar", "opp", 0.55, 4)
	local own = car("MyCar", "you", 0, 5)

	local note = Kit.text("", 20, {
		Name = "Note",
		Position = UDim2.fromScale(0, 0.3),
		Size = UDim2.fromScale(1, 0.1),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Theme.Title,
		ZIndex = 8,
		Parent = road,
	})

	local function steer(car_: Car, lane: number, dt: number)
		local blend = if Motion.reduced() then 1 else math.min(1, dt * 20)
		local was = car_.x
		car_.x += (middle(lane) - car_.x) * blend
		car_.frame.Position = UDim2.fromScale(car_.x, CAR_Y)
		car_.frame.Rotation = if Motion.reduced() then 0 else math.clamp((car_.x - was) * 220, -14, 14)
	end

	local function step(dt: number)
		local now = math.max(0, ctx.now())
		local them: Rules.Player = state.players[other]
		if mine and not me.out and not state.over then
			local _, crashed = Rules.advance(me, seed, now)
			if crashed then
				crashAge = 0
				Sound.play("bad")
				Motion.shake(road)
			end
		end
		-- the road stands where the crash was
		local at = if me.out then Rules.time(me.passed + 1) else math.min(now, Rules.duration)
		if not me.out and not state.over then
			travelled = at
		end
		local first = 1
		while Rules.time(first) < travelled - 0.6 do
			first += 1
		end
		for row = 1, ROWS do
			local i = first + row - 1
			local y = CAR_Y - (Rules.time(i) - travelled) * SPEED
			local blocked = Rules.row(seed, i)
			for lane, block in blocks[row] do
				block.Visible = blocked[lane] and y > -0.1 and y < 1.1
				block.Position = UDim2.fromScale(middle(lane), y)
			end
		end
		local scroll = if Motion.reduced() then 0 else (travelled * SPEED) % (1 / 6)
		for i, dash in dashes do
			local line = (i - 1) % (Rules.LANES - 1) + 1
			local n = (i - 1) // (Rules.LANES - 1)
			dash.Position = UDim2.fromScale(line / Rules.LANES, (n - 0.5) / 6 + scroll)
		end

		steer(own, Rules.laneAt(me, now), dt)
		crashAge += dt
		own.frame.Rotation += if me.out then math.min(1, crashAge / 0.3) * 35 else 0

		-- theirs stays where it crashed, falling away down the road
		local theirAt = now - BEHIND
		steer(ghost, Rules.laneAt(them, if them.out then Rules.time(them.passed + 1) else theirAt), dt)
		if them.out then
			local y = CAR_Y + math.max(0, travelled - Rules.time(them.passed + 1)) * SPEED
			ghost.frame.Position = UDim2.fromScale(ghost.x, y)
			ghost.frame.Rotation = -35
		end

		note.Text = if state.over
			then "Time!"
			elseif me.out then "Crashed!"
			elseif them.out then "They crashed!"
			elseif now < 3 then "Tap left or right"
			else ""
		if them.out and not me.out and me.passed > them.passed then
			note.Text = "You are further!"
		end
	end

	local function move(way: number)
		local now = ctx.now()
		if not mine or me.out or state.over or now < 0 or now > Rules.duration then
			return
		end
		local last = me.moves[#me.moves]
		local lane = (if last then last.lane else me.lane) + way
		if lane < 1 or lane > Rules.LANES or (last and now < last.at + 0.05) then
			return
		end
		table.insert(me.moves, { at = now, lane = lane })
		Sound.play("tap")
		pending += 1
		ctx.act({ at = now, lane = lane })
	end

	local zone = Kit.new("TextButton", {
		Name = "Zone",
		BackgroundTransparency = 1,
		Text = "",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 10,
		Parent = root,
	})
	maid:add(zone.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			move(if input.Position.X < zone.AbsolutePosition.X + zone.AbsoluteSize.X / 2 then -1 else 1)
		end
	end))
	Keys.bind(maid, { Enum.KeyCode.Left, Enum.KeyCode.A, Enum.KeyCode.Right, Enum.KeyCode.D }, function(code)
		move(if code == Enum.KeyCode.Left or code == Enum.KeyCode.A then -1 else 1)
	end)

	local function adopt()
		me = copy(state.players[seat])
		pending = 0
		local last = me.moves[#me.moves]
		own.x = middle(if last then last.lane else me.lane)
	end

	adopt()
	step(0)
	maid:add(RunService.Heartbeat:Connect(step))

	local function update(value: any, events: { Types.Event })
		state = value
		ctx.state = value
		for _, event in events do
			if event.kind == "resync" then
				adopt()
				return
			elseif event.kind == "move" and event.seat == seat then
				pending = math.max(0, pending - 1)
			end
		end
		-- the server judges a moment behind, so only its crash overrules mine
		local real = state.players[seat]
		if real.out and not me.out and pending == 0 then
			adopt()
		end
		if state.over or (real.out and state.players[other].out) then
			Motion.wait(0.9)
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
		end,
		destroy = function()
			alive = false
			maid:clean()
		end,
	}
end

return View
