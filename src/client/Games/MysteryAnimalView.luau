--!strict
-- Mystery Animal: five clue rows, each with what it is worth, over eight names.
-- Everything is drawn from state; the server alone knows the animal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.MysteryAnimal.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

-- 1 to 8, on the number row or the number pad.
local KEYS: { Enum.KeyCode } = {}
for _, prefix in { "", "Keypad" } do
	for _, digit in { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight" } do
		table.insert(KEYS, (Enum.KeyCode :: any)[prefix .. digit])
	end
end

local GAP = 4
local HEAD = 22 -- the status line and the timer under it

local View = {}

type Row = { frame: Frame, chip: Frame, points: TextLabel, clue: TextLabel, blank: Frame }
type Choice = {
	button: TextButton,
	label: TextLabel,
	stroke: UIStroke,
	tick: Frame,
	cross: Frame,
	theirs: Frame,
}

-- A tick or a cross out of two bars, so no font has to have the glyph.
local function icon(parent: Instance, kind: "tick" | "cross", token: Theme.Token): Frame
	local holder = Kit.group({
		Name = kind,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		Visible = false,
		Parent = parent,
	})
	local bars = if kind == "tick"
		then { { 0.3, 0.62, 0.36, 45 }, { 0.62, 0.5, 0.68, -50 } }
		else { { 0.5, 0.5, 0.8, 45 }, { 0.5, 0.5, 0.8, -45 } }
	for _, bar in bars do
		Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(bar[1], bar[2]),
			Size = UDim2.new(bar[3], 0, 0, 3),
			Rotation = bar[4],
			Corner = 1,
			Theme = { BackgroundColor3 = token },
			Parent = holder,
		})
	end
	return holder
end

