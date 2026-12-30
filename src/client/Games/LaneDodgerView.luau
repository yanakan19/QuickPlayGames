--!strict
-- Lane Dodger: one road, seen from above. Theirs is the see-through car: the same
-- obstacles come down on both, so it can be drawn on the same road.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local RoadArt = require(script.Parent.RoadArt)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.LaneDodger.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local CAR_Y = 0.83 -- where the car sits, down the road
local AHEAD = 0.04 -- obstacles are drawn this far up, so a crash meets the bonnet
local SWIPE = 24 -- pixels sideways that make a swipe
local SPEED = 0.42 -- road lengths a second
local BEHIND = 0.3 -- how late theirs is shown
local ROWS = 9 -- rows that can be on the road at once
local EDGE = RoadArt.VERGE

local View = {}

type Car = { frame: Frame, x: number }

local function copy(from: any): Rules.Player
	local out = table.clone(from)
	out.moves = table.clone(from.moves)
	return out
end

local function middle(lane: number): number
	return EDGE + (1 - 2 * EDGE) * (lane - 0.5) / Rules.LANES
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat, other = ctx.seat, 3 - ctx.seat
	local state: any = ctx.state
	local seed: number = state.seed
	local solo: boolean = state.solo == true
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
		BackgroundColor3 = RoadArt.ASPHALT,
		Parent = root,
	})
	Kit.new("UIAspectRatioConstraint", { AspectRatio = 0.75, Parent = road })
	Kit.outline(road)
	local scenery = RoadArt.road(road, Rules.LANES)

	-- What stands in the way, built as rows come into view and used again.
	local spare: { [number]: { GuiObject } } = {}
	local shown: { [number]: { frame: GuiObject, kind: number } } = {} -- by row and lane

	local ghost: Car = { frame = RoadArt.car(road, "TheirCar", "opp", 0.5, 4), x = 0.5 }
	ghost.frame.Visible = not solo
	local own: Car = { frame = RoadArt.car(road, "MyCar", "you", 0, 5), x = 0.5 }

	local note = Kit.text("", 20, {
		Name = "Note",
		Position = UDim2.fromScale(0, 0.3),
		Size = UDim2.fromScale(1, 0.1),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Theme.Title,
		TextColor3 = Color3.new(1, 1, 1),
		Theme = {},
		ZIndex = 8,
		Parent = road,
	})
	Kit.new("UIStroke", { Thickness = 2, Color = Color3.new(), Parent = note })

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
				Sound.play("bad", "crash")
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
		local seen: { [number]: boolean } = {}
		for row = 1, ROWS do
			local i = first + row - 1
			local y = CAR_Y - AHEAD - (Rules.time(i) - travelled) * SPEED
			if y <= -0.1 or y >= 1.15 then
				continue
			end
			for lane, blocked in Rules.row(seed, i) do
				if blocked then
					local key = i * 4 + lane
					seen[key] = true
					local found = shown[key]
					if not found then
						local kind = (seed + i * 7 + lane * 3 + i // 3) % RoadArt.KINDS + 1
						local list = spare[kind]
						local frame = (list and table.remove(list)) or RoadArt.obstacle(road, kind)
						frame.Visible = true
						found = { frame = frame, kind = kind }
						shown[key] = found
					end
					found.frame.Position = UDim2.fromScale(middle(lane), y)
				end
			end
		end
		for key, found in shown do
			if not seen[key] then
				found.frame.Visible = false
				shown[key] = nil
				spare[found.kind] = spare[found.kind] or {}
				table.insert(spare[found.kind], found.frame)
			end
		end
		scenery(if Motion.reduced() then 0 else travelled * SPEED)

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
			elseif them.out and not solo then "They crashed!"
			elseif now < 3 then (if UserInputService.TouchEnabled
				then "Swipe or tap"
				else "Arrow keys or A and D")
			else ""
		if not solo and them.out and not me.out and me.passed > them.passed then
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
	-- A swipe steers the way it goes, one lane; turning back without lifting is
	-- the next one. A press that never travels is a tap on one side.
	local held: InputObject? = nil
	local from, swiped = 0, 0 -- where the swipe is measured from, and the way it last went
	maid:add(zone.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			held, from, swiped = input, input.Position.X, 0
		end
	end))
	maid:add(UserInputService.InputChanged:Connect(function(input: InputObject)
		local current = held
		if not current then
			return
		end
		local mouse = current.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement
		if input == current or mouse then
			local by = input.Position.X - from
			if by * swiped > 0 then
				from = input.Position.X
			elseif math.abs(by) >= SWIPE then
				from, swiped = input.Position.X, if by < 0 then -1 else 1
				move(swiped)
			end
		end
	end))
	maid:add(UserInputService.InputEnded:Connect(function(input: InputObject)
		local current = held
		local mouse = current
			and current.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseButton1
		if not current or (input ~= current and not mouse) then
			return
		end
		held = nil
		if swiped == 0 then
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
		if state.over or (real.out and (solo or state.players[other].out)) then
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
