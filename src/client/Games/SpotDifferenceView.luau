--!strict
-- Spot the Difference: two pictures, one above the other. A find is ringed in
-- both, round for yours and square for theirs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SpotArt = require(script.Parent.SpotArt)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Scene = require(ReplicatedStorage.Shared.Games.SpotDifference.Scene)
local Types = require(ReplicatedStorage.Shared.Types)

local FOOT = 28 -- the line of words under the pictures
local THING = 17 -- picture units across, at full size

local View = {}

local function sky(): (Color3, Color3)
	if Theme.isDark() then
		return Color3.fromHex("A9C6E2"), Color3.fromHex("9DC187")
	end
	return Color3.fromHex("CDEBFF"), Color3.fromHex("BFE3A2")
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat = ctx.seat
	local state: any = ctx.state
	local alive, mine = true, false
	local lock = 0
	local waiting: number? = nil -- the cell tapped, until the server answers

	local root = maid:add(Kit.group({ Name = "SpotDifference", Parent = ctx.parent }))
	local pictures: { Frame } = {}
	local grounds: { { Frame } } = {}

	local foot = Kit.text("", 16, {
		Name = "Count",
		Size = UDim2.new(1, 0, 0, FOOT),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = root,
	})

	local tap: (number) -> ()
	for side, things in { state.a, state.b } do
		local picture = Kit.new("Frame", {
			Name = "Picture" .. side,
			AnchorPoint = Vector2.new(0.5, 0),
			Corner = 10,
			Parent = root,
		})
		Kit.outline(picture)
		local ground = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.fromScale(1, 0.3),
			Corner = 10,
			Parent = picture,
		})
		grounds[side] = { picture, ground }
		for _, thing in things do
			local x, y = Scene.middle(thing.cell)
			local size = THING * (if thing.small then Scene.SMALL else 1)
			local holder = Kit.group({
				Name = "Thing",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale((x + thing.dx) / Scene.W, (y + thing.dy) / Scene.H),
				Size = UDim2.fromScale(size / Scene.W, size / Scene.H),
				ZIndex = 2,
				Parent = picture,
			})
			SpotArt.draw(holder, thing.kind, thing.colour, thing.flip, thing.bare)
		end
		local zone = Kit.new("TextButton", {
			Name = "Zone" .. side,
			BackgroundTransparency = 1,
			Text = "",
			Size = UDim2.fromScale(1, 1),
			ZIndex = 20,
			Parent = picture,
		})
		maid:add(zone.InputBegan:Connect(function(input: InputObject)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
				local off = Vector2.new(input.Position.X, input.Position.Y) - zone.AbsolutePosition
				tap(
					Scene.cell(
						off.X / math.max(1, zone.AbsoluteSize.X) * Scene.W,
						off.Y / math.max(1, zone.AbsoluteSize.Y) * Scene.H
					)
				)
			end
		end))
		pictures[side] = picture
	end

	-- The two pictures as big as fit, one over the other, the words right under.
	local function layout()
		local size = root.AbsoluteSize
		local tall = math.floor(math.min((size.Y - FOOT - 8) / 2, size.X * Scene.H / Scene.W))
		local wide = math.floor(tall * Scene.W / Scene.H)
		local top = math.floor((size.Y - 2 * tall - 8 - FOOT) / 2)
		for side, picture in pictures do
			picture.Size = UDim2.fromOffset(wide, tall)
			picture.Position = UDim2.new(0.5, 0, 0, top + (side - 1) * (tall + 8))
		end
		foot.Position = UDim2.fromOffset(0, top + 2 * tall + 8)
	end
	layout()
	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))

	local function paintSky()
		local top, low = sky()
		for _, pair in grounds do
			pair[1].BackgroundColor3 = top
			pair[2].BackgroundColor3 = low
		end
	end

	-- A mark around a cell, in both pictures. Returns its parts.
	local function circle(cell: number, token: Theme.Token, round: boolean): { Frame }
		local x, y = Scene.middle(cell)
		local out = {}
		for _, picture in pictures do
			local frame = Kit.new("Frame", {
				Name = "Mark",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(x / Scene.W, y / Scene.H),
				Size = UDim2.fromScale(18 / Scene.W, 18 / Scene.H),
				BackgroundTransparency = 1,
				ZIndex = 15,
				Parent = picture,
			})
			Kit.new("UICorner", { CornerRadius = UDim.new(if round then 0.5 else 0.12, 0), Parent = frame })
			Kit.new("UIStroke", { Thickness = 4, Theme = { Color = token }, Parent = frame })
			table.insert(out, frame)
		end
		return out
	end

	local marked: { [number]: { Frame } } = {}
	local function marks(animate: boolean)
		local found: { [number]: number } = {}
		for _, each in state.found do
			found[each.cell] = each.seat
		end
		for cell, by in found do
			if not marked[cell] then
				marked[cell] = circle(cell, if by == seat then "you" else "opp", by == seat)
				if animate then
					for _, frame in marked[cell] do
						Motion.pop(frame, 2, 0.35)
					end
				end
			end
		end
		for _, cell in state.answers or {} do
			if not marked[cell] then
				marked[cell] = circle(cell, "ink", false)
			end
		end
	end

	local function words()
		local left = state.total - #state.found
		local now = ctx.now()
		foot.Text = if state.over
			then "All shown"
			elseif now < lock then "Not there. Wait a moment"
			else `Tap a difference. {left} left, first to 3`
	end

	tap = function(cell: number)
		if not mine or state.over or waiting or ctx.now() < lock then
			return
		end
		for _, each in state.found do
			if each.cell == cell then
				return
			end
		end
		waiting = cell
		Sound.play("tap")
		ctx.act({ cell = cell })
	end

	paintSky()
	marks(false)
	words()
	local probe = Kit.new("Frame", { Visible = false, Theme = { BackgroundColor3 = "bg" }, Parent = root })
	maid:add(probe:GetPropertyChangedSignal("BackgroundColor3"):Connect(paintSky))
	maid:add(RunService.Heartbeat:Connect(words))

	local function update(value: any, events: { Types.Event })
		state = value
		ctx.state = value
		lock = state.lock
		for _, event in events do
			if event.kind == "resync" then
				waiting = nil
			elseif event.kind == "found" then
				if event.seat == seat then
					waiting = nil
					Sound.play("good")
				else
					if waiting == event.cell then
						waiting = nil
					end
					Sound.play("place")
				end
			elseif event.kind == "wrong" then
				waiting = nil
				Sound.play("bad")
				local cross = circle(event.cell, "bad", true)
				for _, frame in cross do
					for _, turn in { 45, -45 } do
						Kit.new("Frame", {
							AnchorPoint = Vector2.new(0.5, 0.5),
							Position = UDim2.fromScale(0.5, 0.5),
							Size = UDim2.new(0.6, 0, 0, 5),
							Rotation = turn,
							ZIndex = 15,
							Theme = { BackgroundColor3 = "bad" },
							Parent = frame,
						})
					end
					Motion.shake(frame)
					task.delay(0.9, function()
						frame:Destroy()
					end)
				end
			end
		end
		marks(true)
		words()
		if state.over then
			Motion.wait(2)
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
