--!strict
-- Minesweeper Race. Tap a square to open it; hold it, right click it or switch
-- to Flag to mark it. Only whoever runs the rules knows where the mines are, so
-- an opened square waits for its answer. The other player is a bar.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Board = require(ReplicatedStorage.Shared.Games.Minesweeper.Board)
local Types = require(ReplicatedStorage.Shared.Types)

local HOLD = 0.4 -- seconds a press takes to become a flag
local LARGEST = 56 -- pixels a square
local COLUMN = 76 -- what stands beside the field when there is no room under it
local NUMBERS: { Theme.Token } = { "you", "good", "opp", "near", "text", "text", "text", "text" }

local View = {}

-- A flag from two frames, filling its holder.
local function flag(parent: Instance, pole: Theme.Token): Frame
	local holder = Kit.group({ Name = "Flag", Parent = parent })
	Kit.new("Frame", {
		Position = UDim2.fromScale(0.34, 0.2),
		Size = UDim2.fromScale(0.09, 0.6),
		Theme = { BackgroundColor3 = pole },
		Parent = holder,
	})
	Kit.new("Frame", {
		Position = UDim2.fromScale(0.43, 0.2),
		Size = UDim2.fromScale(0.34, 0.3),
		Corner = 2,
		Theme = { BackgroundColor3 = "accent" },
		Parent = holder,
	})
	return holder
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat = ctx.seat
	local state: any = ctx.state
	local rows: number = state.rows
	local alive, mine = true, false
	local flagging = false
	local flags: { [number]: boolean } = {}
	local pending: { [number]: boolean } = {} -- tapped and not yet answered
	local counting = false

	local root = maid:add(Kit.group({ Name = "Minesweeper", Parent = ctx.parent }))

	-- How far each has got.
	local function meter(name: string, who: string, token: Theme.Token)
		local row = Kit.group({ Name = name, Parent = root })
		local label = Kit.text(who, Theme.Size.Tag, {
			Name = "Who",
			FontFace = Theme.Bold,
			Theme = { TextColor3 = token },
			Parent = row,
		})
		local percent = Kit.text("0%", Theme.Size.Tag, {
			Name = "Percent",
			TextXAlignment = Enum.TextXAlignment.Right,
			Theme = { TextColor3 = token },
			Parent = row,
		})
		local bar = Kit.progress(token, { Name = "Bar", Parent = row })
		return { row = row, label = label, percent = percent, bar = bar }
	end
	local myMeter = meter("Mine", "You", "you")
	local theirMeter = meter("Theirs", "Them", "opp")
	theirMeter.row.Visible = not state.solo

	local board = Kit.new("Frame", {
		Name = "Field",
		Corner = 6,
		Theme = { BackgroundColor3 = "well" },
		Parent = root,
	})
	local note = Kit.text("", Theme.Size.Label, {
		Name = "Note",
		TextXAlignment = Enum.TextXAlignment.Center,
		Theme = { TextColor3 = "quiet" },
		Parent = root,
	})
	local frozen = Kit.text("", Theme.Size.Body, {
		Name = "Frozen",
		BackgroundTransparency = 0,
		FontFace = Theme.Title,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = true,
		Visible = false,
		ZIndex = 5,
		Theme = { BackgroundColor3 = "opp", TextColor3 = "onColor" },
		Parent = root,
	})
	Kit.new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = frozen })

	local cells: { TextButton } = {}
	local marks: { [number]: Frame } = {}
	local dots: { [number]: Frame } = {}

	-- State -------------------------------------------------------------------

	local function frozenFor(): number
		return math.max(0, state.frozen - ctx.now())
	end

	local function playing(): boolean
		return mine and not state.done
	end

	local function paintCell(i: number)
		local cell = cells[i]
		local value: number = state.cells[i]
		local hidden = value == Board.HIDDEN
		local back: Theme.Token = if not hidden
			then (if value == Board.MINE then "oppSoft" else "card")
			elseif pending[i] then "line"
			else "brand"
		cell.Text = if value >= 1 and value <= 8 then tostring(value) else ""
		Theme.bind(cell, { BackgroundColor3 = back, TextColor3 = NUMBERS[value] or "text" })
		local flagged = hidden and flags[i] == true
		if flagged and not marks[i] then
			marks[i] = flag(cell, "onBrand")
		end
		if marks[i] then
			marks[i].Visible = flagged
		end
		if value == Board.MINE and not dots[i] then
			dots[i] = Kit.new("Frame", {
				Name = "Marker",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.56, 0.56),
				Corner = 1,
				Theme = { BackgroundColor3 = "ink" },
				Parent = cell,
			})
		end
	end

	local modes: { TextButton } = {}
	local function paint()
		for i = 1, #cells do
			paintCell(i)
		end
		local placed = 0
		for i, on in flags do
			if on and state.cells[i] == Board.HIDDEN then
				placed += 1
			end
		end
		local shown = 0
		for _, value in state.cells do
			shown += if value == Board.MINE then 1 else 0
		end
		-- The narrow column takes two lines.
		local between = if note.TextWrapped then "\n" else "  "
		note.Text = `Mines {state.mines - shown}{between}Flags {placed}`
		for _, pair in { { myMeter, state.score[seat] }, { theirMeter, state.score[3 - seat] } } do
			local m, value = pair[1] :: typeof(myMeter), pair[2] :: number
			m.percent.Text = value .. "%"
			m.bar.set(value / 100, 0.2)
		end
		for n, button in modes do
			local on = (n == 2) == flagging
			Theme.bind(button, {
				BackgroundColor3 = if on then "accent" else "card",
				TextColor3 = if on then "onAccent" else "text",
			})
		end
	end

	-- The wait after a mine, counted down. Runs only while there is one.
	local function count()
		if counting or frozenFor() <= 0 or state.done then
			return
		end
		counting = true
		frozen.Visible = true
		board.BackgroundTransparency = 0.5
		task.spawn(function()
			while alive and not state.done and frozenFor() > 0 do
				frozen.Text = `Mine! Wait {math.ceil(frozenFor())}s`
				task.wait(0.1)
			end
			counting = false
			if alive then
				frozen.Visible = false
				board.BackgroundTransparency = 0
			end
		end)
	end

	-- Input -------------------------------------------------------------------

	local function mark(i: number)
		if not playing() or state.cells[i] ~= Board.HIDDEN or pending[i] then
			return
		end
		flags[i] = not flags[i] or nil
		Sound.play("place", "plastic")
		paint()
		if flags[i] then
			Motion.pop(marks[i], 0.4, 0.2)
		end
	end

	local function tap(i: number)
		if flagging then
			mark(i)
		elseif playing() and state.cells[i] == Board.HIDDEN and not pending[i] then
			if flags[i] then
				-- A flag guards its square.
				Motion.pulse(cells[i], 1, 1.15)
			elseif frozenFor() <= 0 then
				pending[i] = true
				Sound.play("tap")
				ctx.act({ open = i })
				paintCell(i)
			end
		end
	end

	local press = 0 -- which press is being held
	local held = false -- the press became a flag, so its release opens nothing
	for i = 1, Board.COLS * rows do
		local cell = Kit.new("TextButton", {
			Name = "Cell" .. i,
			FontFace = Theme.Title,
			Corner = 4,
			Parent = board,
		})
		maid:add(cell.MouseButton1Down:Connect(function()
			press += 1
			held = false
			local this = press
			task.delay(HOLD, function()
				if alive and press == this and playing() and state.cells[i] == Board.HIDDEN then
					held = true
					mark(i)
				end
			end)
		end))
		local function release()
			press += 1
		end
		maid:add(cell.MouseButton1Up:Connect(release))
		maid:add(cell.MouseLeave:Connect(release))
		maid:add(cell.Activated:Connect(function()
			press += 1
			if held then
				held = false
				return
			end
			tap(i)
		end))
		maid:add(cell.MouseButton2Click:Connect(function()
			mark(i)
		end))
		cells[i] = cell
	end

	local function choose(value: boolean)
		if flagging ~= value then
			flagging = value
			Sound.play("tap")
			paint()
		end
	end
	for n, name in { "Open", "Flag" } do
		local button = Kit.new("TextButton", {
			Name = name,
			Text = name,
			FontFace = Theme.Title,
			TextSize = 18,
			Corner = Theme.Corner.key,
			Theme = { BackgroundColor3 = "card", TextColor3 = "text" },
			Parent = root,
		})
		Kit.key(button)
		Motion.press(button)
		maid:add(button.Activated:Connect(function()
			choose(n == 2)
		end))
		modes[n] = button
	end
	Keys.bind(maid, { Enum.KeyCode.F }, function()
		choose(not flagging)
	end)

	-- Layout ------------------------------------------------------------------

	local function put(object: GuiObject, x: number, y: number, width: number, height: number)
		object.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
		object.Size = UDim2.fromOffset(math.floor(width), math.floor(height))
	end

	local function place(m: typeof(myMeter), x: number, y: number, width: number)
		put(m.row, x, y, width, 26)
		put(m.label, 0, 0, width - 36, 16)
		put(m.percent, width - 36, 0, 36, 16)
		put(m.bar.frame, 0, 18, width, 8)
	end

	-- The buttons go under the field, or beside it where that gives bigger squares.
	local function layout()
		local width, height = root.AbsoluteSize.X, root.AbsoluteSize.Y
		if width < 1 or height < 1 then
			return
		end
		local gap = Theme.Gap.s
		local under = math.min((width - 4) // Board.COLS, (height - 26 - 44 - gap * 2 - 8) // rows)
		local beside = math.min((width - COLUMN - gap - 4) // Board.COLS, (height - 4) // rows)
		local side = beside > under
		local cell = math.min(LARGEST, if side then beside else under)
		local w, h = cell * Board.COLS + 4, cell * rows + 4
		note.TextWrapped = side
		note.TextSize = if side then Theme.Size.Tag else Theme.Size.Label
		if side then
			local left, top = (width - w - gap - COLUMN) // 2, (height - h) // 2
			local x = left + w + gap
			put(board, left, top, w, h)
			place(myMeter, x, top, COLUMN)
			place(theirMeter, x, top + 34, COLUMN)
			put(note, x, top + 70, COLUMN, 36)
			put(frozen, x, top + 112, COLUMN, 52)
			put(modes[1], x, top + h - 100, COLUMN - 3, 44)
			put(modes[2], x, top + h - 48, COLUMN - 3, 44)
		else
			local top = (height - (26 + h + 44 + gap * 2)) // 2
			local across = math.max(w, math.min(width - 6, 300))
			local left = (width - across) // 2
			local half = (across - gap * 2) // 2
			place(myMeter, left, top, if state.solo then across else half)
			place(theirMeter, left + across - half, top, half)
			put(frozen, left, top - 4, across, 32)
			put(board, (width - w) // 2, top + 26 + gap, w, h)
			local y = top + 26 + gap * 2 + h
			local button = math.min(110, (across - 110) // 2)
			put(modes[1], left, y, button, 44)
			put(modes[2], left + button + gap, y, button, 44)
			put(note, left + button * 2 + gap * 2, y, across - button * 2 - gap * 2, 44)
		end
		local text = math.floor(cell * 0.66)
		for i, object in cells do
			local x, y = (i - 1) % Board.COLS, (i - 1) // Board.COLS
			put(object, x * cell + 3, y * cell + 3, cell - 2, cell - 2)
			object.TextSize = text
		end
		paint()
	end

	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	Theme.watch(root, paint)
	layout()
	paint()
	count()

	local function update(value: any, events: { Types.Event })
		state = value
		ctx.state = value
		local opened: { number } = {}
		for _, event in events do
			if event.kind == "resync" then
				pending = {}
			elseif event.kind == "boom" and event.seat == seat then
				pending[event.cell] = nil
				Sound.play("bad", "explosion")
				Motion.shake(board)
			elseif event.kind == "open" and event.seat == seat then
				Sound.play("good")
				opened = event.cells
			end
		end
		for i in pending do
			if state.cells[i] ~= Board.HIDDEN then
				pending[i] = nil
			end
		end
		paint()
		-- What has just opened lands, so the eye finds it.
		for _, i in opened do
			Motion.pop(cells[i], 0.6, 0.22)
		end
		count()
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
