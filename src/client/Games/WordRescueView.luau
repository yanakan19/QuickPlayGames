--!strict
-- Word Rescue: a hint, six balloons, the word's letters and a keyboard. The other
-- player shows as six small diamonds: the balloons they have left on their word.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Types = require(ReplicatedStorage.Shared.Types)

local View = {}

local KEY_ROWS = { "qwertyuiop", "asdfghjkl", "zxcvbnm" }
local BALLOONS = 6
local LONGEST = 9 -- letters in the longest word

type Balloon = {
	holder: Frame,
	body: Frame,
	scale: UIScale,
	stroke: UIStroke,
	shine: Frame,
	knot: Frame,
	string: Frame,
}
type Slot = { face: Frame, letter: TextLabel, line: Frame }
type Key = { button: TextButton, bar: Frame }

local function middle(props: { [string]: any }): { [string]: any }
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	return props
end

local function makeBalloon(parent: Instance, i: number): Balloon
	local holder = Kit.group({ Name = "Balloon" .. i, Parent = parent })
	local thread = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.7),
		Size = UDim2.new(0, 2, 0.3, 0),
		Theme = { BackgroundColor3 = "quiet" },
		Parent = holder,
	})
	local knot = Kit.new(
		"Frame",
		middle({
			Position = UDim2.fromScale(0.5, 0.7),
			Size = UDim2.fromOffset(8, 8),
			Rotation = 45,
			Theme = { BackgroundColor3 = "you" },
			Parent = holder,
		})
	)
	local body = Kit.new(
		"Frame",
		middle({
			Name = "Body",
			Position = UDim2.fromScale(0.5, 0.35),
			Size = UDim2.fromScale(1, 0.7),
			Corner = 1,
			Theme = { BackgroundColor3 = "you" },
			Parent = holder,
		})
	)
	local stroke = Kit.new("UIStroke", { Thickness = 2, Theme = { Color = "you" }, Parent = body })
	local shine = Kit.new("Frame", {
		Position = UDim2.fromScale(0.2, 0.16),
		Size = UDim2.fromScale(0.18, 0.22),
		BackgroundTransparency = 0.45,
		Corner = 1,
		Theme = { BackgroundColor3 = "onBrand" }, -- white in both themes
		Parent = body,
	})
	local scale = Kit.new("UIScale", { Parent = body })
	return {
		holder = holder,
		body = body,
		scale = scale,
		stroke = stroke,
		shine = shine,
		knot = knot,
		string = thread,
	}
end

