--!strict
-- Reaction Duel: one big panel that is the button. Wait is a dull panel with a
-- square, green a green one with a circle, too soon an amber one with a cross, so
-- shape and word change with the colour. The time is measured on this device from
-- the moment the panel was shown green.
local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage.Shared.Games.ReactionDuel.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local View = {}

local function centred(parent: Instance, name: string, size: number, height: number, order: number): TextLabel
	return Kit.text("", size, {
		Name = name,
		Size = UDim2.new(1, -24, 0, height),
		TextXAlignment = Enum.TextXAlignment.Center,
		LayoutOrder = order,
		Parent = parent,
	})
end

-- A time with its owner's mark: a disc, or theirs a diamond with colour-blind symbols.
local function row(parent: Instance, name: string, mine: boolean, order: number, symbols: boolean)
	local frame = Kit.new("Frame", {
		Name = name,
		Size = UDim2.new(1, -32, 0, 46),
		LayoutOrder = order,
		Corner = Theme.Corner.key,
		Theme = { BackgroundColor3 = if mine then "youSoft" else "oppSoft" },
		Parent = parent,
	}, { Kit.new("UISizeConstraint", { MaxSize = Vector2.new(320, 46) }) })
	Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 24, 0.5, 0),
		Size = UDim2.fromOffset(if mine then 16 else 13, if mine then 16 else 13),
		Rotation = if mine or not symbols then 0 else 45,
		Corner = if mine or not symbols then 1 else nil,
		Theme = { BackgroundColor3 = if mine then "you" else "opp" },
		Parent = frame,
	})
	Kit.text(if mine then "You" else "Them", 16, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 44, 0.5, 0),
		Size = UDim2.new(0, 60, 0, 22),
		Parent = frame,
	})
	local value = Kit.text("", 20, {
		Name = "Value",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.new(1, -120, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = frame,
	})
	return frame, value
end

local function written(pick: number): string
	return if pick == -1 then "Too soon" elseif pick == 0 then "No tap" else pick .. " ms"
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local state: any = ctx.state
	local solo: boolean = state.solo == true
	local active = false
	local greenAt: number? = nil -- os.clock when this device showed green
	local greenRound = 0
	local sent: number? = nil -- my pick for sentRound, before the server has it
	local sentRound = 0
	local shown = ""

	local root = maid:add(Kit.group({ Name = "ReactionDuel", Parent = ctx.parent }))

	local heading = Kit.text("", 15, {
		Name = "Heading",
		Size = UDim2.new(1, 0, 0, 22),
		FontFace = Theme.Title,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = root,
	})

	-- Practice keeps the five goes in sight.
	local chips: { TextLabel } = {}
	local foot = if solo then 40 else 0
	if solo then
		local strip = Kit.group({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 32),
			Parent = root,
		}, { Kit.stack("x", 4, Enum.HorizontalAlignment.Center) })
		for i = 1, state.rounds do
			local chip = Kit.text("", 13, {
				Name = "Go",
				Size = UDim2.new(1 / state.rounds, -4, 1, 0),
				LayoutOrder = i,
				Corner = Theme.Corner.key,
				BackgroundTransparency = 0,
				TextXAlignment = Enum.TextXAlignment.Center,
				Theme = { BackgroundColor3 = "well", TextColor3 = "text" },
				Parent = strip,
			})
			Kit.new("UISizeConstraint", { MaxSize = Vector2.new(84, 32), Parent = chip })
			chips[i] = chip
		end
	end

	local panel = Kit.new("TextButton", {
		Name = "Panel",
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(2, 28),
		Size = UDim2.new(1, -4, 1, -(30 + foot)),
		Corner = Theme.Corner.button,
		Theme = { BackgroundColor3 = "card" },
		Parent = root,
	})
	Kit.outline(panel)
	local content = Kit.group({ Name = "Content", Parent = panel }, {
		Kit.stack("y", 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center),
	})

	local mark =
		Kit.group({ Name = "Mark", Size = UDim2.fromOffset(84, 84), LayoutOrder = 1, Parent = content })
	local function shape(name: string, width: number, height: number, turn: number, round: boolean): Frame
		return Kit.new("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(width, height),
			Rotation = turn,
			Corner = if round then 1 else 6,
			Theme = { BackgroundColor3 = "quiet" },
			Parent = mark,
		})
	end
	local square = shape("Square", 64, 64, 0, false)
	local circle = shape("Circle", 80, 80, 0, true)
	local cross = { shape("Cross1", 84, 18, 45, false), shape("Cross2", 84, 18, -45, false) }

	local big = centred(content, "Word", Theme.Size.Display, 48, 2)
	big.FontFace = Theme.Title
	local under = centred(content, "Under", 16, 22, 3)
	local mineRow, mineValue = row(content, "Mine", true, 4, ctx.colourBlind == true)
	local theirRow, theirValue = row(content, "Theirs", false, 5, ctx.colourBlind == true)

	-- What the panel is showing: its colour, shape, word and the line under it.
	local function show(kind: string, word: string, note: string)
		local fill: Theme.Token = if kind == "go" then "good" elseif kind == "soon" then "near" else "card"
		local ink: Theme.Token = if kind == "go" or kind == "soon" then "onColor" else "text"
		-- At once, never faded: the time is taken from this moment.
		Theme.bind(panel, { BackgroundColor3 = fill })
		Theme.bind(big, { TextColor3 = ink })
		Theme.bind(under, { TextColor3 = if ink == "text" then "quiet" else ink })
		square.Visible = kind == "wait"
		circle.Visible = kind == "go" or kind == "time"
		for _, bar in cross do
			bar.Visible = kind == "soon"
		end
		Theme.bind(circle, { BackgroundColor3 = if kind == "go" then "onColor" else "you" })
		for _, bar in cross do
			Theme.bind(bar, { BackgroundColor3 = "onColor" })
		end
		mark.Visible = kind ~= "result"
		mineRow.Visible = kind == "result"
		theirRow.Visible = kind == "result" and not solo
		big.TextSize = if kind == "result" then Theme.Size.Title else Theme.Size.Display
		big.Text = word
		under.Text = note
		under.Visible = note ~= ""
	end

	local function myPick(): number
		if state.pick ~= 0 then
			return state.pick
		end
		return if sentRound == state.round and sent then sent else 0
	end

	local function render()
		if solo then
			local best = if state.best > 0 then ` · Best {state.best} ms` else ""
			heading.Text = `Go {state.round} of {state.rounds}{best}`
			for i, chip in chips do
				local value = state.times[i]
				chip.Text = if value == nil then tostring(i) elseif value > 0 then tostring(value) else "–"
				Theme.bind(chip, {
					BackgroundColor3 = if value and value == state.best then "youSoft" else "well",
					TextColor3 = if value then "text" else "quiet",
				})
			end
		else
			heading.Text = `Round {state.round} of {state.rounds} · First to {state.need}`
		end

		local pick = myPick()
		local kind: string
		if state.phase == "result" then
			kind = "result"
			local word: string
			if solo then
				word = if pick == -1 then "Too soon!" elseif pick == 0 then "No tap" else "Nice"
			else
				word = if state.winner == ctx.seat
					then "You win the round"
					elseif state.winner == 0 then "Round drawn"
					else "They win the round"
			end
			show(kind, word, "")
			mineValue.Text = if pick == 0 and state.theirs == -1 then "–" else written(pick)
			theirValue.Text = if state.theirs == 0 and pick == -1 then "–" else written(state.theirs)
		elseif pick == -1 then
			kind = "soon"
			show(kind, "Too soon!", "You tapped before green")
		elseif pick > 0 then
			kind = "time"
			show(kind, pick .. " ms", if solo then "" else "Waiting for them")
		elseif state.phase == "go" then
			kind = "go"
			show(kind, "TAP!", "")
		else
			kind = "wait"
			show(kind, "Wait…", "Tap when it turns green")
		end

		if kind ~= shown then
			if kind == "result" and shown ~= "" then
				Sound.play(if solo or state.winner == ctx.seat then "good" else "bad")
				Motion.pop(big, 0.85, 0.2)
			end
			shown = kind
		end
		if state.phase == "go" and greenRound ~= state.round then
			greenRound = state.round
			greenAt = os.clock()
		end
	end

	local function tap()
		if not active or state.done or ctx.now() < 0 or state.phase == "result" or myPick() ~= 0 then
			return
		end
		local action: any = { round = state.round }
		local ms = 0
		if state.phase == "go" and greenAt then
			ms = math.floor((os.clock() - greenAt) * 1000 + 0.5)
			if ms > Rules.MAX_MS then
				return
			end
			action.ms = ms
		end
		local early = ms < Rules.MIN_MS
		sent, sentRound = if early then -1 else ms, state.round
		if state.phase ~= "go" then
			action.early = true
		end
		Sound.play(if early then "bad" else "tap")
		render()
		ctx.act(action)
	end

	-- The press itself, not the release, or the lift of the finger is timed too.
	maid:add(panel.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			tap()
		end
	end))
	Keys.bind(maid, { Enum.KeyCode.Space, Enum.KeyCode.Return }, tap)

	render()

	return {
		update = function(newState: any, events: { Types.Event })
			state = newState
			for _, event in events do
				if event.kind == "resync" then
					sent, sentRound = nil, 0
				end
			end
			render()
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