-- A coral spot: them. With colour-blind symbols it is a diamond.
local function diamond(parent: Instance, props: Kit.Props, symbols: boolean): Frame
	local all: Kit.Props = {
		Size = UDim2.fromOffset(9, 9),
		Rotation = if symbols then 45 else 0,
		Corner = if symbols then nil else 1,
		Theme = { BackgroundColor3 = "opp" },
		Parent = parent,
	}
	for key, value in props do
		all[key] = value
	end
	local frame = Kit.new("Frame", all)
	Kit.new("UIStroke", { Thickness = 1.5, Theme = { Color = "card" }, Parent = frame })
	return frame
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local state: any = ctx.state
	local solo: boolean = state.solo == true
	local active = false
	local pending = 0 -- a name sent and not yet answered
	local shownRound, shownClues, revealed = 0, 0, 0

	local root = maid:add(Kit.group({ Name = "MysteryAnimal", Parent = ctx.parent }))

	local status = Kit.text("", Theme.Size.Label, {
		Name = "Status",
		Size = UDim2.new(1, 0, 0, 16),
		FontFace = Theme.Bold,
		Parent = root,
	})
	local them = Kit.group({
		Name = "OpponentSolved",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(84, 16),
		Visible = false,
		Parent = root,
	})
	diamond(
		them,
		{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 8, 0.5, 0) },
		ctx.colourBlind == true
	)
	Kit.text("They got it", Theme.Size.Tag, {
		Position = UDim2.fromOffset(18, 0),
		Size = UDim2.new(1, -18, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
		Theme = { TextColor3 = "opp" },
		Parent = them,
	})

	local track = Kit.new("Frame", {
		Position = UDim2.fromOffset(0, 19),
		Size = UDim2.new(1, 0, 0, 3),
		Corner = 1,
		Theme = { BackgroundColor3 = "well" },
		Parent = root,
	})
	local bar = Kit.new("Frame", {
		Name = "Timer",
		Size = UDim2.fromScale(1, 1),
		Corner = 1,
		Theme = { BackgroundColor3 = "ink" },
		Parent = track,
	})

	local card = Kit.new("Frame", {
		Name = "Clues",
		Corner = Theme.Corner.card,
		Theme = { BackgroundColor3 = "card" },
		Parent = root,
	})
	local rows: { Row } = {}
	for i = 1, Rules.CLUES do
		local frame = Kit.group({ Name = "Clue" .. i, Parent = card })
		local chip = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(30, 16),
			Corner = Theme.Corner.key,
			Theme = { BackgroundColor3 = "well" },
			Parent = frame,
		})
		local points = Kit.text(tostring(Rules.POINTS[i]), Theme.Size.Tag, {
			Size = UDim2.fromScale(1, 1),
			FontFace = Theme.Bold,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = chip,
		})
		local clue = Kit.text("", Theme.Size.Label, {
			Name = "Text",
			Position = UDim2.fromOffset(36, 0),
			Size = UDim2.new(1, -36, 1, 0),
			TextWrapped = true,
			Parent = frame,
		})
		local blank = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 36, 0.5, 0),
			Size = UDim2.new(0.5, 0, 0, 4),
			Corner = 1,
			Theme = { BackgroundColor3 = "well" },
			Parent = frame,
		})
		rows[i] = { frame = frame, chip = chip, points = points, clue = clue, blank = blank }
	end

	local grid = Kit.group({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Parent = root,
	})
	local choices: { Choice } = {}

	local function open(): boolean
		return state.phase == "ask" and not state.done and state.solved == 0 and not state.locked
	end

	local render: (boolean) -> ()

	local function choose(i: number)
		if not active or pending ~= 0 or not open() or table.find(state.wrong, i) then
			return
		end
		pending = i
		Sound.play("tap")
		Motion.pop(choices[i].button, 0.94, 0.2)
		render(false)
		ctx.act({ round = state.round, choice = i })
	end

	for i = 1, Rules.NAMES do
		local column, row = (i - 1) % 2, (i - 1) // 2
		local slot = Kit.group({
			Position = UDim2.new(column / 2, column * GAP, row / 4, row),
			Size = UDim2.new(0.5, -GAP, 0.25, -3),
			Parent = grid,
		})
		local button = Kit.new("TextButton", {
			Name = "Choice" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			Corner = Theme.Corner.key,
			Theme = { BackgroundColor3 = "card" },
			Parent = slot,
		})
		local stroke = Kit.key(button)
		Motion.press(button)
		local label = Kit.text("", Theme.Size.Body, {
			Position = UDim2.fromOffset(20, 0),
			Size = UDim2.new(1, -40, 1, 0),
			FontFace = Theme.Title,
			-- "Praying Mantis" takes two lines on a small phone.
			TextWrapped = true,
			LineHeight = 0.9,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = button,
		})
		choices[i] = {
			button = button,
			label = label,
			stroke = stroke,
			tick = icon(button, "tick", "onColor"),
			cross = icon(button, "cross", "bad"),
			theirs = diamond(button, {
				Name = "OpponentChoice",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 11, 0.5, 0),
				Visible = false,
			}, ctx.colourBlind == true),
		}
		button.Activated:Connect(function()
			choose(i)
		end)
	end

	local function layout()
		local size = root.AbsoluteSize
		if size.Y <= 0 then
			return
		end
		local key = if size.Y >= 400 then 52 else 44
		local high = key * 4 + 9
		grid.Size = UDim2.new(1, -2, 0, high)
		-- The card takes what is left, up to a comfortable row.
		local room = math.min(size.Y - HEAD - high - 8, Rules.CLUES * 46)
		card.Position = UDim2.fromOffset(0, HEAD + 4)
		card.Size = UDim2.new(1, 0, 0, room)
		local each = (room - 4) / Rules.CLUES
		local big = each >= 30 and size.X >= 350
		for i, row in rows do
			row.frame.Position = UDim2.fromOffset(6, 2 + math.floor(each * (i - 1)))
			row.frame.Size = UDim2.new(1, -10, 0, math.floor(each))
			row.clue.TextSize = if big then Theme.Size.Body else Theme.Size.Label
		end
	end
	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()

	function render(animate: boolean)
		if state.round ~= shownRound then
			shownRound, shownClues, pending = state.round, 0, 0
		end
		if state.solved > 0 or state.locked or table.find(state.wrong, pending) then
			pending = 0
		end
		local reveal = state.reveal
		local solved: number = state.solved

		for i, row in rows do
			local text: string? = state.clues[i]
			local now = not reveal and i == (if solved > 0 then solved else state.clue)
			row.clue.Text = text or ""
			row.blank.Visible = text == nil
			Theme.bind(row.chip, { BackgroundColor3 = if now then "accent" else "well" })
			Theme.bind(row.points, { TextColor3 = if now then "onAccent" else "quiet" })
			Theme.bind(row.clue, { TextColor3 = if i == state.clue or reveal then "text" else "quiet" })
			if text and i > shownClues then
				row.clue.TextTransparency = 0
				if animate and not reveal and not Motion.reduced() then
					row.clue.TextTransparency = 1
					Motion.to(row.clue, 0.3, { TextTransparency = 0 })
				end
			end
		end
		shownClues = #state.clues

		for i, choice in choices do
			local name: string = state.choices[i]
			local out = table.find(state.wrong, i) ~= nil
			local fill: Theme.Token, ink: Theme.Token = "card", "text"
			local mine = i == pending
			local tick, faded = false, 0
			if reveal then
				if i == reveal.answer then
					fill, ink, tick = "good", "onColor", true
				else
					faded = if out then 0 else 0.55
				end
				mine = reveal.picks[ctx.seat] == i
			elseif solved > 0 then
				if i == state.pick or i == pending then
					fill, ink, tick = "good", "onColor", true
				else
					faded = 0.55
				end
			elseif state.locked and not out then
				faded = 0.55
			end
			if out and not tick then
				fill, ink = "well", "quiet"
			elseif mine and not tick then
				fill = "youSoft"
			end
			choice.label.Text = name
			choice.label.TextTransparency = faded
			Theme.bind(choice.button, { BackgroundColor3 = fill })
			Theme.bind(choice.label, { TextColor3 = ink })
			Theme.bind(choice.stroke, { Color = if mine then "you" else "edge" })
			choice.tick.Visible = tick
			choice.cross.Visible = out and not tick
			choice.theirs.Visible = reveal ~= nil and reveal.picks[3 - ctx.seat] == i
		end

		them.Visible = not solo and not reveal and state.opponentSolved
		if reveal then
			local gain: number = reveal.gains[ctx.seat]
			local name = state.choices[reveal.answer]
			status.Text = `It was {name}` .. (if gain > 0 then ` · +{gain}` else "")
		elseif solved > 0 then
			status.Text = `Correct! +{Rules.POINTS[solved]}`
		elseif state.clue >= Rules.CLUES and state.locked then
			status.Text = "Not that one"
		elseif state.locked then
			status.Text = "Wrong. Wait for a clue"
		elseif solo then
			status.Text = `Animal {state.round}/{state.rounds} · scores {Rules.POINTS[state.clue]}`
		else
			status.Text = `A right name now scores {Rules.POINTS[state.clue]}`
		end
		status.Size = UDim2.new(1, if them.Visible then -88 else 0, 0, 16)

		if reveal and revealed ~= state.round then
			revealed = state.round
			if animate then
				Motion.pulse(choices[reveal.answer].button, 1, 1.05)
				Sound.play(if reveal.gains[ctx.seat] > 0 then "good" else "bad")
			end
		end
	end

	render(false)

	maid:add(RunService.Heartbeat:Connect(function()
		if state.phase ~= "ask" then
			return
		end
		-- Time to the next clue; on the last, to the end.
		local gone = ctx.now() - state.phaseAt - (state.clue - 1) * Rules.EVERY
		local span = if state.clue < Rules.CLUES
			then Rules.EVERY
			else Rules.ASK - (Rules.CLUES - 1) * Rules.EVERY
		bar.Size = UDim2.fromScale(math.clamp(1 - gone / span, 0, 1), 1)
	end))

	Keys.bind(maid, KEYS, function(code)
		choose(((table.find(KEYS, code) :: number) - 1) % Rules.NAMES + 1)
	end)

	return {
		update = function(newState: any, events: { Types.Event })
			local was = state
			state = newState
			for _, event in events do
				if event.kind == "resync" then
					pending, shownRound, revealed = 0, 0, 0
					render(false)
					return
				end
			end
			render(true)
			if state.locked and not was.locked and not state.reveal and state.pick ~= 0 then
				Motion.shake(choices[state.pick].button)
				Sound.play("bad")
			end
		end,
		setTurn = function(value: boolean)
			active = value
		end,
		destroy = function()
			maid:clean()
		end,
	}
end

return View
