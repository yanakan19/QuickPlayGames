--!strict
-- Word Chain: the words so far, newest at the bottom, the word you are typing, and
-- a keyboard. A new word lands letter by letter; only accepted words are shown.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LetterKeys = require(script.Parent.LetterKeys)
local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.WordChain.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local ROWS = 4
local LONGEST = Rules.LONGEST

local View = {}

type Tile = { face: Frame, letter: TextLabel }

local function tiles(parent: Instance, name: string): (Frame, { Tile })
	local row = Kit.group({ Name = name, Parent = parent })
	local list: { Tile } = {}
	for i = 1, LONGEST do
		local face = Kit.new(
			"Frame",
			{ Name = "Tile" .. i, Corner = 6, Theme = { BackgroundColor3 = "card" }, Parent = row }
		)
		local letter = Kit.text("", 18, {
			Name = "Letter",
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.None,
			FontFace = Theme.Title,
			Parent = face,
		})
		list[i] = { face = face, letter = letter }
	end
	return row, list
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local me: number = ctx.seat
	local state: any = ctx.state
	local them: string = (ctx :: any).opponent or "Them"
	local active, alive, moving, waiting = false, true, false, false
	local typed = state.letter
	local used: { [string]: boolean } = {}
	local cell, rowWidth = 30, 340
	local shownRows = ROWS -- fewer on a short screen, so tiles stay readable

	local root = maid:add(Kit.group({ Name = "WordChain", ClipsDescendants = true, Parent = ctx.parent }))
	local lives = Kit.group({ Name = "Lives", Parent = root })
	local function side(name: string, token: Theme.Token, right: boolean): { Frame }
		Kit.text(name, 14, {
			Position = UDim2.new(if right then 0.5 else 0, 0, 0, 0),
			Size = UDim2.new(0.5, -60, 1, 0),
			TextXAlignment = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
			Theme = { TextColor3 = token },
			Parent = lives,
		})
		local out: { Frame } = {}
		for i = 1, Rules.LIVES do
			out[i] = Kit.new("Frame", {
				Name = name .. "Life" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(
					if right then 1 else 0.5,
					(i - 1) * 16 - (if right then 48 else 52),
					0.5,
					0
				),
				Size = UDim2.fromOffset(11, 11),
				Corner = 1,
				Theme = { BackgroundColor3 = token },
				Parent = lives,
			})
		end
		return out
	end
	local myLives = side("You", "you", false)
	local theirLives = side(them, "opp", true)

	local history = Kit.group({ Name = "History", Parent = root })
	local rows: { { frame: Frame, tiles: { Tile } } } = {}
	for i = 1, ROWS do
		local frame, list = tiles(history, "Word" .. i)
		rows[i] = { frame = frame, tiles = list }
	end
	local note = Kit.text("", 16, {
		Name = "Status",
		FontFace = Theme.Title,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = root,
	})
	local entry, entryTiles = tiles(root, "Entry")
	local press: (string) -> ()
	local keyboard = LetterKeys.new(root, maid, function(letter)
		press(letter)
	end)
	local erase: () -> ()
	local submit: () -> ()
	local pass: () -> ()
	local eraseButton = Kit.button("Delete", "plain", function()
		erase()
	end, { Name = "Delete", TextSize = 18, Parent = root })
	local passButton = Kit.button("Pass", "plain", function()
		pass()
	end, { Name = "Pass", TextSize = 18, Parent = root })
	local enterButton = Kit.button("Enter", "main", function()
		submit()
	end, { Name = "Enter", TextSize = 18, Parent = root })

	-- Centre `count` tiles of a row.
	local function place(list: { Tile }, count: number)
		local x = (rowWidth - count * cell - (count - 1) * 3) // 2
		for i, tile in list do
			tile.face.Visible = i <= count
			tile.face.Position = UDim2.fromOffset(x + (i - 1) * (cell + 3), 0)
			tile.face.Size = UDim2.fromOffset(cell, cell)
			tile.letter.TextSize = math.floor(cell * 0.6)
		end
	end

	local function canType(): boolean
		return active and state.turn == me and not moving and not waiting and not state.winner
	end

	local function paintEntry()
		local mine = state.turn == me and not state.winner
		entry.Visible = mine
		local length = math.max(Rules.shortest(#state.words), #typed)
		place(entryTiles, length)
		for i, tile in entryTiles do
			local letter = string.sub(typed, i, i)
			if letter ~= "" and tile.letter.Text == "" then
				Motion.pop(tile.face, 0.6, 0.15)
			end
			tile.letter.Text = string.upper(letter)
			Theme.bind(
				tile.face,
				{ BackgroundColor3 = if letter == "" then "well" elseif waiting then "line" else "card" }
			)
		end
		local can = canType()
		for _, button in { eraseButton, passButton, enterButton } do
			button.Active = can
			button.BackgroundTransparency = if can then 0 else 0.7
			button.TextTransparency = if can then 0 else 0.5
		end
	end

	-- The newest ROWS words, oldest at the top.
	local function paintHistory()
		local words: { string } = state.words
		for i, row in rows do
			local at = #words - ROWS + i
			local word = if i > ROWS - shownRows then words[at] else nil
			row.frame.Visible = word ~= nil
			if word then
				local mine = state.by[at] == me
				place(row.tiles, #word)
				for j = 1, #word do
					local tile = row.tiles[j]
					tile.letter.Text = string.upper(string.sub(word, j, j))
					Theme.bind(tile.face, { BackgroundColor3 = if mine then "youSoft" else "oppSoft" })
				end
				row.frame.BackgroundTransparency = 1
			end
		end
	end

	local function paint()
		paintHistory()
		for i = 1, Rules.LIVES do
			myLives[i].BackgroundTransparency = if i <= state.lives[me] then 0 else 0.8
			theirLives[i].BackgroundTransparency = if i <= state.lives[3 - me] then 0 else 0.8
		end
		if state.winner then
			note.Text = if state.winner == me
				then "You win"
				elseif state.winner == 0 then "Level"
				else them .. " wins"
		else
			local need = "a word starting with " .. string.upper(state.letter)
			note.Text = if state.turn == me then "Type " .. need else them .. " needs " .. need
		end
		Theme.bind(note, { TextColor3 = if state.turn == me then "you" else "opp" })
		paintEntry()
	end

	function press(letter: string)
		if not canType() or #typed >= LONGEST then
			return
		end
		typed ..= letter
		Sound.play("tap", "letterTap")
		paintEntry()
	end
	function erase()
		if canType() and #typed > 1 then
			typed = string.sub(typed, 1, -2)
			paintEntry()
		end
	end
	function submit()
		if not canType() then
			return
		end
		local why = Rules.refusal(typed, state.letter, #state.words, used)
		if why then
			note.Text = why
			Sound.play("bad", "wrong")
			Motion.shake(entry)
			return
		end
		waiting = true
		paintEntry()
		ctx.act({ word = typed })
	end
	function pass()
		if canType() then
			waiting = true
			paintEntry()
			ctx.act({ pass = true })
		end
	end
	Keys.bind(maid, { Enum.KeyCode.Return, Enum.KeyCode.Backspace }, function(key)
		if key == Enum.KeyCode.Return then
			submit()
		else
			erase()
		end
	end)

	local function layout()
		local width, height = ctx.parent.AbsoluteSize.X, ctx.parent.AbsoluteSize.Y
		if width < 1 or height < 1 then
			return
		end
		rowWidth = math.min(width, 440)
		local keyHeight = math.clamp(math.floor(height * 0.11), 44, 54)
		local rowGap = if height < 360 then 2 else 6
		local keys = keyHeight * 3 + rowGap * 2
		local spare = height - keys - 44 - 20 - 22 - 16
		shownRows = if spare < 150 then 3 else ROWS
		cell = math.clamp(
			(spare - 4 * shownRows) // (shownRows + 1),
			18,
			math.min(38, (rowWidth - 3 * 7) // LONGEST)
		)
		local total = 20 + shownRows * (cell + 4) + 22 + cell + 6 + 44 + 6 + keys
		local y = math.max(0, (height - total) // 2)
		local left = (width - rowWidth) // 2
		lives.Position = UDim2.fromOffset(left, y)
		lives.Size = UDim2.fromOffset(rowWidth, 18)
		y += 20
		history.Position = UDim2.fromOffset(left, y)
		history.Size = UDim2.fromOffset(rowWidth, shownRows * (cell + 4))
		for i, row in rows do
			row.frame.Position = UDim2.fromOffset(0, (i - 1 - (ROWS - shownRows)) * (cell + 4))
			row.frame.Size = UDim2.fromOffset(rowWidth, cell)
		end
		y += shownRows * (cell + 4)
		note.Position = UDim2.fromOffset(0, y)
		note.Size = UDim2.new(1, 0, 0, 20)
		y += 22
		entry.Position = UDim2.fromOffset(left, y)
		entry.Size = UDim2.fromOffset(rowWidth, cell)
		y += cell + 6
		local third = (rowWidth - 16) // 3
		for i, button in { eraseButton, passButton, enterButton } do
			button.Position = UDim2.fromOffset(left + (i - 1) * (third + 8), y)
			button.Size = UDim2.fromOffset(third, 44)
		end
		y += 50
		local keysWidth = math.min(width - 6, 560)
		keyboard.layout(keysWidth, keyHeight, rowGap)
		keyboard.frame.Position = UDim2.fromOffset((width - keysWidth) // 2, y)
		paint()
	end
	for _, word in state.words do
		used[word] = true
	end
	maid:add(ctx.parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()

	return {
		update = function(newState: any, events: { Types.Event })
			state = newState
			moving = true
			local keep = false
			for _, event in events do
				if event.kind == "resync" then
					keep = true
				elseif event.kind == "word" then
					used[event.word] = true
					paintHistory()
					entry.Visible = false
					local row = rows[ROWS]
					note.Text = (if event.seat == me then "You play " else them .. " plays ")
						.. string.upper(event.word)
					Theme.bind(note, { TextColor3 = if event.seat == me then "you" else "opp" })
					-- letters drop in one at a time
					for j = 1, #event.word do
						row.tiles[j].face.Visible = false
					end
					for j = 1, #event.word do
						local tile = row.tiles[j]
						tile.face.Visible = true
						Motion.pop(tile.face, 0.2, 0.25)
						Sound.play("tap", "letterReveal")
						Motion.wait(0.08)
						if not alive then
							return
						end
					end
					Motion.pulse(row.tiles[#event.word].face, 1, 1.35)
					Motion.wait(0.35)
				elseif event.kind == "pass" then
					local token = if event.seat == me then myLives else theirLives
					local lost = token[state.lives[event.seat] + 1]
					note.Text = if event.seat == me then "You lose a life" else them .. " loses a life"
					if lost then
						Motion.to(lost, 0.6, { BackgroundTransparency = 0.8 })
						Motion.pulse(lost, 2, 1.8)
					end
					Sound.play("bad")
					Motion.wait(0.7)
				end
				if not alive then
					return
				end
			end
			moving, waiting = false, false
			if not keep then
				typed = state.letter
			end
			paint()
		end,
		setTurn = function(value: boolean)
			active = value
			paintEntry()
		end,
		busy = function(): boolean
			return moving
		end,
		destroy = function()
			alive = false
			maid:clean()
		end,
	}
end

return View
