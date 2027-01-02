--!strict
-- Table Tennis in the Cup Pong room: the table seen from your end. A ring shows
-- where the ball is going and closes on it; tap there as it closes. Your own hit
-- flies at once, and the server's word on where it lands follows.
local RunService = game:GetService("RunService")

local CupPongArt = require(script.Parent.CupPongArt)
local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage.Shared.Games.TableTennis.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromHex("241640")
local WOOD = Color3.fromHex("C98B4A")
local BOUNCE = 0.7 -- the share of a flight before the ball meets the table

local View = {}

local function disc(parent: Instance, name: string, z: number): Frame
	return Kit.new("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Corner = 1,
		ZIndex = z,
		Parent = parent,
	})
end

-- A bat: a round rubber on a wooden handle, drawn to follow its own size.
local function bat(parent: Instance, name: string, token: Theme.Token, z: number): Frame
	local root = Kit.group({ Name = name, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z, Parent = parent })
	local handle = Kit.new("Frame", {
		Name = "Handle",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.75),
		Size = UDim2.fromScale(0.22, 0.65),
		BackgroundColor3 = WOOD,
		Corner = 5,
		Parent = root,
	})
	Kit.new("UIStroke", { Thickness = 2, Color = INK, Parent = handle })
	local blade = Kit.new("Frame", {
		Name = "Blade",
		Size = UDim2.fromScale(1, 1),
		Corner = 1,
		ZIndex = 2,
		Theme = { BackgroundColor3 = token },
		Parent = root,
	})
	Kit.new("UIStroke", { Thickness = 3, Color = INK, Parent = blade })
	local shine = Kit.new("Frame", {
		Position = UDim2.fromScale(0.18, 0.14),
		Size = UDim2.fromScale(0.34, 0.22),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.65,
		Rotation = -30,
		Corner = 1,
		Parent = blade,
	})
	shine.ZIndex = 3
	return root
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local me: number = ctx.seat
	local state: any = ctx.state
	local them: string = (ctx :: any).opponent or "Them"
	local active, alive = false, true

	local ball: any = state.ball -- the one shown: the server's, or my own hit ahead of it
	local shownN: number = state.n
	local swung = 0 -- the ball already swung at
	local mineX = 0.5 -- my bat, as I see it
	local theirX = 0.5
	local bounced = 0
	local poke = { -1, -1 } -- when each bat last swung: mine, theirs
	local message = ""

	local root = maid:add(Kit.new("TextButton", {
		Name = "TableTennis",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ClipsDescendants = true,
		Corner = Theme.Corner.card,
		Parent = ctx.parent,
	}))
	local scene = Kit.group({ Name = "Scene", Parent = root })
	local ring = disc(root, "Ring", 7)
	ring.BackgroundTransparency = 1
	local ringLine = Kit.new("UIStroke", { Thickness = 3, Color = WHITE, Parent = ring })
	local target = disc(root, "Spot", 7)
	target.BackgroundColor3 = WHITE
	target.BackgroundTransparency = 0.65
	local shadow = disc(root, "Shadow", 5)
	shadow.BackgroundColor3 = Color3.new(0, 0, 0)
	shadow.BackgroundTransparency = 0.7
	local dot = disc(root, "Ball", 8)
	dot.BackgroundColor3 = Color3.fromHex("FFF3D6")
	Kit.new("UIStroke", { Thickness = 1, Color = INK, Parent = dot })
	local theirBat = bat(root, "TheirBat", "opp", 5)
	local myBat = bat(root, "MyBat", "you", 10)
	local banner = Kit.text("", Theme.Size.Body, {
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.new(1, -24, 0, 34),
		TextXAlignment = Enum.TextXAlignment.Center,
		BackgroundTransparency = 0,
		Corner = Theme.Corner.button,
		FontFace = Theme.Title,
		ZIndex = 12,
		Theme = { BackgroundColor3 = "card", TextColor3 = "text" },
		Parent = root,
	})
	Kit.new("UISizeConstraint", { MaxSize = Vector2.new(360, 34), Parent = banner })

	-- Where things are on screen. `d` runs from my end (0) to theirs (1).
	local w, h = 0, 0
	local top, low = 0, 0
	local farHalf: number, nearHalf: number = 0, 0
	local function half(d: number): number
		return nearHalf + (farHalf - nearHalf) * d
	end
	local function across(x: number, d: number): number
		return w / 2 + (x - 0.5) * 2 * half(d) * 0.9
	end
	local function down(d: number): number
		return low + (top - low) * d
	end
	local function flip(x: number): number
		return if me == 1 then x else 1 - x
	end

	local function layout()
		local size = root.AbsoluteSize
		if size.X < 10 or size.Y < 10 then
			return
		end
		w, h = size.X, size.Y
		top = math.floor(h * 0.36)
		low = math.floor(h * 0.82)
		farHalf = math.min(w * 0.25, h * 0.28)
		nearHalf = math.min(w * 0.45, h * 0.5)
		scene:ClearAllChildren()
		CupPongArt.room(scene)(h * 0.44)
		CupPongArt.table(scene, w / 2, top, low, farHalf, nearHalf)
		-- the net, across the middle
		local high = math.floor(h * 0.055)
		local wide = half(0.5) * 2 + 16
		local net = Kit.new("Frame", {
			Name = "Net",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(w / 2, down(0.5)),
			Size = UDim2.fromOffset(wide, high),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.7,
			ZIndex = 6,
			Parent = scene,
		})
		for i = 0, 12 do
			Kit.new("Frame", {
				Position = UDim2.new(i / 12, -1, 0, 0),
				Size = UDim2.new(0, 1, 1, 0),
				BackgroundColor3 = WHITE,
				BackgroundTransparency = 0.4,
				ZIndex = 6,
				Parent = net,
			})
		end
		Kit.new("Frame", {
			Size = UDim2.new(1, 0, 0, 4),
			BackgroundColor3 = WHITE,
			ZIndex = 7,
			Parent = net,
		})
		for _, at in { 0, 1 } do
			Kit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(at, 0, 1, 2),
				Size = UDim2.fromOffset(6, high + 6),
				BackgroundColor3 = INK,
				Corner = 3,
				ZIndex = 7,
				Parent = net,
			})
		end
		local blade = math.floor(nearHalf * 0.42)
		myBat.Size = UDim2.fromOffset(blade, blade)
		theirBat.Size = UDim2.fromOffset(blade * 0.55, blade * 0.55)
	end

	local function canServe(): boolean
		return active and state.phase == "serve" and state.server == me and swung ~= state.n
	end

	local function say()
		local text = message
		if state.phase == "serve" then
			text = if state.server == me then "Your serve: tap to hit" else `{them} to serve`
		elseif state.phase == "rally" and text == "" then
			text = "Tap the ring as it closes"
		end
		banner.Text = text
		banner.Visible = text ~= ""
	end

	local function heightAt(p: number): number
		if p < BOUNCE then
			local q = p / BOUNCE
			return h * (0.1 * (1 - q) + 0.13 * math.sin(math.pi * q))
		end
		return h * 0.1 * math.sin(math.pi * (p - BOUNCE) / 0.6)
	end

	local function frame()
		if not alive or w == 0 then
			return
		end
		local now = ctx.now()
		ring.Visible, target.Visible = false, false
		local shown = ball
		if shown then
			local span = math.max(0.1, shown.at - shown.start)
			local p = math.clamp((now - shown.start) / span, 0, 1.25)
			local coming = shown.to == me
			local d = if coming then 1 - p else p
			local x = flip(shown.from) + (flip(shown.x) - flip(shown.from)) * p
			local sx, sy = across(x, d), down(d)
			local lift = heightAt(p)
			local r = w * 0.028 * (1 - 0.4 * math.clamp(d, 0, 1))
			dot.Visible, shadow.Visible = true, true
			dot.Size = UDim2.fromOffset(r * 2, r * 2)
			dot.Position = UDim2.fromOffset(sx, sy - lift)
			dot.ZIndex = if d > 0.5 then 5 else 9
			shadow.Size = UDim2.fromOffset(r * 2, r)
			shadow.Position = UDim2.fromOffset(sx, sy)
			if p >= BOUNCE and bounced ~= shownN and p < 1 then
				bounced = shownN
				Sound.play("place", "plastic", 0.5)
			end
			if coming then
				-- the ring closes on the spot as the ball gets there
				local ax, ay = across(flip(shown.x), 0), down(0) - heightAt(1)
				local base = nearHalf * 0.2
				local left = math.clamp(1 - p, 0, 1)
				ring.Visible, target.Visible = p < 1.05, p < 1.05
				ring.Size = UDim2.fromOffset(base * (1 + left * 2), base * (1 + left * 2))
				ring.Position = UDim2.fromOffset(ax, ay)
				ringLine.Transparency = 0.5 * left
				target.Size = UDim2.fromOffset(base, base)
				target.Position = UDim2.fromOffset(ax, ay)
				theirX += (0.5 - theirX) * 0.05
			else
				theirX += (flip(shown.x) - theirX) * 0.12
			end
		else
			dot.Visible, shadow.Visible = false, false
			if state.phase == "serve" then
				-- the ball waits by the server's bat
				local d = if state.server == me then 0.04 else 0.96
				local x = if state.server == me then mineX else theirX
				local r = w * 0.028 * (1 - 0.4 * d)
				dot.Visible = true
				dot.Size = UDim2.fromOffset(r * 2, r * 2)
				dot.Position = UDim2.fromOffset(across(x, d), down(d) - h * 0.12)
				dot.ZIndex = if d > 0.5 then 5 else 9
			end
		end
		local function hop(seat: number): number
			local since = now - poke[seat]
			return if since >= 0 and since < 0.25 then math.sin(since / 0.25 * math.pi) * h * 0.04 else 0
		end
		myBat.Position = UDim2.fromOffset(across(mineX, 0), down(0) - h * 0.02 - hop(1))
		theirBat.Position = UDim2.fromOffset(across(theirX, 1), down(1) - h * 0.06 + hop(2))
	end

	local function canonical(): number
		return flip(mineX)
	end

	local function swing()
		if not active then
			return
		end
		local now = ctx.now()
		if canServe() then
			swung = state.n
			poke[1] = now
			Sound.play("tap", "wood")
			ctx.act({ n = state.n, x = canonical() })
			return
		end
		local coming = ball
		if state.phase ~= "rally" or not coming or coming.to ~= me or swung == shownN then
			return
		end
		local off = math.abs(now - coming.at)
		if now < coming.at - Rules.EARLY or now > coming.at + Rules.EARLY then
			return -- only moving the bat
		end
		swung = shownN
		poke[1] = now
		local x = canonical()
		ctx.act({ n = shownN, x = x, at = now })
		if off <= Rules.HIT and math.abs(coming.x - x) <= Rules.REACH then
			local perfect = off <= Rules.PERFECT
			Sound.play("tap", "wood")
			shownN += 1
			ball = {
				to = 3 - me,
				from = coming.x,
				x = Rules.aim(coming.x - x),
				start = now,
				at = now + Rules.flight(state.rally + 1, perfect),
			}
			message = if perfect then "Great timing" else ""
		else
			message = "Missed"
		end
		say()
	end

	local function point(input: InputObject)
		if nearHalf <= 0 then
			return
		end
		local x = (input.Position.X - root.AbsolutePosition.X - w / 2) / (2 * nearHalf * 0.9) + 0.5
		mineX = math.clamp(x, 0, 1)
	end

	maid:add(root.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
			point(input)
			swing()
		end
	end))
	maid:add(root.InputChanged:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement and active then
			point(input)
		end
	end))
	local left = { Enum.KeyCode.A, Enum.KeyCode.Left }
	local right = { Enum.KeyCode.D, Enum.KeyCode.Right }
	Keys.bind(maid, { left[1], left[2], right[1], right[2], Enum.KeyCode.Space }, function(key)
		if key == Enum.KeyCode.Space then
			swing()
		else
			mineX = math.clamp(mineX + (if table.find(left, key) then -0.12 else 0.12), 0, 1)
		end
	end)

	layout()
	say()
	frame()
	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		layout()
		frame()
	end))
	maid:add(RunService.Heartbeat:Connect(frame))

	return {
		update = function(next: any, events: { Types.Event })
			local resync = false
			for _, event in events do
				resync = resync or event.kind == "resync"
			end
			state = next
			if resync then
				ball, shownN, swung, message = state.ball, state.n, 0, ""
			elseif state.n > shownN or (state.n == shownN and state.ball) then
				local mine = state.n == shownN and ball
				ball = state.ball
				if ball and mine then
					-- keep my own start, so the ball does not jump back
					ball.start = math.min(ball.start, mine.start)
				end
				shownN = state.n
			elseif not state.ball and state.phase ~= "rally" then
				ball, shownN = nil, state.n
			end
			local now = ctx.now()
			for _, event in events do
				if event.kind == "hit" or event.kind == "serve" then
					message = ""
					if event.seat ~= me then
						poke[2] = now
						Sound.play("tap", "wood")
					end
				elseif event.kind == "point" then
					ball = nil
					message = if event.seat == me then "Your point" else `Point to {them}`
					Sound.play(if event.seat == me then "good" else "bad")
					Motion.pulse(banner, 1, 1.08)
				elseif event.kind == "ready" then
					message = ""
				end
			end
			say()
		end,
		setTurn = function(mine: boolean)
			active = mine
		end,
		destroy = function()
			alive = false
			maid:clean()
		end,
	}
end

return View
