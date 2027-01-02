--!strict
-- Fruit Slicer. A stroke is judged here at once with the Rules the server runs.
-- What they cut shows as a ring in their colour where it was.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local FruitArt = require(script.Parent.FruitArt)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Pictures = require(script.Parent.Pictures)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.FruitSlicer.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local W, H = Rules.W, Rules.H
local TRAIL = 0.22 -- seconds a blade mark lasts
local MARKS = 40 -- enough for that long at 120 moves a second or more

local View = {}

type Piece = {
	frame: GuiObject,
	x: number,
	y: number,
	vx: number,
	vy: number,
	age: number,
	life: number,
	spin: number, -- degrees a second, for a cut half
}
type Mark = { frame: Frame, age: number, long: number }
type Ring = { frame: Frame, stroke: UIStroke, label: TextLabel, age: number }

local function copy(from: any): Rules.Player
	local out = table.clone(from)
	out.cut = table.clone(from.cut)
	out.recent = table.clone(from.recent)
	return out
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat = ctx.seat
	local state: any = ctx.state
	local seed: number = state.seed
	local items = Rules.items(seed)
	local alive, mine = true, false
	local me = copy(state.players[seat])
	local pending = 0

	local root = maid:add(Kit.group({ Name = "FruitSlicer", Parent = ctx.parent }))
	local field = Kit.new("Frame", {
		Name = "Field",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Corner = 12,
		ClipsDescendants = true,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = root,
	})
	-- a chopping board: strips of two woods, glued side by side
	local strips = {}
	for i = 0, 7 do
		local wood = Color3.fromHex(if i % 2 == 0 then "B57B46" else "A66C3B")
		table.insert(strips, ColorSequenceKeypoint.new(i / 8 + (if i == 0 then 0 else 0.001), wood))
		table.insert(strips, ColorSequenceKeypoint.new((i + 1) / 8, wood))
	end
	Kit.new("UIGradient", { Color = ColorSequence.new(strips), Parent = field })
	Kit.new("UIAspectRatioConstraint", { AspectRatio = W / H, Parent = field })
	Kit.outline(field)

	local pictures = Pictures.has("play-fruit")
	local pool: { [number]: { FruitArt.Fruit } } = {} -- by look
	local halves: { ImageLabel } = {}
	local shown: { [number]: FruitArt.Fruit } = {} -- by item
	local pieces: { Piece } = {}
	local spare: { Frame } = {}
	local marks: { Mark } = {}
	local rings: { Ring } = {}
	local note = Kit.text("Swipe to slice. Not the bombs!", 16, {
		Name = "Note",
		Position = UDim2.fromScale(0, 0.06),
		Size = UDim2.fromScale(1, 0.08),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 7,
		Parent = field,
	})

	local function piece(
		x: number,
		y: number,
		size: number,
		colour: Color3,
		vx: number,
		vy: number,
		life: number
	)
		local frame = table.remove(spare)
		if not frame then
			frame = Kit.new(
				"Frame",
				{ Name = "Piece", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 5, Parent = field }
			)
			Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = frame })
		end
		local f = frame :: Frame
		f.Size = UDim2.fromScale(size / W, size / H)
		f.BackgroundColor3 = colour
		f.BackgroundTransparency = 0
		f.Visible = true
		table.insert(pieces, { frame = f, x = x, y = y, vx = vx, vy = vy, age = 0, life = life, spin = 0 })
	end

	-- One half of a cut fruit, turning away as it falls.
	local function half(kind: number, x: number, y: number, way: number)
		local label = table.remove(halves)
		if label then
			Pictures.show(label, "half" .. kind)
		else
			label = Pictures.new(
				"half" .. kind,
				{ Name = "Half", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 5, Parent = field }
			)
		end
		local f = label :: ImageLabel
		f.Size = UDim2.fromScale(15 / W, 15 / H)
		f.Rotation = way * 20
		f.ImageTransparency = 0
		f.Visible = true
		table.insert(pieces, {
			frame = f,
			x = x + way * 3,
			y = y,
			vx = way * 22,
			vy = -18,
			age = 0,
			life = 0.8,
			spin = way * 140,
		})
	end

	local function burst(i: number, at: number)
		local item = items[i]
		local x, y = Rules.at(item, at)
		if Motion.reduced() then
			return
		end
		if item.bomb then
			for n = 1, 8 do
				local a = n * math.pi / 4
				piece(x, y, 3, FruitArt.SKIN[4], math.cos(a) * 45, math.sin(a) * 45, 0.4)
			end
			return
		end
		-- two halves fall apart, with a little juice
		for _, way in { -1, 1 } do
			if pictures then
				half(item.kind, x, y, way)
			else
				piece(x + way * 3, y, 9, FruitArt.SKIN[item.kind], way * 22, -18, 0.8)
				piece(x + way * 2, y, 5.5, FruitArt.FLESH[item.kind], way * 22, -18, 0.8)
			end
		end
		for n = 1, 4 do
			local a = n * math.pi / 2 + i
			piece(x, y, 2, FruitArt.FLESH[item.kind], math.cos(a) * 34, math.sin(a) * 34 - 10, 0.45)
		end
	end

	local function ring(x: number, y: number, text: string)
		local found: Ring? = nil
		for _, each in rings do
			if not each.frame.Visible then
				found = each
				break
			end
		end
		if not found then
			local frame = Kit.new("Frame", {
				Name = "TheirCut",
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				ZIndex = 6,
				Parent = field,
			})
			Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = frame })
			local stroke = Kit.new("UIStroke", { Thickness = 3, Theme = { Color = "opp" }, Parent = frame })
			local label = Kit.text("", 16, {
				Size = UDim2.fromScale(1, 1),
				TextXAlignment = Enum.TextXAlignment.Center,
				FontFace = Theme.Title,
				ZIndex = 6,
				Theme = { TextColor3 = "opp" },
				Parent = frame,
			})
			found = { frame = frame, stroke = stroke, label = label, age = 0 }
			table.insert(rings, found :: Ring)
		end
		local r = found :: Ring
		r.age = 0
		r.label.Text = text
		r.frame.Position = UDim2.fromScale(x / W, y / H)
		r.frame.Visible = true
	end

	local function step(dt: number)
		local now = ctx.now()
		local seen: { [number]: boolean } = {}
		if not state.over then
			for i, item in items do
				if item.t > now then
					break
				end
				if now <= item.t + item.life and not table.find(me.cut, i) then
					local fruit = shown[i]
					if not fruit then
						local look = if item.bomb then 0 else item.kind
						local spares = pool[look]
						fruit = (spares and table.remove(spares)) or FruitArt.make(field, look)
						local wide = if item.bomb then 15 else 17
						fruit.frame.Size = UDim2.fromScale(wide / W, wide / H)
						shown[i] = fruit
					end
					local x, y = Rules.at(item, now)
					fruit.frame.Position = UDim2.fromScale(x / W, y / H)
					fruit.frame.Rotation = if Motion.reduced()
						then 0
						else ((now - item.t) * item.vx * 4) % 360
					fruit.frame.Visible = true
					seen[i] = true
				end
			end
		end
		for i, fruit in shown do
			if not seen[i] then
				fruit.frame.Visible = false
				shown[i] = nil
				pool[fruit.look] = pool[fruit.look] or {}
				table.insert(pool[fruit.look], fruit)
			end
		end
		for n = #pieces, 1, -1 do
			local p = pieces[n]
			p.age += dt
			p.vy += Rules.G * dt
			p.x += p.vx * dt
			p.y += p.vy * dt
			p.frame.Position = UDim2.fromScale(p.x / W, p.y / H)
			local fade = math.clamp(p.age / p.life * 2 - 1, 0, 1)
			local image = p.frame:IsA("ImageLabel")
			if image then
				(p.frame :: ImageLabel).ImageTransparency = fade
				p.frame.Rotation += p.spin * dt
			else
				p.frame.BackgroundTransparency = fade
			end
			if p.age >= p.life then
				p.frame.Visible = false
				if image then
					table.insert(halves, p.frame :: ImageLabel)
				else
					table.insert(spare, p.frame :: Frame)
				end
				table.remove(pieces, n)
			end
		end
		for _, mark in marks do
			mark.age += dt
			mark.frame.Visible = mark.age < TRAIL
			local fade = math.clamp(mark.age / TRAIL, 0, 1)
			mark.frame.BackgroundTransparency = fade
			-- the trail thins towards its tail
			mark.frame.Size = UDim2.fromOffset(mark.long, 1 + 6 * (1 - fade))
		end
		for _, r in rings do
			if r.frame.Visible then
				r.age += dt
				local t = r.age / 0.6
				local wide = 12 + 8 * math.sqrt(math.min(t, 1))
				r.frame.Size = UDim2.fromScale(wide / W, wide / H)
				r.stroke.Transparency = math.clamp(t * 2 - 1, 0, 1)
				r.label.TextTransparency = r.stroke.Transparency
				r.frame.Visible = t < 1
			end
		end
		note.Visible = now < 4 or state.over
		note.Text = if state.over then "Time!" else "Swipe to slice. Not the bombs!"
	end

	-- Slicing --------------------------------------------------------------------
	local held: InputObject? = nil
	local last: Vector2? = nil
	local nextMark = 0

	local function units(at: Vector3): Vector2
		local size = field.AbsoluteSize
		local off = Vector2.new(at.X, at.Y) - field.AbsolutePosition
		return Vector2.new(
			math.clamp(off.X / math.max(1, size.X) * W, -5, W + 5),
			math.clamp(off.Y / math.max(1, size.Y) * H, -5, H + 5)
		)
	end

	local function mark(a: Vector2, b: Vector2)
		nextMark = nextMark % MARKS + 1
		local m = marks[nextMark]
		if not m then
			local frame = Kit.new("Frame", {
				Name = "Blade",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Corner = 2,
				ZIndex = 8,
				Theme = { BackgroundColor3 = "text" },
				Parent = field,
			})
			m = { frame = frame, age = 0, long = 0 }
			marks[nextMark] = m
		end
		local scale = field.AbsoluteSize.X / W
		local d = (b - a) * scale
		m.age = 0
		m.frame.Visible = true
		m.frame.Position = UDim2.fromScale((a.X + b.X) / 2 / W, (a.Y + b.Y) / 2 / H)
		m.long = d.Magnitude + 5
		m.frame.Size = UDim2.fromOffset(m.long, 7)
		m.frame.Rotation = math.deg(math.atan2(d.Y, d.X))
	end

	local function stroke(a: Vector2, b: Vector2)
		local now = ctx.now()
		if not mine or state.over or now < 0 or now > Rules.duration or now < me.last then
			return
		end
		local action = { at = now, x1 = a.X, y1 = a.Y, x2 = b.X, y2 = b.Y }
		local hits = Rules.hits(me, seed, action)
		local lately = 0
		for _, at in me.recent do
			lately += if at > now - 1 then 1 else 0
		end
		if #hits == 0 or lately >= 12 then
			return
		end
		Rules.slice(me, seed, action, hits)
		local bomb = false
		for _, i in hits do
			bomb = bomb or items[i].bomb
			burst(i, now)
		end
		Sound.play(if bomb then "bad" else "good", if bomb then "explosion" else "squish")
		if bomb then
			Motion.shake(field)
		end
		pending += 1
		ctx.act(action)
	end

	local function swipe(to: Vector2)
		local from = last
		if not from then
			last = to
			return
		end
		local d = to - from
		if d.Magnitude < 1.5 then
			return
		end
		last = to
		mark(from, to)
		-- a fast swipe is several strokes
		local n = math.ceil(d.Magnitude / (Rules.STROKE - 1))
		for i = 1, n do
			local a, b = from + d * ((i - 1) / n), from + d * (i / n)
			if (b - a).Magnitude <= Rules.STROKE then
				stroke(a, b)
			end
		end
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
			held = input
			last = units(input.Position)
		end
	end))
	maid:add(UserInputService.InputChanged:Connect(function(input: InputObject)
		local current = held
		if current and (input == current or input.UserInputType == Enum.UserInputType.MouseMovement) then
			swipe(units(input.Position))
		end
	end))
	maid:add(UserInputService.InputEnded:Connect(function(input: InputObject)
		if held and (input == held or input.UserInputType == Enum.UserInputType.MouseButton1) then
			held, last = nil, nil
		end
	end))

	step(0)
	maid:add(RunService.Heartbeat:Connect(step))

	local function update(value: any, events: { Types.Event })
		state = value
		ctx.state = value
		for _, event in events do
			if event.kind == "resync" then
				pending = 0
				me = copy(state.players[seat])
				return
			elseif event.kind == "slice" then
				if event.seat == seat then
					pending = math.max(0, pending - 1)
				else
					for _, i in event.items do
						local item = items[i]
						local x, y = Rules.at(item, event.at)
						ring(x, y, if item.bomb then `-{Rules.PENALTY}` else "+1")
					end
				end
			end
		end
		if pending == 0 then
			local real = state.players[seat]
			if #real.cut ~= #me.cut or real.points ~= me.points then
				me = copy(real)
			end
		end
		if state.over then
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
			-- this is called after every update, so a blade held down must live through it
			if not value then
				held, last = nil, nil
			end
		end,
		destroy = function()
			alive = false
			maid:clean()
		end,
	}
end

return View
