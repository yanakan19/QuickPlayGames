--!strict
-- Crazy Eights: their cards face down on top, the draw pile and the card to
-- follow in the middle, your hand below. Every card that moves flies there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local TwentyOne = require(script.Parent.TwentyOneView)
local Rules = require(ReplicatedStorage.Shared.Games.CrazyEights.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

-- A playing card is white in both themes, like the real thing.
local PAPER = Color3.fromHex("FFFDF6")
local INK = {
	circle = Color3.fromHex("1D5CC0"),
	square = Color3.fromHex("16713C"),
	triangle = Color3.fromHex("C9382C"),
	star = Color3.fromHex("8A5A00"),
}
local BACK = Color3.fromHex("6D45D8")
local BACK_LINE = Color3.fromHex("CDBBFF")
local GLYPH = { circle = "●", square = "■", triangle = "▲", star = "★" }
local NAMES = { "Circles", "Squares", "Triangles", "Stars" }
local FLIGHT = 0.5

local View = {}

local function glyph(parent: Instance, suit: string, size: number, x: number, y: number): TextLabel
	return Kit.new("TextLabel", {
		Name = "Suit",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromOffset(size * 1.3, size * 1.3),
		BackgroundTransparency = 1,
		Text = GLYPH[suit],
		TextSize = size,
		TextColor3 = INK[suit],
		Parent = parent,
	})
end

-- Draw `card` (0 = its back) on an empty face `w` wide.
local function paint(face: GuiObject, card: number, w: number, gold: boolean?)
	for _, child in face:GetChildren() do
		if child.Name ~= "Dim" then
			child:Destroy()
		end
	end
	Kit.new("UICorner", { CornerRadius = UDim.new(0, math.max(6, w // 7)), Parent = face })
	Kit.new("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Thickness = 2,
		Theme = { Color = "edge" },
		Parent = face,
	})
	if card == 0 and gold then
		TwentyOne.back(face :: Frame, w, true)
		return
	elseif card == 0 then
		face.BackgroundColor3 = BACK
		local diamond = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(w * 0.46, w * 0.46),
			Rotation = 45,
			BackgroundTransparency = 1,
			Corner = 4,
			Parent = face,
		})
		Kit.new("UIStroke", { Thickness = 2, Color = BACK_LINE, Parent = diamond })
		return
	end
	face.BackgroundColor3 = PAPER
	local suit = Rules.SUITS[Rules.suit(card)]
	local rank = Rules.RANKS[Rules.rank(card)]
	Kit.new("TextLabel", {
		Name = "Rank",
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.fromOffset(w * 0.46, w * 0.34),
		BackgroundTransparency = 1,
		FontFace = Theme.Title,
		Text = rank,
		TextSize = math.max(12, math.floor(w * 0.3)),
		TextColor3 = INK[suit],
		Parent = face,
	})
	glyph(face, suit, math.max(9, math.floor(w * 0.2)), 0.25, 0.37)
	if Rules.rank(card) == Rules.WILD then
		-- wild: all four round the number
		for i, each in Rules.SUITS do
			glyph(
				face,
				each,
				math.floor(w * 0.2),
				if i % 2 == 1 then 0.5 else 0.8,
				if i <= 2 then 0.62 else 0.86
			)
		end
	else
		glyph(face, suit, math.floor(w * 0.56), 0.6, 0.66)
	end
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local me: number = ctx.seat
	local state: any = ctx.state
	local them: string = (ctx :: any).opponent or "Them"
	local active, alive = false, true
	-- Whether a seat's card backs are the Shop's.
	local function backed(who: number): boolean
		local style = if ctx.styles then ctx.styles[who] else nil
		return style ~= nil and style.cards == true
	end
	local flying = 0 -- cards in the air
	local sent: number? = nil -- the card thrown before the server has said so
	local landsAt = 0
	local drawing = false -- a draw is on its way to the server
	local choosing: number? = nil -- an eight waiting for its suit

	local root = maid:add(Kit.group({ Name = "CrazyEights", ClipsDescendants = true, Parent = ctx.parent }))
	local board = Kit.new(
		"Frame",
		{ Name = "Board", Corner = 20, Theme = { BackgroundColor3 = "well" }, Parent = root }
	)
	Kit.outline(board)

	local width, cardW, cardH = 340, 52, 72
	local theirY, midY, noteY, handY, handH = 30, 110, 200, 230, 160
	local deckX, pileX = 100, 180

	local theirName = Kit.text("", 16, {
		Name = "TheirCount",
		TextXAlignment = Enum.TextXAlignment.Center,
		Theme = { TextColor3 = "opp" },
		Parent = board,
	})
	local theirRow = Kit.group({ Name = "TheirCards", Parent = board })
	local handRow = Kit.group({ Name = "MyCards", Parent = board })
	local note = Kit.text("", 16, {
		Name = "Status",
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Theme.Title,
		Parent = board,
	})

	local function cardButton(name: string, parent: Instance): TextButton
		return Kit.new("TextButton", { Name = name, Text = "", AutoButtonColor = false, Parent = parent })
	end

	local draw: () -> ()
	local deck = cardButton("Deck", board)
	local deckCount = Kit.text("", 14, {
		Name = "DeckCount",
		TextXAlignment = Enum.TextXAlignment.Center,
		Theme = { TextColor3 = "quiet" },
		Parent = board,
	})
	local pile = Kit.new("Frame", { Name = "Pile", Parent = board })
	local chip =
		Kit.new("Frame", { Name = "SuitChip", Corner = 10, BackgroundColor3 = PAPER, Parent = board })
	Kit.outline(chip)
	local chipMark = Kit.new("TextLabel", {
		Name = "Mark",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		TextSize = 22,
		Parent = chip,
	})

	local cards: { [number]: TextButton } = {}
	local theirCards: { Frame } = {}
	local pileCard, theirCount = state.top, state.theirCount
	local shownSuit: number = state.suit
	local hand: { number } = table.clone(state.hand)

	local function showPile()
		paint(pile, pileCard, cardW)
		local suit = Rules.SUITS[shownSuit]
		chipMark.Text = GLYPH[suit]
		chipMark.TextColor3 = INK[suit]
	end

	-- Where their i-th card of n sits.
	local function theirAt(i: number, n: number): Vector2
		local w = cardW * 0.62
		local step = if n > 1 then math.min(w + 4, (width - 24 - w) / (n - 1)) else 0
		return Vector2.new((width - (w + step * (n - 1))) / 2 + (i - 1) * step, theirY)
	end

	local function theirRender()
		local n: number = theirCount
		for i = #theirCards, n + 1, -1 do
			theirCards[i]:Destroy()
			theirCards[i] = nil
		end
		for i = 1, n do
			local card = theirCards[i]
			local at = theirAt(i, n)
			local goal = UDim2.fromOffset(at.X, at.Y)
			if card then
				Motion.to(card, 0.3, { Position = goal })
			else
				card = Kit.new("Frame", { Name = "Card" .. i, Position = goal, Parent = theirRow })
				theirCards[i] = card
			end
			card.Size = UDim2.fromOffset(cardW * 0.62, cardH * 0.62)
			card.ZIndex = i
			paint(card, 0, math.floor(cardW * 0.62), backed(3 - me))
		end
		theirName.Text = them .. " · " .. n .. (if n == 1 then " card" else " cards")
	end

	-- The hand, in rows that keep every card at least 44 px to touch.
	local function handAt(): { [number]: Vector2 }
		local sorted = table.clone(hand)
		table.sort(sorted)
		local n = #sorted
		local most = math.max(1, math.floor((width - 16 - cardW) / 44) + 1)
		local rows = math.max(1, math.ceil(n / most))
		local per = math.ceil(n / rows)
		local down = if rows > 1 then math.min(cardH * 0.8, (handH - cardH - 8) / (rows - 1)) else 0
		local out: { [number]: Vector2 } = {}
		local top = handY + math.max(8, (handH - cardH - (rows - 1) * down) / 2)
		for i, card in sorted do
			local row = (i - 1) // per
			local inRow = math.min(per, n - row * per)
			local step = if inRow > 1 then math.min(cardW + 8, (width - 16 - cardW) / (inRow - 1)) else 0
			local x = (width - (cardW + step * (inRow - 1))) / 2 + ((i - 1) % per) * step
			out[card] = Vector2.new(x, top + row * down)
		end
		return out
	end

	local function canAct(): boolean
		return active
			and state.turn == me
			and sent == nil
			and not drawing
			and flying == 0
			and not state.winner
	end

	local function highlight()
		local can = canAct()
		local mine = state.turn == me and not state.winner
		local any = false
		local at = handAt()
		for card, button in cards do
			local fits = Rules.fits(card, pileCard, shownSuit)
			any = any or fits
			local spot = at[card]
			if spot then
				local raise = if mine and fits then 8 else 0
				Motion.to(button, 0.15, { Position = UDim2.fromOffset(spot.X, spot.Y - raise) })
			end
			local dim = button:FindFirstChild("Dim") :: Frame?
			if dim then
				dim.Visible = mine and not fits
			end
		end
		deck.Active = can and not any
		local stroke = deck:FindFirstChildOfClass("UIStroke")
		if stroke then
			Theme.bind(stroke, { Color = if mine and not any then "you" else "edge" })
			stroke.Thickness = if mine and not any then 4 else 2
		end
		if state.winner then
			note.Text = if state.winner == me
				then "You win"
				elseif state.winner == 0 then "Level"
				else them .. " wins"
		elseif mine then
			note.Text = if any then "Match the shape or number" else "No match: tap the pile to draw"
		else
			note.Text = them .. " is choosing"
		end
	end

	local choose: (number) -> ()
	local function makeCard(card: number, at: Vector2): TextButton
		local button = cardButton("Card" .. card, handRow)
		button.Position = UDim2.fromOffset(at.X, at.Y)
		button.Size = UDim2.fromOffset(cardW, cardH)
		paint(button, card, cardW)
		Kit.new("Frame", {
			Name = "Dim",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.55,
			Corner = math.max(6, cardW // 7),
			Visible = false,
			ZIndex = 3,
			Parent = button,
		})
		button.Activated:Connect(function()
			choose(card)
		end)
		cards[card] = button
		return button
	end

	-- Rows lower down sit over the ones above.
	local function order()
		local sorted = table.clone(hand)
		table.sort(sorted)
		for i, card in sorted do
			local button = cards[card]
			if button then
				button.ZIndex = i
			end
		end
	end

	local function handRender()
		for card, button in cards do
			if not table.find(hand, card) then
				button:Destroy()
				cards[card] = nil
			end
		end
		local at = handAt()
		for _, card in hand do
			local button = cards[card]
			if button then
				button.Size = UDim2.fromOffset(cardW, cardH)
				paint(button, card, cardW)
				Motion.to(button, 0.3, { Position = UDim2.fromOffset(at[card].X, at[card].Y) })
			else
				makeCard(card, at[card])
			end
		end
		order()
	end

	-- A card across the table. `from` face may differ from `to` face: it turns
	-- over on the way. Returns at once; `done` runs when it lands.
	local function fly(
		from: Vector2,
		to: Vector2,
		face: number,
		becomes: number,
		done: () -> (),
		gold: boolean? -- whose back it shows
	)
		flying += 1
		local holder = Kit.group({
			Name = "Flying",
			Position = UDim2.fromOffset(from.X, from.Y),
			Size = UDim2.fromOffset(cardW, cardH),
			ZIndex = 60,
			Parent = board,
		})
		local inner = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromScale(1, 1),
			Parent = holder,
		})
		paint(inner, face, cardW, gold)
		Motion.to(
			holder,
			FLIGHT,
			{ Position = UDim2.fromOffset(to.X, to.Y) },
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut
		)
		Sound.play("tap", "cardFlip")
		task.spawn(function()
			if face ~= becomes then
				Motion.to(
					inner,
					FLIGHT / 2,
					{ Size = UDim2.fromScale(0.05, 1) },
					Enum.EasingStyle.Sine,
					Enum.EasingDirection.In
				)
				Motion.wait(FLIGHT / 2)
				if not alive then
					return
				end
				paint(inner, becomes, cardW)
				Motion.to(inner, FLIGHT / 2, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Sine)
				Motion.wait(FLIGHT / 2)
			else
				Motion.wait(FLIGHT)
			end
			flying -= 1
			if alive then
				holder:Destroy()
				done()
			end
		end)
	end

	local suits = Kit.new("Frame", {
		Name = "Suits",
		Corner = 16,
		Visible = false,
		ZIndex = 80,
		Theme = { BackgroundColor3 = "card" },
		Parent = board,
	})
	Kit.outline(suits)
	Kit.text("Eight! Choose the next shape", 16, {
		Position = UDim2.fromOffset(0, 8),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = suits,
	})

	-- Send a card, showing it leave at once.
	local function play(card: number, suit: number?)
		local button = cards[card]
		if not button then
			return
		end
		choosing = nil
		suits.Visible = false
		sent = card
		landsAt = os.clock() + FLIGHT
		local from = Vector2.new(button.Position.X.Offset, button.Position.Y.Offset)
		button:Destroy()
		cards[card] = nil
		table.remove(hand, table.find(hand, card) :: number)
		fly(from, Vector2.new(pileX, midY), card, card, function()
			-- not if the server has refused it meanwhile
			if sent == card then
				pileCard, shownSuit = card, suit or Rules.suit(card)
				showPile()
			end
		end)
		handRender()
		ctx.act({ play = card, suit = suit })
	end

	for suit, name in Rules.SUITS do
		local button = Kit.new("TextButton", {
			Name = "Suit" .. suit,
			Text = GLYPH[name] .. "\n" .. NAMES[suit],
			TextSize = 14,
			FontFace = Theme.Title,
			BackgroundColor3 = PAPER,
			TextColor3 = INK[name],
			Corner = 10,
			Position = UDim2.new((suit - 1) * 0.25, 6, 0, 36),
			Size = UDim2.new(0.25, -12, 0, 56),
			Parent = suits,
		})
		Kit.key(button)
		button.Activated:Connect(function()
			if choosing and canAct() then
				play(choosing, suit)
			end
		end)
	end

	function choose(card: number)
		if not canAct() then
			return
		end
		if not Rules.fits(card, pileCard, shownSuit) then
			choosing, suits.Visible = nil, false
			Motion.shake(cards[card])
			return
		end
		if Rules.rank(card) == Rules.WILD then
			choosing = card
			suits.Visible = true
			return
		end
		choosing, suits.Visible = nil, false
		play(card, nil)
	end

	function draw()
		if not canAct() or #Rules.playable(hand, pileCard, shownSuit) > 0 then
			return
		end
		drawing = true
		highlight()
		ctx.act({ draw = true })
	end
	maid:add(deck.Activated:Connect(function()
		draw()
	end))

	local function render()
		hand = table.clone(state.hand)
		pileCard, theirCount, shownSuit = state.top, state.theirCount, state.suit
		showPile()
		theirRender()
		handRender()
		deckCount.Text = state.deckCount .. " left"
		highlight()
	end

	local function layout()
		local size = root.AbsoluteSize
		if size.X <= 0 then
			return
		end
		width = math.floor(math.min(size.X - 4, 520))
		local height = math.floor(math.min(size.Y - 4, 660))
		cardH = math.floor(math.clamp(height * 0.19, 62, 104))
		cardW = math.floor(cardH / 1.4)
		board.Position = UDim2.fromOffset((size.X - width) // 2, (size.Y - height) // 2)
		board.Size = UDim2.fromOffset(width, height)
		theirName.Position = UDim2.fromOffset(0, 4)
		theirName.Size = UDim2.new(1, 0, 0, 20)
		theirY = 26
		midY = math.floor(theirY + cardH * 0.62 + 10)
		noteY = midY + cardH + 18
		handY = noteY + 22
		handH = height - handY - 6
		-- Spare room goes above the hand.
		local spare = handH - (cardH + 110)
		if spare > 0 then
			midY += spare // 3
			noteY += spare // 2
			handY += spare * 2 // 3
			handH -= spare * 2 // 3
		end
		deckX = width // 2 - cardW - 14
		pileX = width // 2 + 2
		deck.Position = UDim2.fromOffset(deckX, midY)
		deck.Size = UDim2.fromOffset(cardW, cardH)
		paint(deck, 0, cardW, backed(me))
		deckCount.Position = UDim2.fromOffset(deckX - 10, midY + cardH + 1)
		deckCount.Size = UDim2.fromOffset(cardW + 20, 16)
		pile.Position = UDim2.fromOffset(pileX, midY)
		pile.Size = UDim2.fromOffset(cardW, cardH)
		chip.Position = UDim2.fromOffset(pileX + cardW + 10, midY + (cardH - 40) // 2)
		chip.Size = UDim2.fromOffset(40, 40)
		note.Position = UDim2.fromOffset(4, noteY)
		note.Size = UDim2.new(1, -8, 0, 20)
		suits.Position = UDim2.fromOffset(8, midY - 12)
		suits.Size = UDim2.new(1, -16, 0, 104)
		render()
	end
	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()

	local function wait(seconds: number)
		if seconds > 0 then
			Motion.wait(seconds)
		end
	end

	return {
		update = function(newState: any, events: { Types.Event })
			state = newState
			for _, event in events do
				if event.kind == "resync" then
					sent, drawing, choosing, suits.Visible = nil, false, nil, false
				elseif event.kind == "play" then
					if event.seat == me and sent == event.card then
						wait(landsAt - os.clock())
					else
						local from
						if event.seat == me then
							local button = cards[event.card]
							from = if button
								then Vector2.new(button.Position.X.Offset, button.Position.Y.Offset)
								else Vector2.new(width / 2, handY)
							table.remove(hand, table.find(hand, event.card) or 0)
							handRender()
						else
							from = theirAt(theirCount, theirCount)
							theirCount -= 1
							theirRender()
						end
						local face = if event.seat == me then event.card else 0
						fly(from, Vector2.new(pileX, midY), face, event.card, function()
							pileCard, shownSuit = event.card, event.suit
							showPile()
						end, backed(3 - me))
						wait(FLIGHT + 0.05)
					end
					if not alive then
						return
					end
					pileCard, shownSuit = event.card, event.suit
					showPile()
					Sound.play("place", "cardFlip")
					Motion.pulse(chip, 1, 1.2)
					sent = nil
				elseif event.kind == "draw" then
					local from = Vector2.new(deckX, midY)
					if event.seat == me then
						local old = table.clone(hand)
						hand = table.clone(state.hand)
						local new: number? = nil
						for _, card in hand do
							if not table.find(old, card) then
								new = card
							end
						end
						if new then
							local to = handAt()[new]
							handRender()
							local button = cards[new]
							if button then
								button.Visible = false
							end
							fly(from, to, 0, new, function()
								if button and button.Parent then
									button.Visible = true
								end
							end, backed(me))
						end
					else
						fly(from, theirAt(theirCount + 1, theirCount + 1), 0, 0, function()
							theirCount += 1
							theirRender()
						end, backed(3 - me))
						note.Text = them .. " draws a card"
					end
					wait(FLIGHT + 0.05)
					drawing = false
				elseif event.kind == "shuffle" then
					note.Text = "Shuffling the pile"
					Motion.pop(deck, 0.7)
					wait(0.3)
				elseif event.kind == "pass" then
					note.Text = if event.seat == me then "Nothing to draw: you pass" else them .. " passes"
					drawing = false
					wait(0.6)
				end
				if not alive then
					return
				end
			end
			sent, drawing = nil, false
			render()
		end,
		setTurn = function(value: boolean)
			active = value
			if not value then
				choosing, suits.Visible = nil, false
			end
			highlight()
		end,
		busy = function(): boolean
			return flying > 0
		end,
		destroy = function()
			alive = false
			maid:clean()
		end,
	}
end

return View