-- A popped balloon leaves its outline, so the count of lost ones is plain.
local function setBalloon(balloon: Balloon, up: boolean)
	balloon.scale.Scale = 1
	balloon.body.BackgroundTransparency = if up then 0 else 1
	Theme.bind(balloon.stroke, { Color = if up then "you" else "line" })
	balloon.shine.Visible = up
	balloon.knot.Visible = up
	balloon.string.Visible = up
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local alive = true
	local mine = false
	local busy = false -- a finished word is being shown
	local state: any = ctx.state
	local solo: boolean = state.solo == true
	-- what is on the screen
	local number: number = state.number
	local tried: { [string]: boolean } = {}
	local sent: { [string]: boolean } = {}

	local root = maid:add(Kit.group({ Name = "WordRescue", Parent = ctx.parent }))
	local hint = Kit.text("", Theme.Size.Heading, {
		Name = "Hint",
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = root,
	})
	local them = Kit.group({ Name = "Them", Visible = not solo, Parent = root })
	Kit.text("Them", Theme.Size.Label, {
		Size = UDim2.fromOffset(40, 16),
		Theme = { TextColor3 = "opp" },
		Parent = them,
	})
	local theirDots: { Frame } = {}
	for i = 1, BALLOONS do
		theirDots[i] = Kit.new(
			"Frame",
			middle({
				Name = "Theirs" .. i,
				Position = UDim2.fromOffset(46 + (i - 1) * 14, 8),
				Size = UDim2.fromOffset(8, 8),
				Rotation = 45,
				Theme = { BackgroundColor3 = "opp" },
				Parent = them,
			})
		)
	end

	local sky = Kit.group({ Name = "Balloons", Parent = root })
	local balloons: { Balloon } = {}
	for i = 1, BALLOONS do
		balloons[i] = makeBalloon(sky, i)
	end

	local word = Kit.group({ Name = "Word", Parent = root })
	local slots: { Slot } = {}
	for i = 1, LONGEST do
		local face = Kit.new("Frame", {
			Name = "Slot" .. i,
			Corner = 8,
			Theme = { BackgroundColor3 = "card" },
			Parent = word,
		})
		local letter = Kit.text("", 24, {
			Name = "Letter",
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.None,
			FontFace = Theme.Title,
			Parent = face,
		})
		local line = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.new(0.7, 0, 0, 3),
			Corner = 1,
			Theme = { BackgroundColor3 = "quiet" },
			Parent = face,
		})
		slots[i] = { face = face, letter = letter, line = line }
	end

	local note = Kit.text("", Theme.Size.Body, {
		Name = "Note",
		TextXAlignment = Enum.TextXAlignment.Center,
		Theme = { TextColor3 = "quiet" },
		Parent = root,
	})
	local keyboard = Kit.group({ Name = "Keyboard", Parent = root })
	local keys: { [string]: Key } = {}

	local missed = Kit.group({ Name = "Missed", Visible = false, Parent = root })
	Kit.text("Words you did not solve", Theme.Size.Body, {
		TextXAlignment = Enum.TextXAlignment.Center,
		Theme = { TextColor3 = "quiet" },
		Parent = missed,
	})
	local missedList = Kit.text("", Theme.Size.Heading, {
		Name = "List",
		Position = UDim2.fromOffset(0, 28),
		Size = UDim2.new(1, 0, 1, -28),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		Parent = missed,
	})

	-- Drawing -------------------------------------------------------------
	local function paintKey(letter: string, result: boolean?)
		local key = keys[letter]
		local background: Theme.Token = "card"
		local ink: Theme.Token = "text"
		if result == true then
			background, ink = "good", "onColor"
		elseif result == false then
			background, ink = "well", "quiet"
		elseif sent[letter] then
			background = "line"
		end
		Theme.bind(key.button, { BackgroundColor3 = background, TextColor3 = ink })
		key.bar.Visible = result == true -- a second clue besides colour
	end

	local wordWidth, wordHeight = 0, 0
	local length = 0
	local function placeSlots()
		local count = math.max(length, 1)
		local gap = 4
		local wide = math.min(44, (wordWidth - gap * (count - 1)) // count)
		local left = (wordWidth - wide * count - gap * (count - 1)) // 2
		for i, slot in slots do
			slot.face.Visible = i <= length
			slot.face.Position = UDim2.fromOffset(left + (i - 1) * (wide + gap), 0)
			slot.face.Size = UDim2.fromOffset(wide, wordHeight)
			slot.letter.TextSize = math.floor(math.min(wide * 0.85, wordHeight * 0.65))
		end
	end

	-- `shown` has "_" for a hidden letter; `full` fills those in as missed ones.
	local function paintWord(shown: string, full: string?, solved: boolean?)
		if #shown ~= length then
			length = #shown
			placeSlots()
		end
		for i = 1, length do
			local slot = slots[i]
			local letter = string.sub(shown, i, i)
			local lost = letter == "_" and full ~= nil
			if lost then
				letter = string.sub(full :: string, i, i)
			elseif letter == "_" then
				letter = ""
			end
			slot.letter.Text = string.upper(letter)
			slot.line.Visible = letter == ""
			local background: Theme.Token = if solved
				then "good"
				elseif lost then "oppSoft"
				elseif letter == "" then "well"
				else "card"
			Theme.bind(slot.face, { BackgroundColor3 = background })
			Theme.bind(slot.letter, { TextColor3 = if solved then "onColor" else "text" })
		end
	end

	local function paintTheirs(left: number)
		for i, dot in theirDots do
			Theme.bind(dot, { BackgroundColor3 = if i <= left then "opp" else "line" })
		end
	end

	local function redraw()
		number = state.number
		hint.Text = "Hint: " .. state.hint
		table.clear(tried)
		for letter, key in keys do
			local result: boolean? = nil
			if string.find(state.hit, letter, 1, true) then
				result = true
			elseif string.find(state.wrong, letter, 1, true) then
				result = false
			end
			tried[letter] = result ~= nil
			if result ~= nil then
				sent[letter] = nil
			end
			key.button.Active = result == nil
			paintKey(letter, result)
		end
		for i, balloon in balloons do
			setBalloon(balloon, i <= state.left)
		end
		paintWord(state.pattern)
		if not solo then
			paintTheirs(state.theirLeft)
		end
		local over = state.done == true and state.missed ~= nil
		keyboard.Visible = not over
		missed.Visible = over
		if over then
			local list: { string } = state.missed
			local last: { string } = {}
			for i = math.max(1, #list - 5), #list do
				table.insert(last, string.upper(list[i]))
			end
			missedList.Text = table.concat(last, ", ")
		end
		if state.done then
			note.Text = "Time's up"
		end
	end

	-- Input ---------------------------------------------------------------
	local function press(letter: string)
		if not mine or busy or state.done or tried[letter] or sent[letter] then
			return
		end
		sent[letter] = true
		paintKey(letter, nil)
		Sound.play("tap", "letterTap")
		ctx.act({ letter = letter, word = number })
	end

	for _, row in KEY_ROWS do
		for letter in string.gmatch(row, ".") do
			local button = Kit.new("TextButton", {
				Name = "Key" .. string.upper(letter),
				Text = string.upper(letter),
				TextSize = 20,
				FontFace = Theme.Title,
				Corner = Theme.Corner.key,
				Theme = { BackgroundColor3 = "card", TextColor3 = "text" },
				Parent = keyboard,
			})
			Kit.key(button)
			Motion.press(button)
			local bar = Kit.new("Frame", {
				Name = "Bar",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -7),
				Size = UDim2.new(0.5, 0, 0, 3),
				Corner = 1,
				Visible = false,
				Theme = { BackgroundColor3 = "onColor" },
				Parent = button,
			})
			keys[letter] = { button = button, bar = bar }
			maid:add(button.Activated:Connect(function()
				press(letter)
			end))
		end
	end

	Keys.bind(maid, Keys.letters(), function(code)
		press(string.lower(code.Name))
	end)

	-- Layout --------------------------------------------------------------
	local function layout()
		local width, height = ctx.parent.AbsoluteSize.X, ctx.parent.AbsoluteSize.Y
		if width < 1 or height < 1 then
			return
		end
		local keyHeight = math.clamp(math.floor(height * 0.11), 44, 60)
		local rowGap = if height < 360 then 4 else 8
		local keyboardHeight = keyHeight * 3 + rowGap * 2
		local top = if solo then 28 else 48
		wordHeight = math.clamp(math.floor(height * 0.1), 36, 56)
		wordWidth = math.min(width, 520)
		local noteHeight = 20
		local spare = height - top - wordHeight - noteHeight - keyboardHeight - 16
		local skyHeight = math.clamp(spare, 40, 150)
		-- spare room is shared above and below
		local y = math.max(0, (spare - skyHeight) // 2)

		hint.Position = UDim2.fromOffset(0, y)
		hint.Size = UDim2.new(1, 0, 0, 26)
		them.Position = UDim2.fromOffset((width - 122) // 2, y + 28)
		them.Size = UDim2.fromOffset(122, 16)
		y += top + 4

		local gap = 8
		local wide = math.floor(math.min((math.min(width, 440) - gap * 5) / 6, skyHeight * 0.58))
		local tall = math.floor(math.min(skyHeight, wide * 1.75))
		sky.Position = UDim2.fromOffset((width - (wide * 6 + gap * 5)) // 2, y)
		sky.Size = UDim2.fromOffset(wide * 6 + gap * 5, skyHeight)
		for i, balloon in balloons do
			balloon.holder.Position = UDim2.fromOffset((i - 1) * (wide + gap), (skyHeight - tall) // 2)
			balloon.holder.Size = UDim2.fromOffset(wide, tall)
		end
		y += skyHeight + 4

		word.Position = UDim2.fromOffset((width - wordWidth) // 2, y)
		word.Size = UDim2.fromOffset(wordWidth, wordHeight)
		placeSlots()
		y += wordHeight + 4
		note.Position = UDim2.fromOffset(0, y)
		note.Size = UDim2.new(1, 0, 0, noteHeight)
		y += noteHeight + 4

		local keysWidth = math.min(width, 560)
		local unit = (keysWidth - 4 * 9) / 10
		keyboard.Position = UDim2.fromOffset((width - keysWidth) // 2, y)
		keyboard.Size = UDim2.fromOffset(keysWidth, keyboardHeight)
		missed.Position = keyboard.Position
		missed.Size = keyboard.Size
		for i, row in KEY_ROWS do
			local x = (keysWidth - unit * #row - 4 * (#row - 1)) / 2
			for letter in string.gmatch(row, ".") do
				local button = keys[letter].button
				button.Position = UDim2.fromOffset(math.round(x), (i - 1) * (keyHeight + rowGap))
				button.Size = UDim2.fromOffset(math.floor(unit), keyHeight)
				x += unit + 4
			end
		end
	end
	maid:add(ctx.parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()
	redraw()

	-- Updates -------------------------------------------------------------
	local function pop(balloon: Balloon)
		Sound.play("bad")
		if Motion.reduced() then
			setBalloon(balloon, false)
			return
		end
		Motion.to(balloon.scale, 0.14, { Scale = 1.35 })
		Motion.to(balloon.body, 0.14, { BackgroundTransparency = 1 })
		task.delay(0.15, function()
			if alive then
				setBalloon(balloon, false)
			end
		end)
	end

	local function update(newState: any, events: { Types.Event })
		state = newState
		for _, event in events do
			if event.kind == "resync" then
				table.clear(sent)
			elseif event.kind == "letter" then
				local letter: string = event.letter
				sent[letter] = nil
				tried[letter] = true
				paintKey(letter, event.hit)
				local before = {}
				for i = 1, length do
					before[i] = slots[i].letter.Text
				end
				paintWord(event.pattern)
				if event.hit then
					for i = 1, length do
						if slots[i].letter.Text ~= before[i] then
							Motion.pop(slots[i].face, 0.6, 0.2)
						end
					end
					Sound.play("place", "letterReveal")
				else
					pop(balloons[event.left + 1])
				end
			elseif event.kind == "solved" then
				busy = true
				paintWord(event.word, nil, true)
				note.Text = "Solved!"
				Sound.play("good")
				Motion.wait(0.9)
			elseif event.kind == "lost" then
				busy = true
				note.Text = "Out of balloons! Next word"
				if event.word then
					local shown = {}
					for i = 1, length do
						local text = string.lower(slots[i].letter.Text)
						shown[i] = if text == "" then "_" else text
					end
					paintWord(table.concat(shown), event.word)
					Motion.wait(1.6)
				else
					Motion.wait(0.9)
				end
			elseif event.kind == "progress" then
				paintTheirs(event.left)
			end
			if not alive then
				return
			end
		end
		if state.number ~= number then
			table.clear(sent)
			note.Text = ""
		end
		busy = false
		redraw()
		if state.done and missed.Visible then
			Motion.wait(1.6) -- time to read before the result covers it
		end
	end

	return {
		update = update,
		setTurn = function(value: boolean)
			mine = value
		end,
		destroy = function()
			alive = false
			maid:clean()
		end,
	}
end

return require(script.Parent.RoundRestart)(View)
