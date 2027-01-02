--!strict
-- Hangman as a flower: a petal falls for each wrong letter. Theirs is the small
-- one, with a dot for each letter place they have filled (never which letters).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LetterKeys = require(script.Parent.LetterKeys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.Hangman.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local LONGEST = 9
local PETALS = (Rules :: any).PETALS :: number

local View = {}

type Petal = { frame: Frame, home: UDim2, turn: number, up: boolean }
type Flower = { box: Frame, petals: { Petal } }

local function flower(parent: Instance, name: string, token: Theme.Token): Flower
	local box = Kit.group({ Name = name, Parent = parent })
	Kit.new("Frame", {
		Name = "Stem",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromScale(0.05, 0.52),
		BackgroundColor3 = Color3.fromHex("3C9A5F"),
		Corner = 1,
		Parent = box,
	})
	Kit.new("Frame", {
		Name = "Leaf",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.52, 0.8),
		Size = UDim2.fromScale(0.2, 0.1),
		Rotation = -25,
		BackgroundColor3 = Color3.fromHex("3C9A5F"),
		Corner = 1,
		Parent = box,
	})
	local petals: { Petal } = {}
	for i = 1, PETALS do
		local turn = (i - 1) * 360 / PETALS
		local angle = math.rad(turn)
		local home = UDim2.fromScale(0.5 + 0.22 * math.sin(angle), 0.36 - 0.22 * math.cos(angle))
		local frame = Kit.new("Frame", {
			Name = "Petal" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = home,
			Size = UDim2.fromScale(0.23, 0.3),
			Rotation = turn,
			Corner = 1,
			ZIndex = 2,
			Theme = { BackgroundColor3 = token },
			Parent = box,
		})
		petals[i] = { frame = frame, home = home, turn = turn, up = true }
	end
	Kit.new("Frame", {
		Name = "Heart",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromScale(0.26, 0.26),
		BackgroundColor3 = Color3.fromHex("FFC93C"),
		Corner = 1,
		ZIndex = 3,
		Parent = box,
	})
	return { box = box, petals = petals }
end

