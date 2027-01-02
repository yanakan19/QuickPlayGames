--!strict
-- Bumble Dash: tap, click or press Space to beat your wings. Theirs is the faint
-- bee: you both fly the same course, so it is drawn on yours.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local BumbleArt = require(script.Parent.BumbleArt)
local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.BumbleDash.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local W, H = Rules.W, Rules.H
local SIZE = Vector2.new(W, H)
local BEHIND = 0.3 -- how late theirs is shown

local View = {}

local function copy(from: any): Rules.Player
	local out = table.clone(from)
	out.flaps = table.clone(from.flaps)
	return out
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat, other = ctx.seat, 3 - ctx.seat
	local state: any = ctx.state
	local seed: number = state.seed
	local alive, mine = true, false
	local me = copy(state.players[seat])
	local pending = 0
	local lastFlap = -9
	local fallen = 0 -- seconds since the crash
	local fellFrom = 0

	local root = maid:add(Kit.group({ Name = "BumbleDash", Parent = ctx.parent }))
	local field = Kit.new("Frame", {
		Name = "Board",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = BumbleArt.SKY,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = root,
	})
	Kit.new("UIAspectRatioConstraint", { AspectRatio = W / H, Parent = field })
	Kit.outline(field)
	local roll = BumbleArt.scenery(field, SIZE, Rules.GROUND)

	local pairs_: { BumbleArt.Pair } = {}
	for i = 1, 3 do
		pairs_[i] = BumbleArt.pair(field, SIZE, Rules.WIDE)
	end
	local ghost = BumbleArt.bee(field, "TheirBee", SIZE, 0.6, 3)
	ghost.frame.Visible = not state.solo
	local own = BumbleArt.bee(field, "MyBee", SIZE, 0, 5)

	local function label(name: string, size: number, y: number): TextLabel
		local made = Kit.text("", size, {
			Name = name,
			Position = UDim2.fromScale(0, y),
			Size = UDim2.fromScale(1, 0.12),
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = Theme.Title,
			TextColor3 = Color3.new(1, 1, 1),
			Theme = {},
			ZIndex = 10,
			Parent = field,
		})
		Kit.new("UIStroke", { Thickness = 2.5, Color = Color3.fromHex("2A1B2E"), Parent = made })
		return made
	end
	local count = label("Count", 34, 0.04)
	local note = label("Note", 18, 0.24)

	local function wings(bee: BumbleArt.Bee, down: boolean)
		bee.up.Visible, bee.down.Visible = not down, down
	end

	local function draw(bee: BumbleArt.Bee, y: number, v: number, flapping: boolean)
		bee.frame.Position = UDim2.fromScale(Rules.X / W, math.max(-4, y) / H)
		-- nose up as it climbs, down as it drops, in a few steps
		bee.frame.Rotation = if Motion.reduced() then 0 elseif v < -20 then -15 elseif v > 140 then 30 else 0
		wings(bee, flapping)
	end

	local function step(dt: number)
		local now = math.max(0, ctx.now())
		local them: Rules.Player = state.players[other]
		if mine and not me.out and not state.over then
			local _, ended = Rules.advance(me, seed, now)
			if ended then
				fellFrom = (Rules.at(me, me.step / 60))
				Sound.play("bad", "crash")
				Motion.shake(field)
			end
		end
		-- the course stands where the flight ended
		local at = if me.out then me.step / 60 else math.min(now, Rules.duration)
		local distance = at * Rules.SPEED

		local first = 1
		while (at - Rules.time(first)) * Rules.SPEED > Rules.X + Rules.WIDE do
			first += 1
		end
		for n, pair in pairs_ do
			local i = first + n - 1
			local x = Rules.X + (Rules.time(i) - at) * Rules.SPEED - Rules.WIDE / 2
			local top, bottom = Rules.gap(seed, i)
			pair.frame.Visible = x < W and x > -Rules.WIDE
			pair.frame.Position = UDim2.fromScale(x / W, 0)
			pair.hive.Position = UDim2.fromScale(0, top / H)
			pair.stack.Position = UDim2.fromScale(0, bottom / H)
		end
		roll(if Motion.reduced() then 0 else distance)

		if me.out then
			fallen += dt
			local y = math.min(Rules.GROUND - 5, fellFrom + Rules.GRAVITY / 2 * fallen * fallen)
			draw(own, y, 200, false)
			if not Motion.reduced() then
				own.frame.Rotation = math.min(180, fallen * 500)
			end
		else
			local y, v = Rules.at(me, at)
			if at < me.t and me.t == Rules.HOVER and not Motion.reduced() then
				y += math.floor(math.sin(at * 6) * 2.5)
			end
			draw(own, y, v, at - lastFlap < 0.12)
		end
		if ghost.frame.Visible then
			local theirAt = if them.out then them.step / 60 else math.max(0, now - BEHIND)
			local y, v = Rules.at(them, theirAt)
			draw(ghost, if them.out then Rules.GROUND - 5 else y, v, theirAt % 0.3 < 0.12)
		end

		count.Text = tostring(me.passed)
		note.Text = if state.over and not me.out
			then "Time!"
			elseif me.out then "Bonk!"
			elseif not state.solo and them.out then "They're down!"
			elseif now < Rules.HOVER + 1 then (if UserInputService.TouchEnabled
				then "Tap to flap"
				else "Space or click to flap")
			else ""
	end

	local function flap()
		local now = ctx.now()
		if not mine or me.out or state.over or now < 0 or now > Rules.duration then
			return
		end
		local last = me.flaps[#me.flaps]
		if (last and now < last + 0.07) or now <= me.step / 60 then
			return
		end
		Rules.flap(me, now)
		lastFlap = now
		Sound.play("tap", "flap")
		pending += 1
		ctx.act({ at = now })
	end

	local zone = Kit.new("TextButton", {
		Name = "Zone",
		BackgroundTransparency = 1,
		Text = "",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 12,
		Parent = root,
	})
	maid:add(zone.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			flap()
		end
	end))
	Keys.bind(maid, { Enum.KeyCode.Space, Enum.KeyCode.Up, Enum.KeyCode.W }, flap)

	local function adopt()
		me = copy(state.players[seat])
		pending = 0
		if me.out then
			fellFrom, fallen = (Rules.at(me, me.step / 60)), 9
		end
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
			elseif event.kind == "flap" and event.seat == seat then
				pending = math.max(0, pending - 1)
			end
		end
		-- the server judges a moment behind, so only its crash overrules mine
		if state.players[seat].out and not me.out and pending == 0 then
			adopt()
		end
		local real = state.players[seat]
		if state.over or (real.out and (state.solo or state.players[other].out)) then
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
