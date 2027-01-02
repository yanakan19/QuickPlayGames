--!strict
-- Reversi. Tap a marked square; trapped discs turn over in a ripple outwards.
-- Yours carry a ring, theirs a diamond.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Scene = require(script.Parent.Scene)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.Reversi.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local NOTE, GAP = 24, 4
-- The ripple: the new disc lands, then each ring of trapped discs turns.
local LAND, STEP, HALF = 0.22, 0.09, 0.14

type Disc = { frame: Frame, face: Frame, mark: Frame, stroke: UIStroke, owner: number }

local View = {}

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat = ctx.seat
	local current: any = ctx.state
	local myTurn = false
	local predicted: number? = nil -- our disc, drawn and waiting for the server
	local settlesAt = 0 -- when the last ripple has finished
	local alive = true
	local epoch = 0 -- bumped on a redraw, so a late flip does nothing

	local cells: { number } = table.create(64, 0)
	local discs: { [number]: Disc } = {}
	local squares: { TextButton } = {}
	local dots: { Frame } = {}

	local root = maid:add(Kit.group({ Name = "Reversi", Parent = ctx.parent }))
	local stack = Kit.group({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = root,
	})
	local note = Kit.text("", Theme.Size.Body, {
		Name = "Note",
		Size = UDim2.new(1, 0, 0, NOTE),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = stack,
	})
	local base = Kit.new("Frame", {
		Name = "Board",
		Position = UDim2.fromOffset(0, NOTE + GAP),
		Corner = 8,
		BackgroundColor3 = Scene.feltGap,
		Parent = stack,
	})

	local function round(parent: Instance)
		Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = parent })
	end

	local function paint(disc: Disc, owner: number)
		disc.owner = owner
		local own = owner == seat
		Theme.bind(disc.face, { BackgroundColor3 = if own then "you" else "opp" })
		-- Without colour-blind symbols, both sides have the same faint inner ring.
		local plain = own or ctx.colourBlind ~= true
		disc.mark.Size = if plain then UDim2.fromScale(0.62, 0.62) else UDim2.fromScale(0.45, 0.45)
		disc.mark.Rotation = if plain then 0 else 45
		local corner = disc.mark:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = UDim.new(if plain then 1 else 0, 0)
		end
		local line = disc.mark:FindFirstChildOfClass("UIStroke")
		if line then
			line.Transparency = if ctx.colourBlind == true then 0 else 0.65
		end
	end

	local function newDisc(cell: number, owner: number): Disc
		local frame = Kit.group({
			Name = "Disc",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.82, 0.82),
			ZIndex = 2,
			Parent = squares[cell],
		})
		local face = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			Parent = frame,
		})
		round(face)
		local stroke = Kit.new("UIStroke", { Thickness = 1.5, Theme = { Color = "onColor" }, Parent = face })
		local mark = Kit.new("Frame", {
			Name = "Mark",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			Parent = face,
		})
		round(mark)
		Kit.new("UIStroke", { Thickness = 2, Theme = { Color = "onColor" }, Parent = mark })
		local disc = { frame = frame, face = face, mark = mark, stroke = stroke, owner = owner }
		paint(disc, owner)
		discs[cell] = disc
		cells[cell] = owner
		return disc
	end

	local function myTurnNow(): boolean
		local series = current.series
		return myTurn
			and not predicted
			and not current.done
			and not (series and (series.over or series.done))
			and current.turn == seat
	end

	local function refresh()
		for _, dot in dots do
			dot:Destroy()
		end
		dots = {}
		local last = predicted or current.last
		for cell, disc in discs do
			disc.stroke.Thickness = if cell == last then 3 else 1.5
			Theme.bind(disc.stroke, { Color = if cell == last then "text" else "onColor" })
		end
		if not myTurnNow() then
			return
		end
		for _, cell in Rules.moves(cells, seat) do
			local dot = Kit.new("Frame", {
				Name = "Target",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.3, 0.3),
				BackgroundTransparency = 0.25,
				BackgroundColor3 = Color3.fromRGB(233, 245, 236),
				Parent = squares[cell],
			})
			round(dot)
			table.insert(dots, dot)
		end
	end

	local function redraw()
		epoch += 1
		for _, disc in discs do
			disc.frame:Destroy()
		end
		discs = {}
		cells = table.create(64, 0)
		for cell, owner in current.cells do
			if owner ~= 0 then
				newDisc(cell, owner)
			end
		end
		note.Text = ""
		refresh()
	end

	-- How many squares apart, as a king walks.
	local function rings(a: number, b: number): number
		return math.max(math.abs((a - 1) % 8 - (b - 1) % 8), math.abs((a - 1) // 8 - (b - 1) // 8))
	end

	local function turnOver(disc: Disc, owner: number, after: number)
		local mine = epoch
		task.delay(after, function()
			if not alive or mine ~= epoch then
				return
			end
			-- Edge on, change colour, open again.
			Motion.to(disc.frame, HALF, { Size = UDim2.fromScale(0.08, 0.9) })
			task.delay(HALF, function()
				if alive and mine == epoch then
					paint(disc, owner)
					Motion.to(disc.frame, HALF, { Size = UDim2.fromScale(0.82, 0.82) })
				end
			end)
		end)
	end

	local function animate(by: number, cell: number, flips: { number })
		local disc = newDisc(cell, by)
		local still = Motion.reduced()
		if not still then
			Motion.pop(disc.frame, 0.4, LAND)
		end
		local longest = LAND
		for _, other in flips do
			cells[other] = by
			local after = LAND + STEP * (rings(cell, other) - 1)
			longest = math.max(longest, after + 2 * HALF)
			local turned = discs[other]
			if turned then
				if still then
					paint(turned, by)
				else
					turnOver(turned, by, after)
				end
			end
		end
		-- With less movement the colours change at once and the beat is kept.
		settlesAt = os.clock() + longest
		Sound.play("place", "stone")
	end

	local function tap(cell: number)
		if not myTurnNow() then
			return
		end
		local flips = Rules.flips(cells, cell, seat)
		if #flips == 0 then
			return
		end
		predicted = cell
		note.Text = ""
		animate(seat, cell, flips)
		refresh()
		ctx.act({ cell = cell })
	end

	for cell = 1, 64 do
		local x, y = (cell - 1) % 8, (cell - 1) // 8
		local button: TextButton = Kit.new("TextButton", {
			Name = "Cell" .. cell,
			Position = UDim2.new(x / 8, 1, y / 8, 1),
			Size = UDim2.new(1 / 8, -2, 1 / 8, -2),
			Corner = 4,
			BackgroundColor3 = Scene.felt,
			Parent = base,
		})
		squares[cell] = button
		button.Activated:Connect(function()
			tap(cell)
		end)
	end

	local function layout()
		local size = root.AbsoluteSize
		-- Room is kept below as well as above, so the board stays centred.
		local width = math.floor(math.min(size.X, size.Y - 2 * (NOTE + GAP)) / 8) * 8
		if width <= 0 then
			return
		end
		stack.Size = UDim2.fromOffset(width, width + 2 * (NOTE + GAP))
		base.Size = UDim2.fromOffset(width, width)
	end

	redraw()
	layout()
	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))

	local function matches(): boolean
		for cell = 1, 64 do
			if cells[cell] ~= current.cells[cell] then
				return false
			end
		end
		return true
	end

	local function settle()
		task.wait(math.max(0, settlesAt - os.clock()))
	end

	local function update(state: any, events: { Types.Event })
		current = state
		for _, event in events do
			if event.kind == "resync" then
				predicted = nil
				redraw()
			elseif event.kind == "round" then
				predicted = nil
				redraw()
			elseif event.kind == "place" then
				if event.seat == seat and predicted then
					predicted = nil
				else
					note.Text = ""
					animate(event.seat :: number, event.cell, event.flips)
					refresh()
				end
				settle()
			elseif event.kind == "pass" then
				note.Text = if event.seat == seat
					then "You have no move: they go again"
					else "They have no move: go again!"
				refresh()
				task.wait(1.2)
			elseif event.kind == "over" or event.kind == "roundEnd" then
				task.wait(0.6)
			end
		end
		if not predicted and not matches() then
			redraw()
		end
		refresh()
	end

	return {
		update = update,
		setTurn = function(value: boolean)
			myTurn = value
			refresh()
		end,
		destroy = function()
			alive = false
			maid:clean()
		end,
	}
end

return View