-- `left` petals stay; the others have fallen. Falling ones drift down.
local function petalsLeft(of: Flower, left: number, animate: boolean)
	for i, petal in of.petals do
		local up = i <= left
		if up == petal.up and animate then
			continue
		end
		petal.up = up
		local goal = if up
			then {
				Position = petal.home,
				Size = UDim2.fromScale(0.23, 0.3),
				Rotation = petal.turn,
				BackgroundTransparency = 0,
			}
			else {
				Position = UDim2.fromScale(0.1 + 0.16 * (i - 1), 0.93),
				Size = UDim2.fromScale(0.09, 0.13),
				Rotation = petal.turn + 160,
				BackgroundTransparency = 0.65,
			}
		if animate then
			Motion.to(petal.frame, 0.8, goal, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		else
			for key, value in goal do
				(petal.frame :: any)[key] = value
			end
		end
	end
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local state: any = ctx.state
	local them: string = (ctx :: any).opponent or "Them"
	local active, alive = false, true
	local sent: { [string]: boolean } = {}

	local root = maid:add(Kit.group({ Name = "Hangman", ClipsDescendants = true, Parent = ctx.parent }))
	local hint = Kit.text("Hint: " .. state.hint, Theme.Size.Heading, {
		Name = "Hint",
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = root,
	})
	local mine = flower(root, "MyFlower", "you")
	local other = flower(root, "TheirFlower", "opp")
	local theirName = Kit.text(them, Theme.Size.Label, {
		TextXAlignment = Enum.TextXAlignment.Center,
		Theme = { TextColor3 = "opp" },
		Parent = root,
	})
	local dots = Kit.group({ Name = "TheirLetters", Parent = root }, {
		Kit.stack("x", 3, Enum.HorizontalAlignment.Center),
	})
	local theirDots: { Frame } = {}
	for i = 1, #state.pattern do
		theirDots[i] = Kit.new("Frame", {
			Name = "Dot" .. i,
			Size = UDim2.fromOffset(7, 7),
			Corner = 1,
			LayoutOrder = i,
			Theme = { BackgroundColor3 = "line" },
			Parent = dots,
		})
	end

	local word = Kit.group({ Name = "Word", Parent = root })
	local slots: { { face: Frame, letter: TextLabel } } = {}
	for i = 1, math.min(#state.pattern, LONGEST) do
		local face = Kit.new(
			"Frame",
			{ Name = "Slot" .. i, Corner = 8, Theme = { BackgroundColor3 = "well" }, Parent = word }
		)
		local letter = Kit.text("", 24, {
			Name = "Letter",
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.None,
			FontFace = Theme.Title,
			Parent = face,
		})
		slots[i] = { face = face, letter = letter }
	end
	local note = Kit.text("", Theme.Size.Body, {
		Name = "Status",
		TextXAlignment = Enum.TextXAlignment.Center,
		Theme = { TextColor3 = "quiet" },
		Parent = root,
	})

	local press: (string) -> ()
	local keyboard = LetterKeys.new(root, maid, function(letter)
		press(letter)
	end)

	local function paintKeys()
		for letter, button in keyboard.keys do
			local hit = string.find(state.hit, letter, 1, true) ~= nil
			local wrong = string.find(state.wrong, letter, 1, true) ~= nil
			local background: Theme.Token = if hit
				then "good"
				elseif wrong then "well"
				elseif sent[letter] then "line"
				else "card"
			local ink: Theme.Token = if hit then "onColor" elseif wrong then "quiet" else "text"
			Theme.bind(button, { BackgroundColor3 = background, TextColor3 = ink })
			button.Active = not hit and not wrong
		end
	end

	local function paintWord()
		for i, slot in slots do
			local letter = string.sub(state.pattern, i, i)
			local missed = letter == "_" and state.word ~= nil
			if missed then
				letter = string.sub(state.word, i, i)
			elseif letter == "_" then
				letter = ""
			end
			local text = string.upper(letter)
			if text ~= "" and slot.letter.Text == "" then
				Motion.pop(slot.face, 0.5, 0.3)
			end
			slot.letter.Text = text
			local background: Theme.Token = if state.solved
				then "good"
				elseif missed then "oppSoft"
				elseif text == "" then "well"
				else "card"
			Theme.bind(slot.face, { BackgroundColor3 = background })
			Theme.bind(slot.letter, { TextColor3 = if state.solved then "onColor" else "text" })
		end
	end

	local function paint(animate: boolean)
		paintKeys()
		paintWord()
		petalsLeft(mine, state.left, animate)
		petalsLeft(other, state.theirLeft, animate)
		for i, dot in theirDots do
			local filled = i <= state.theirFound
			if animate and filled and dot.Size.X.Offset == 7 and dot:GetAttribute("on") ~= true then
				Motion.pop(dot, 0.2, 0.3)
			end
			dot:SetAttribute("on", filled)
			Theme.bind(dot, { BackgroundColor3 = if filled then "opp" else "line" })
		end
		local text = "A wrong letter drops a petal"
		if state.done then
			text = if state.solved then "Solved!" else "The word was " .. string.upper(state.word or "")
		elseif state.solved then
			text = "Solved! Waiting for " .. them
		elseif state.left <= 0 then
			text = "No petals left. Waiting for " .. them
		elseif state.theirSolved then
			text = them .. " solved it!"
		end
		note.Text = text
	end

	function press(letter: string)
		if not active or state.done or state.solved or state.left <= 0 or sent[letter] then
			return
		end
		if string.find(state.hit .. state.wrong, letter, 1, true) then
			return
		end
		sent[letter] = true
		paintKeys()
		Sound.play("tap", "letterTap")
		ctx.act({ letter = letter })
	end

	local function layout()
		local width, height = ctx.parent.AbsoluteSize.X, ctx.parent.AbsoluteSize.Y
		if width < 1 or height < 1 then
			return
		end
		local keyHeight = math.clamp(math.floor(height * 0.11), 44, 56)
		local rowGap = if height < 360 then 4 else 8
		local keys = keyHeight * 3 + rowGap * 2
		local wordHeight = math.clamp(math.floor(height * 0.1), 34, 52)
		local art = math.clamp(height - keys - wordHeight - 26 - 22 - 16, 60, 220)
		local top = math.max(0, (height - keys - wordHeight - art - 26 - 22 - 12) // 2)
		hint.Position = UDim2.fromOffset(0, top)
		hint.Size = UDim2.new(1, 0, 0, 26)
		local y = top + 28
		local wide = math.min(width, 440)
		local left = (width - wide) // 2
		mine.box.Position =
			UDim2.fromOffset(left + (wide - art) // 2 - math.max(0, (art + 160 - wide) // 2), y)
		mine.box.Size = UDim2.fromOffset(art, art)
		local small = math.clamp(art // 2, 40, 80)
		other.box.Position = UDim2.fromOffset(left + wide - small - 6, y + 16)
		other.box.Size = UDim2.fromOffset(small, small)
		theirName.Position = UDim2.fromOffset(left + wide - small - 16, y)
		theirName.Size = UDim2.fromOffset(small + 20, 16)
		dots.Position = UDim2.fromOffset(left + wide - small - 16, y + small + 20)
		dots.Size = UDim2.fromOffset(small + 20, 8)
		y += art + 4
		local gap = 4
		local count = #slots
		local cell = math.min(40, (math.min(width, 440) - gap * (count - 1)) // count)
		local x = (width - cell * count - gap * (count - 1)) // 2
		for i, slot in slots do
			slot.face.Position = UDim2.fromOffset(x + (i - 1) * (cell + gap), 0)
			slot.face.Size = UDim2.fromOffset(cell, wordHeight)
			slot.letter.TextSize = math.floor(math.min(cell * 0.85, wordHeight * 0.65))
		end
		word.Position = UDim2.fromOffset(0, y)
		word.Size = UDim2.fromOffset(width, wordHeight)
		y += wordHeight + 2
		note.Position = UDim2.fromOffset(0, y)
		note.Size = UDim2.new(1, 0, 0, 20)
		y += 22
		local keysWidth = math.min(width - 6, 560)
		keyboard.layout(keysWidth, keyHeight, rowGap)
		keyboard.frame.Position = UDim2.fromOffset((width - keysWidth) // 2, y)
	end
	maid:add(ctx.parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()
	paint(false)

	return {
		update = function(newState: any, events: { Types.Event })
			local before = state
			state = newState
			local wrong = false
			for _, event in events do
				if event.kind == "resync" then
					table.clear(sent)
				elseif event.kind == "letter" then
					sent[event.letter] = nil
					Sound.play(
						if event.hit then "place" else "bad",
						if event.hit then "letterReveal" else "wrong"
					)
					wrong = wrong or not event.hit
				end
			end
			paint(true)
			if state.done and not before.done then
				Motion.wait(1.4) -- time to read the word
			elseif wrong and alive then
				Motion.wait(0.1)
			end
		end,
		setTurn = function(value: boolean)
			active = value
		end,
		destroy = function()
			alive = false
			maid:clean()
		end,
	}
end

return require(script.Parent.RoundRestart)(View)
