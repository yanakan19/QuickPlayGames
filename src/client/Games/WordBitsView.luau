--!strict
-- Word Bits: a grid of letter pieces to drag about. A drop lands at once and is
-- scored here with the same Rules the server uses, so nothing waits for the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Types = require(ReplicatedStorage.Shared.Types)
local Board = require(ReplicatedStorage.Shared.Games.WordBits.Board)

local View = {}

local COLS, ROWS = Board.COLS, Board.ROWS
local HEAD = 58 -- score and the words made
local GAP = 6
local SLOP = 8 -- a press that moves less than this is not a drag

local HINT = "Drag pieces together to spell words"

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local state: any = ctx.state
	local pieces: { Board.Piece } = state.pieces
	local at: { Board.Spot } = {}
	local mine = false
	local cell = 40
	local shown = 0

	local root = maid:add(Kit.group({ Name = "WordBits", Parent = ctx.parent }))
	local score = Kit.text("", 24, {
		Name = "Score",
		AnchorPoint = Vector2.new(0.5, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = root,
	})
	local made = Kit.text(HINT, 14, {
		Name = "Words",
		AnchorPoint = Vector2.new(0.5, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = true,
		Theme = { TextColor3 = "quiet" },
		Parent = root,
	})
	local board = Kit.new("Frame", {
		Name = "Grid",
		AnchorPoint = Vector2.new(0.5, 0),
		Corner = 10,
		Theme = { BackgroundColor3 = "well" },
		Parent = root,
	})
	local squares: { Frame } = {}
	for i = 1, COLS * ROWS do
		squares[i] = Kit.new("Frame", {
			Name = "Square",
			Corner = 6,
			BackgroundTransparency = 0.6,
			Theme = { BackgroundColor3 = "line" },
			Parent = board,
		})
	end
	-- Where the piece in hand would land.
	local ghost = Kit.new("Frame", {
		Name = "Ghost",
		Corner = 8,
		BackgroundTransparency = 0.6,
		Visible = false,
		ZIndex = 2,
		Theme = { BackgroundColor3 = "you" },
		Parent = board,
	})

	local frames: { Frame } = {}
	local letters: { { TextLabel } } = {}
	local marks: { { Frame } } = {} -- a bar under a letter in a line that is no word
	for p, piece in pieces do
		local frame = Kit.new("Frame", {
			Name = "Piece" .. p,
			Corner = 8,
			ZIndex = 3,
			Theme = { BackgroundColor3 = "card" },
			Parent = board,
		})
		local stroke = Kit.outline(frame)
		stroke.Thickness = 2
		frames[p], letters[p], marks[p] = frame, {}, {}
		for i = 1, #piece.text do
			local letter = Kit.new("TextLabel", {
				Name = "Letter" .. i,
				Text = string.upper(string.sub(piece.text, i, i)),
				FontFace = Theme.Title,
				BackgroundTransparency = 1,
				Corner = 6,
				ZIndex = 4,
				Theme = { TextColor3 = "text", BackgroundColor3 = "you" },
				Parent = frame,
			})
			letters[p][i] = letter
			marks[p][i] = Kit.new("Frame", {
				Name = "Mark",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -2),
				Size = UDim2.new(0.6, 0, 0, 3),
				Visible = false,
				ZIndex = 5,
				Theme = { BackgroundColor3 = "onColor" },
				Parent = letter,
			})
		end
	end

	-- Catches every press on the grid, so the piece is picked by where it was.
	local zone = Kit.new("TextButton", {
		Name = "Zone",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 10,
		Parent = board,
	})

	local function spotPosition(col: number, row: number): UDim2
		return UDim2.fromOffset((col - 1) * cell + 1, (row - 1) * cell + 1)
	end

	local function sizeOf(piece: Board.Piece): UDim2
		local length = #piece.text * cell - 2
		return if piece.down then UDim2.fromOffset(cell - 2, length) else UDim2.fromOffset(length, cell - 2)
	end

	-- Colours, score and the list of words, from where the pieces are now.
	local function paint()
		local total, words, good, wrong = Board.score(pieces, at)
		for p, piece in pieces do
			for i = 1, #piece.text do
				local index = Board.cell(piece, at[p], i)
				local letter = letters[p][i]
				local right, bad = good[index] == true, wrong[index] == true
				letter.BackgroundTransparency = if right or bad then 0 else 1
				Theme.bind(letter, {
					BackgroundColor3 = if bad then "near" else "you",
					TextColor3 = if right or bad then "onColor" else "text",
				})
				marks[p][i].Visible = bad
			end
		end
		score.Text = "Score " .. total
		local parts = {}
		for i, word in words do
			parts[i] = `{string.upper(word.word)} {word.points}`
		end
		made.Text = if #parts > 0
			then table.concat(parts, "   ")
			elseif next(wrong) then "Marked letters are not a word yet"
			else HINT
		if total > shown then
			Sound.play("good")
			Motion.pulse(score, 1, 1.12)
		end
		shown = total
	end

	local function place(p: number, seconds: number?)
		local position = spotPosition(at[p][1], at[p][2])
		if seconds then
			Motion.to(frames[p], seconds, { Position = position }, Enum.EasingStyle.Quad)
		else
			frames[p].Position = position
		end
	end

	-- Dragging ----------------------------------------------------------------
	type Held = {
		input: InputObject,
		piece: number,
		grab: Vector2, -- finger minus the piece's corner
		start: Vector2,
		moved: boolean,
		col: number,
		row: number,
	}
	local held: Held? = nil

	local function pointOf(input: InputObject): Vector2
		return Vector2.new(input.Position.X, input.Position.Y) - board.AbsolutePosition
	end

	-- The piece under the finger, or the nearest within most of a square.
	local function pieceAt(point: Vector2): number?
		local best: number? = nil
		local near = cell * 0.7
		for p, piece in pieces do
			local low = Vector2.new((at[p][1] - 1) * cell, (at[p][2] - 1) * cell)
			local long = #piece.text * cell
			local high = low + if piece.down then Vector2.new(cell, long) else Vector2.new(long, cell)
			local off = Vector2.new(
				math.max(low.X - point.X, 0, point.X - high.X),
				math.max(low.Y - point.Y, 0, point.Y - high.Y)
			).Magnitude
			if off < near then
				best, near = p, off
			end
		end
		return best
	end

	-- The free square closest to where the piece is held, no more than one away.
	local function landing(p: number, corner: Vector2): (number?, number?)
		local x, y = corner.X / cell + 1, corner.Y / cell + 1
		local long = #pieces[p].text - 1
		local col = math.clamp(math.floor(x + 0.5), 1, COLS - (if pieces[p].down then 0 else long))
		local row = math.clamp(math.floor(y + 0.5), 1, ROWS - (if pieces[p].down then long else 0))
		local bestCol: number?, bestRow: number? = nil, nil
		local near = math.huge
		for dy = -1, 1 do
			for dx = -1, 1 do
				local c, r = col + dx, row + dy
				local off = (c - x) ^ 2 + (r - y) ^ 2
				if off < near and Board.fits(pieces, at, p, c, r) then
					bestCol, bestRow, near = c, r, off
				end
			end
		end
		return bestCol, bestRow
	end

	local function lift(p: number, up: boolean)
		local frame = frames[p]
		frame.ZIndex = if up then 7 else 3
		for i, letter in letters[p] do
			letter.ZIndex = if up then 8 else 4
			marks[p][i].ZIndex = if up then 9 else 5
		end
	end

	local function drop()
		local current = held
		if not current then
			return
		end
		held = nil
		ghost.Visible = false
		local p = current.piece
		lift(p, false)
		local changed = current.moved and (current.col ~= at[p][1] or current.row ~= at[p][2])
		if changed then
			at[p] = { current.col, current.row }
		end
		place(p, 0.1)
		if changed then
			Sound.play("tap", "letterTap")
			paint()
			ctx.act({ piece = p, col = current.col, row = current.row })
		end
	end

	local function move(input: InputObject)
		local current = held
		if not current then
			return
		end
		local point = pointOf(input)
		if not current.moved and (point - current.start).Magnitude < SLOP then
			return
		end
		current.moved = true
		local p = current.piece
		local corner = point - current.grab
		-- A finger hides what it holds, so the piece rides just above it.
		if current.input.UserInputType == Enum.UserInputType.Touch then
			corner -= Vector2.new(0, cell * 0.8)
		end
		frames[p].Position = UDim2.fromOffset(corner.X, corner.Y)
		local col, row = landing(p, corner)
		if col and row then
			current.col, current.row = col, row
		else
			current.col, current.row = at[p][1], at[p][2]
		end
		ghost.Position = spotPosition(current.col, current.row)
		ghost.Size = sizeOf(pieces[p])
		ghost.Visible = true
	end

	local function follows(input: InputObject): boolean
		local current = held
		if not current then
			return false
		elseif current.input.UserInputType == Enum.UserInputType.Touch then
			return input == current.input
		end
		return input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.MouseButton1
	end

	maid:add(zone.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if
			held
			or not mine
			or state.done
			or (kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch)
		then
			return
		end
		local point = pointOf(input)
		local p = pieceAt(point)
		if not p then
			return
		end
		local corner = Vector2.new((at[p][1] - 1) * cell + 1, (at[p][2] - 1) * cell + 1)
		held = {
			input = input,
			piece = p,
			grab = point - corner,
			start = point,
			moved = false,
			col = at[p][1],
			row = at[p][2],
		}
		lift(p, true)
	end))
	maid:add(UserInputService.InputChanged:Connect(function(input: InputObject)
		if follows(input) then
			move(input)
		end
	end))
	maid:add(UserInputService.InputEnded:Connect(function(input: InputObject)
		if follows(input) then
			move(input)
			drop()
		end
	end))

	-- State and layout --------------------------------------------------------
	local function adopt()
		held = nil
		ghost.Visible = false
		for p, spot in state.at do
			at[p] = { spot[1], spot[2] }
			lift(p, false)
			place(p)
		end
		paint()
	end

	local function fit()
		local width, height = ctx.parent.AbsoluteSize.X, ctx.parent.AbsoluteSize.Y
		if width < 1 or height < 1 then
			return
		end
		cell = math.floor(math.min(width / COLS, (height - HEAD - GAP) / ROWS, 64))
		local y = math.max(0, (height - HEAD - GAP - cell * ROWS) // 2)
		local wide = math.min(width, math.max(cell * COLS, 340))
		score.Position = UDim2.new(0.5, 0, 0, y)
		score.Size = UDim2.fromOffset(wide, 30)
		made.Position = UDim2.new(0.5, 0, 0, y + 30)
		made.Size = UDim2.fromOffset(wide, HEAD - 30)
		board.Position = UDim2.new(0.5, 0, 0, y + HEAD + GAP)
		board.Size = UDim2.fromOffset(cell * COLS, cell * ROWS)
		for i, square in squares do
			square.Position = UDim2.fromOffset((i - 1) % COLS * cell + 2, (i - 1) // COLS * cell + 2)
			square.Size = UDim2.fromOffset(cell - 4, cell - 4)
		end
		for p, piece in pieces do
			frames[p].Size = sizeOf(piece)
			place(p)
			for i, letter in letters[p] do
				local x = if piece.down then 0 else (i - 1) * cell
				local down = if piece.down then (i - 1) * cell else 0
				letter.Position = UDim2.fromOffset(x + 2, down + 2)
				letter.Size = UDim2.fromOffset(cell - 6, cell - 6)
				letter.TextSize = math.floor(cell * 0.58)
			end
		end
	end

	maid:add(ctx.parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	for p, spot in state.at do
		at[p] = { spot[1], spot[2] }
	end
	fit()
	shown = math.huge -- no cheer for what was already there
	paint()

	return {
		update = function(value: any, events: { Types.Event })
			state = value
			local resync = false
			for _, event in events do
				resync = resync or event.kind == "resync"
			end
			-- Ours may be a move ahead of the server's; at the end only its layout counts.
			if resync or state.done then
				adopt()
			end
		end,
		setTurn = function(value: boolean)
			mine = value
			if not value then
				drop()
			end
		end,
		destroy = function()
			held = nil
			maid:clean()
		end,
	}
end

return require(script.Parent.RoundRestart)(View)
