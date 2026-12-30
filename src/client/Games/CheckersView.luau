--!strict
-- Checkers with your side at the bottom. Tap a piece then a lit square, or drag.
-- Pieces that have to jump are ringed. Yours carry a circle, theirs a diamond.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Board = require(ReplicatedStorage.Shared.Games.Checkers.Board)
local Types = require(ReplicatedStorage.Shared.Types)

local NOTE, GAP = 24, 4
local GLIDE = 0.38 -- slow enough to follow
local FADE = 0.3 -- a jumped piece leaving
local DRAG_START = 8 -- pixels before a press becomes a drag

type Press = { input: InputObject, square: number, start: Vector3, dragging: boolean, again: boolean }
type Piece = { frame: Frame, scale: UIScale, value: number }

local View = {}

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat = ctx.seat
	local current: any = ctx.state
	local white: boolean = current.white == seat
	local side = if white then 1 else -1
	local myTurn = false -- the frame says this side may move
	local predicted: { from: number, to: number }? = nil -- drawn, waiting for the server
	local selected: number? = nil
	local press: Press? = nil
	local alive = true
	local settlesAt = 0 -- when the last move has finished moving

	local board: { number } = {}
	local pieces: { [number]: Piece } = {}
	local squares: { TextButton } = {}
	local marks: { Instance } = {}

	local root = maid:add(Kit.group({ Name = "Checkers", Parent = ctx.parent }))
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
		Theme = { BackgroundColor3 = "quiet" },
		Parent = stack,
	})
	local under = Kit.group({ Name = "Squares", ZIndex = 1, Parent = base })
	local field = Kit.group({ Name = "Pieces", ZIndex = 2, Parent = base })
	local over = Kit.group({ Name = "Marks", ZIndex = 3, Parent = base })

	-- Column and row on screen, 0..7 from the top left.
	local function cell(square: number): (number, number)
		local file, rank = (square - 1) % 8, (square - 1) // 8
		if white then
			return file, 7 - rank
		end
		return 7 - file, rank
	end

	local function spot(square: number): UDim2
		local column, row = cell(square)
		return UDim2.fromScale((column + 0.5) / 8, (row + 0.5) / 8)
	end

	local function squareAt(position: Vector3): number?
		local at, size = base.AbsolutePosition, base.AbsoluteSize
		local column = math.floor((position.X - at.X) / size.X * 8)
		local row = math.floor((position.Y - at.Y) / size.Y * 8)
		if column < 0 or column > 7 or row < 0 or row > 7 then
			return nil
		end
		if white then
			return (7 - row) * 8 + column + 1
		end
		return row * 8 + (7 - column) + 1
	end

	local function mine(piece: number): boolean
		return piece * side > 0
	end

	-- A centred part of a piece, sized as a share of it.
	local function part(parent: Instance, x: number, y: number, w: number, h: number): Frame
		return Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(w, h),
			Theme = { BackgroundColor3 = "onColor" },
			Parent = parent,
		})
	end

	local function newPiece(value: number): Piece
		local own = mine(value)
		local colour: Theme.Token = if own then "you" else "opp"
		local frame = Kit.new("Frame", {
			Name = "Piece",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(1 / 8, 1 / 8),
			BackgroundTransparency = 1,
			Parent = field,
		})
		local function disc(y: number, token: Theme.Token): Frame
			local made = part(frame, 0.5, y, 0.8, 0.8)
			Theme.bind(made, { BackgroundColor3 = token })
			Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = made })
			Kit.new("UIStroke", { Thickness = 1.5, Theme = { Color = "onColor" }, Parent = made })
			return made
		end
		disc(0.53, colour) -- the edge of the disc, for some depth
		local top = disc(0.47, colour)
		-- Without colour-blind symbols, both sides have the same faint inner ring.
		local symbols = ctx.colourBlind == true
		local plain = own or not symbols
		local mark = part(top, 0.5, 0.5, if plain then 0.68 else 0.5, if plain then 0.68 else 0.5)
		mark.Name = "Mark"
		mark.BackgroundTransparency = 1
		mark.Rotation = if plain then 0 else 45
		if plain then
			Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = mark })
		end
		Kit.new("UIStroke", {
			Thickness = 2,
			Transparency = if symbols then 0 else 0.6,
			Theme = { Color = "onColor" },
			Parent = mark,
		})
		if math.abs(value) == 2 then
			local crown = part(top, 0.5, 0.5, 1, 1)
			crown.Name = "Crown"
			crown.BackgroundTransparency = 1
			part(crown, 0.5, 0.62, 0.46, 0.13)
			for i, x in { 0.32, 0.5, 0.68 } do
				local point = part(crown, x, if i == 2 then 0.43 else 0.48, 0.14, 0.14)
				point.Rotation = 45
				part(crown, x, 0.54, 0.09, 0.1)
			end
		end
		local scale = Kit.new("UIScale", { Parent = frame })
		return { frame = frame, scale = scale, value = value }
	end

	local function place(square: number, value: number)
		board[square] = value
		local made = newPiece(value)
		made.frame.Position = spot(square)
		pieces[square] = made
	end

	-- Highlights ----------------------------------------------------------------

	local function myTurnNow(): boolean
		return myTurn and not predicted and not current.done and current.turn == seat
	end

	local function hops(): { Board.Hop }
		return if myTurnNow() then Board.hops(board, side, current.chain) else {}
	end

	local function targets(from: number): { number }
		local out: { number } = {}
		for _, hop in hops() do
			if hop.from == from then
				table.insert(out, hop.to)
			end
		end
		return out
	end

	local function mark(parent: Instance, size: number, see: number, token: Theme.Token): Frame
		local frame = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(size, size),
			BackgroundTransparency = see,
			Theme = { BackgroundColor3 = token },
			Parent = parent,
		})
		table.insert(marks, frame)
		return frame
	end

	local function onTop(square: number, size: number): Frame
		local frame = mark(over, size / 8, 0, "you")
		frame.Position = spot(square)
		Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = frame })
		return frame
	end

	local function refresh()
		for _, old in marks do
			old:Destroy()
		end
		marks = {}
		local last = predicted or current.last
		if last then
			mark(squares[last.from], 1, 0.65, "near")
			mark(squares[last.to], 1, 0.5, "near")
		end
		local open = hops()
		local jumping = open[1] ~= nil and open[1].over ~= nil
		if jumping then
			local ringed: { [number]: boolean } = {}
			for _, hop in open do
				if not ringed[hop.from] then
					ringed[hop.from] = true
					local frame = onTop(hop.from, 0.94)
					frame.Name = "Must"
					frame.BackgroundTransparency = 1
					Kit.new("UIStroke", { Thickness = 3, Theme = { Color = "good" }, Parent = frame })
				end
			end
		end
		if selected then
			mark(squares[selected], 1, 0.35, "you")
			for _, to in targets(selected) do
				local dot = onTop(to, 0.36)
				dot.Name = "Target"
				Kit.new("UIStroke", { Thickness = 2, Theme = { Color = "onColor" }, Parent = dot })
			end
		end
		note.Text = if not jumping then "" elseif current.chain > 0 then "Jump again!" else "You must jump"
	end

	local function deselect()
		selected = nil
		refresh()
	end

	-- Moving pieces -------------------------------------------------------------

	local function redraw()
		for _, piece in pieces do
			piece.frame:Destroy()
		end
		pieces = {}
		board = table.create(64, 0)
		for square, value in current.board do
			if value ~= 0 then
				place(square, value)
			end
		end
		refresh()
	end

	-- A jumped piece shrinks away.
	local function remove(square: number)
		local piece = pieces[square]
		if not piece then
			return
		end
		pieces[square] = nil
		board[square] = 0
		Motion.to(piece.scale, FADE, { Scale = 0 })
		task.delay(FADE + 0.01, function()
			if alive then
				piece.frame:Destroy()
			end
		end)
	end

	-- `move` is an event from the server, or our own prediction shaped like one.
	local function animate(move: any, instant: boolean)
		local piece = pieces[move.from]
		if not piece then
			return
		end
		pieces[move.from] = nil
		pieces[move.to] = piece
		board[move.to], board[move.from] = piece.value, 0
		if move.over then
			remove(move.over)
		end
		if instant or Motion.reduced() then
			piece.frame.Position = spot(move.to)
		else
			piece.frame.ZIndex = 2
			Motion.to(piece.frame, GLIDE, { Position = spot(move.to) })
			task.delay(GLIDE, function()
				if alive and piece.frame.Parent then
					piece.frame.ZIndex = 1
				end
			end)
		end
		-- With less movement nothing glides, but the beat is kept.
		settlesAt = os.clock() + (if instant then FADE else GLIDE)
		if move.crowned then
			piece.frame:Destroy()
			place(move.to, piece.value * 2)
			Motion.pop(pieces[move.to].frame, 0.5)
		end
		Sound.play("place", "wood")
	end

	-- Draws our move at once, then sends it.
	local function commit(from: number, to: number, instant: boolean)
		local value = board[from]
		local far = if side > 0 then to > 56 else to <= 8
		local jumped = math.abs((to - 1) % 8 - (from - 1) % 8) == 2
		predicted = { from = from, to = to }
		selected = nil
		animate({
			from = from,
			to = to,
			over = if jumped then (from + to) // 2 else nil,
			crowned = math.abs(value) == 1 and far,
		}, instant)
		refresh()
		ctx.act({ from = from, to = to })
	end

	-- Input -----------------------------------------------------------------------

	local function down(square: number, input: InputObject)
		if press or not myTurnNow() then
			return
		end
		if selected and table.find(targets(selected), square) then
			commit(selected, square, false)
		elseif mine(board[square]) and #targets(square) > 0 then
			local again = selected == square
			selected = square
			press =
				{ input = input, square = square, start = input.Position, dragging = false, again = again }
			Sound.play("tap")
			refresh()
		else
			-- A piece that may not move while another has to jump.
			local open = hops()
			if mine(board[square]) and open[1] and open[1].over then
				Sound.play("bad", "wrong")
				Motion.pulse(note, 1, 1.15)
			end
			-- In the middle of a run the jumping piece stays picked.
			selected = if current.chain > 0 then current.chain else nil
			refresh()
		end
	end

	local function held(input: InputObject): Press?
		local now = press
		if not now then
			return nil
		end
		if now.input.UserInputType == Enum.UserInputType.Touch then
			return if input == now.input then now else nil
		end
		local kind = input.UserInputType
		return if kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.MouseButton1
			then now
			else nil
	end

	local function drop()
		local now = press
		press = nil
		if now and now.dragging then
			local piece = pieces[now.square]
			if piece then
				piece.frame.ZIndex = 1
				piece.frame.Position = spot(now.square)
				piece.scale.Scale = 1
			end
		end
	end

	for square = 1, 64 do
		local column, row = cell(square)
		local button: TextButton = Kit.new("TextButton", {
			Name = Board.name(square),
			Position = UDim2.fromScale(column / 8, row / 8),
			Size = UDim2.fromScale(1 / 8, 1 / 8),
			Theme = { BackgroundColor3 = "well" },
			Parent = under,
		})
		squares[square] = button
		button.InputBegan:Connect(function(input: InputObject)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
				down(square, input)
			end
		end)
	end

	maid:add(UserInputService.InputChanged:Connect(function(input: InputObject)
		local now = held(input)
		if not now then
			return
		end
		local piece = pieces[now.square]
		if not piece then
			return
		end
		if not now.dragging then
			if (input.Position - now.start).Magnitude < DRAG_START then
				return
			end
			now.dragging = true
			piece.frame.ZIndex = 5
			-- Bigger under a finger, so it can still be seen.
			piece.scale.Scale = if now.input.UserInputType == Enum.UserInputType.Touch then 1.5 else 1.15
		end
		local at, size = base.AbsolutePosition, base.AbsoluteSize
		piece.frame.Position =
			UDim2.fromScale((input.Position.X - at.X) / size.X, (input.Position.Y - at.Y) / size.Y)
	end))
	maid:add(UserInputService.InputEnded:Connect(function(input: InputObject)
		local now = held(input)
		if not now then
			return
		end
		local dragged = now.dragging
		drop()
		if not dragged then
			if now.again and current.chain == 0 then
				deselect()
			end
			return
		end
		local to = squareAt(input.Position)
		if to and table.find(targets(now.square), to) then
			commit(now.square, to, true)
		else
			refresh()
		end
	end))

	-- Layout and theme --------------------------------------------------------

	local function layout()
		local size = root.AbsoluteSize
		local width = math.floor(math.min(size.X, size.Y - 2 * (NOTE + GAP)) / 8) * 8
		if width <= 0 then
			return
		end
		stack.Size = UDim2.fromOffset(width, width + 2 * (NOTE + GAP)) -- the board stays centred
		base.Size = UDim2.fromOffset(width, width)
	end

	-- Both tones are mixed from the colour underneath, differently in each theme.
	local painted = ""
	local function paint()
		if painted == Theme.name then
			return
		end
		painted = Theme.name
		local light, dark = 0.06, 0.5
		if painted == "dark" then
			light, dark = 0.72, 0.3
		end
		for square, button in squares do
			local isDark = ((square - 1) % 8 + (square - 1) // 8) % 2 == 0
			button.BackgroundTransparency = if isDark then dark else light
		end
	end

	redraw()
	paint()
	layout()
	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	maid:add(base:GetPropertyChangedSignal("BackgroundColor3"):Connect(paint))

	local function matches(): boolean
		for square = 1, 64 do
			if board[square] ~= current.board[square] then
				return false
			end
		end
		return true
	end

	-- In the middle of a run the piece that must jump on is picked already.
	local function pickChain()
		if myTurnNow() and current.chain > 0 then
			selected = current.chain
		end
		refresh()
	end

	local function update(state: any, events: { Types.Event })
		current = state
		local finished = false
		for _, event in events do
			if event.kind == "resync" then
				predicted, selected = nil, nil
				drop()
				redraw()
			elseif event.kind == "move" then
				if event.seat == seat and predicted then
					predicted = nil
				else
					drop()
					selected = nil
					animate(event, false)
				end
				-- Ours too: nothing else happens until the board is still.
				task.wait(math.max(0, settlesAt - os.clock()))
			elseif event.kind == "over" then
				finished = true
			end
		end
		if not predicted and not matches() then
			redraw()
		end
		if finished then
			predicted, selected = nil, nil
			refresh()
			task.wait(0.9)
		end
		pickChain()
	end

	return {
		update = update,
		setTurn = function(value: boolean)
			myTurn = value
			if not value then
				drop()
				selected = nil
			end
			pickChain()
		end,
		destroy = function()
			alive = false
			maid:clean()
		end,
	}
end

return View
