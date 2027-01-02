--!strict
-- Go Fish: their cards face down on top, the pond in the middle, yours below,
-- gathered by rank. Tap a rank to ask for it. Cards fly to whoever gets them, and
-- the words in the middle say what happened until the next thing does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.GoFish.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local NAMES = { "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K" }
local PLURAL = { "Aces", "2s", "3s", "4s", "5s", "6s", "7s", "8s", "9s", "10s", "Jacks", "Queens", "Kings" }
-- A playing card is white in both themes, like the real thing.
local PAPER = Color3.fromHex("FFFDF6")
local INK = Color3.fromHex("241640")
local BACK = Color3.fromHex("1D7A8C")
local BACK_LINE = Color3.fromHex("BDEFF5")
local GOLD_BACK = Color3.fromHex("14285E")
local GOLD = Color3.fromHex("FFD24A")

local BACKS = 24 -- the most of their cards drawn
local FLIGHT = 0.55

local View = {}

-- `gold` wears the Shop's card back.
type Card = { frame: TextButton, rank: TextLabel, count: TextLabel, line: Frame, gold: boolean? }

local function card(parent: Instance, name: string): Card
	local frame = Kit.new("TextButton", {
		Name = name,
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = PAPER,
		AutoButtonColor = false,
		Corner = 8,
		Parent = parent,
	}) :: TextButton
	Kit.new(
		"UIStroke",
		{ ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 2, Color = INK, Parent = frame }
	)
	local line = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -8, 1, -8),
		BackgroundTransparency = 1,
		Corner = 5,
		Parent = frame,
	})
	Kit.new("UIStroke", { Name = "Edge", Thickness = 2, Color = BACK_LINE, Parent = line })
	local rank = Kit.text("", 28, {
		Name = "Rank",
		Size = UDim2.fromScale(1, 0.66),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Theme.Title,
		TextColor3 = INK,
		Theme = {}, -- ink on paper in both themes
		ZIndex = 2,
		Parent = frame,
	})
	local count = Kit.text("", 14, {
		Name = "Count",
		Position = UDim2.fromScale(0, 0.64),
		Size = UDim2.fromScale(1, 0.3),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = INK,
		Theme = {}, -- ink on paper in both themes
		ZIndex = 2,
		Parent = frame,
	})
	return { frame = frame, rank = rank, count = count, line = line }
end

-- Face up with a rank, or face down without one.
local function face(c: Card, rank: number?, count: number?)
	c.frame.BackgroundColor3 = if rank then PAPER elseif c.gold then GOLD_BACK else BACK
	local edge = c.line:FindFirstChild("Edge") :: UIStroke
	edge.Color = if c.gold then GOLD else BACK_LINE
	c.line.Visible = rank == nil
	c.rank.Text = if rank then NAMES[rank] else ""
	c.count.Text = if rank and count then `×{count}` else ""
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local seat, other = ctx.seat, 3 - ctx.seat
	local state: any = ctx.state
	local alive, mine, moving, sent = true, false, false, false
	local against: string = (ctx :: any).opponent or "Them"
	local function gold(who: number): boolean
		local style = if ctx.styles then ctx.styles[who] else nil
		return style ~= nil and style.cards == true
	end

	local root = maid:add(Kit.group({ Name = "GoFish", Parent = ctx.parent }))

	local function words(name: string, size: number, token: Theme.Token): TextLabel
		return Kit.text("", size, {
			Name = name,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			Theme = { TextColor3 = token },
			Parent = root,
		})
	end
	local theirHead = words("TheirHead", 14, "opp")
	local theirSets = words("TheirSets", 16, "opp")
	local mySets = words("MySets", 16, "you")
	local banner = words("Banner", 20, "text")
	banner.FontFace = Theme.Title
	local pondLabel = words("PondCount", 14, "quiet")

	local backs: { Card } = {}
	for i = 1, BACKS do
		backs[i] = card(root, "Back")
		backs[i].gold = gold(other)
		face(backs[i])
		backs[i].frame.Active = false
		backs[i].frame.ZIndex = 1 + i % 2
	end
	local pond: { Card } = {}
	for i = 1, 3 do
		pond[i] = card(root, "Pond")
		pond[i].gold = gold(seat)
		face(pond[i])
		pond[i].frame.Active = false
	end
	local hand: { [number]: Card } = {}
	local ask: (number) -> ()
	for rank = 1, 13 do
		local c = card(root, "Rank" .. rank)
		hand[rank] = c
		c.frame.Activated:Connect(function()
			ask(rank)
		end)
	end
	local flyers: { Card } = {}
	for i = 1, 5 do
		flyers[i] = card(root, "Flying")
		flyers[i].gold = gold(seat)
		flyers[i].frame.ZIndex = 10
		flyers[i].rank.ZIndex = 11
		flyers[i].count.ZIndex = 11
		flyers[i].frame.Visible = false
	end

	local width, height = 358, 430
	local cardW, cardH = 44, 62
	local pondY = 150
	local function theirSpot(): UDim2
		return UDim2.fromOffset(width / 2, 22 + 20)
	end
	local function mySpot(): UDim2
		return UDim2.fromOffset(width / 2, height - cardH)
	end
	local function pondSpot(): UDim2
		return UDim2.fromOffset(width / 2, pondY)
	end

	local function held(): { [number]: number }
		local out: { [number]: number } = {}
		for _, each in state.hand do
			local rank = Rules.rank(each)
			out[rank] = (out[rank] or 0) + 1
		end
		return out
	end

	local function sets(list: { number }): string
		if #list == 0 then
			return "No sets yet"
		end
		local names = {}
		for i, rank in list do
			names[i] = NAMES[rank]
		end
		return "Sets: " .. table.concat(names, "  ")
	end

	local function draw()
		local size = root.AbsoluteSize
		if size.X > 0 then
			width, height = size.X, size.Y
		end
		cardW = math.floor(math.clamp((width - 8) / 7 - 5, 40, 62))
		cardH = math.floor(math.min(cardW * 1.4, height * 0.16))

		local function place(label: TextLabel, y: number, tall: number)
			label.Position = UDim2.fromOffset(4, y)
			label.Size = UDim2.fromOffset(width - 8, tall)
		end
		place(theirHead, 0, 20)
		-- a short screen has their cards smaller, so that the pond still has room
		local short = height < 360
		local setsTop = if short then 50 else 66
		place(theirSets, setsTop, 20)
		-- room is always kept for two lines of cards, so nothing moves under a finger
		local setsY = height - 2 * (cardH + 6) - 23
		local bannerY = setsY - 44
		pondY = math.floor((setsTop + 20 + bannerY) / 2)
		local pondH = math.min(cardH, bannerY - setsTop - 26)
		place(mySets, setsY, 20)
		place(banner, bannerY, 44)
		banner.TextSize = if width < 320 then 16 else 20
		theirHead.Text = `{against}: {state.theirs} card{if state.theirs == 1 then "" else "s"}`
		theirSets.Text = sets(state.books[other])
		mySets.Text = sets(state.books[seat])

		local n = math.min(state.theirs, BACKS)
		local gap = math.min(30, (width - 40) / math.max(1, n))
		for i, c in backs do
			c.frame.Visible = i <= n
			c.frame.Size = if short then UDim2.fromOffset(21, 29) else UDim2.fromOffset(28, 40)
			c.frame.Position = UDim2.fromOffset(width / 2 + (i - (n + 1) / 2) * gap, if short then 35 else 42)
		end
		for i, c in pond do
			c.frame.Visible = state.pond >= i
			c.frame.Size = UDim2.fromOffset(math.floor(pondH * 0.72), pondH)
			c.frame.Position = pondSpot() + UDim2.fromOffset((i - 2) * 4, (i - 2) * -3)
		end
		pondLabel.Position = UDim2.fromOffset(width / 2 + cardW, pondY - 20)
		pondLabel.Size = UDim2.fromOffset(width / 2 - cardW - 4, 40)
		pondLabel.Text = if state.pond > 0 then `Pond: {state.pond}` else "Pond empty"

		local ranks: { number } = {}
		local counts = held()
		for rank = 1, 13 do
			if counts[rank] then
				table.insert(ranks, rank)
			end
			hand[rank].frame.Visible = counts[rank] ~= nil
		end
		local across = 7
		local lines = math.ceil(#ranks / across)
		local can = mine and not moving and not sent and state.turn == seat and not state.over
		for i, rank in ranks do
			local row = (i - 1) // across
			local inRow = math.min(across, #ranks - row * across)
			local col = (i - 1) % across
			local c = hand[rank]
			c.frame.Size = UDim2.fromOffset(cardW, cardH)
			c.frame.Position = UDim2.fromOffset(
				width / 2 + (col - (inRow - 1) / 2) * (cardW + 5),
				height - 1 - cardH / 2 - (lines - 1 - row) * (cardH + 6)
			)
			face(c, rank, counts[rank])
			c.frame.Active = can
			c.frame.BackgroundTransparency = if can or moving then 0 else 0.25
		end
	end

	local function say(text: string, token: Theme.Token?)
		banner.Text = text
		Theme.bind(banner, { TextColor3 = token or "text" })
	end

	-- Send `count` cards from one place to another.
	local function fly(from: UDim2, to: UDim2, count: number, rank: number?)
		if Motion.reduced() then
			return
		end
		for i = 1, math.min(count, #flyers) do
			local c = flyers[i]
			face(c, rank)
			c.frame.Size = UDim2.fromOffset(cardW, cardH)
			c.frame.Position = from
			c.frame.Visible = true
			Motion.to(
				c.frame,
				FLIGHT,
				{ Position = to + UDim2.fromOffset((i - 1) * 8, 0) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.InOut,
				(i - 1) * 0.08
			)
		end
		Sound.play("place", "cardShuffle")
		Motion.wait(FLIGHT + 0.08 * math.min(count, #flyers))
		for _, c in flyers do
			c.frame.Visible = false
		end
	end

	ask = function(rank: number)
		if not mine or moving or sent or state.turn ~= seat or state.over or not held()[rank] then
			return
		end
		sent = true
		say(`Any {PLURAL[rank]}?`, "you")
		Sound.play("tap")
		draw()
		ctx.act({ rank = rank })
	end

	local function opening()
		say(
			if state.turn == seat then "Tap a card to ask for it" else `{against} is choosing`,
			if state.turn == seat then "you" else "opp"
		)
	end

	draw()
	opening()
	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(draw))

	local function update(value: any, events: { Types.Event })
		local before = state
		state = value
		ctx.state = value
		sent = false
		moving = true
		for _, each in events do
			if each.kind == "resync" then
				break
			elseif each.kind == "ask" then
				local me = each.seat == seat
				local who = if me then "You" else against
				local rank = PLURAL[each.rank]
				say(
					if me then `You ask: any {rank}?` else `{against} asks: any {rank}?`,
					if me then "you" else "opp"
				)
				if not me then
					Sound.play("turn")
					if hand[each.rank].frame.Visible then
						Motion.pop(hand[each.rank].frame, 1.2, 0.35)
					end
				end
				Motion.wait(0.75)
				local from = if me then theirSpot() else mySpot()
				local to = if me then mySpot() else theirSpot()
				if each.count > 0 then
					say(
						`{who} {if me then "get" else "gets"} {each.count} of the {rank}`,
						if me then "you" else "opp"
					)
					fly(from, to, each.count, each.rank)
				else
					say("Go fish!", if me then "you" else "opp")
					if each.fished then
						local drawn: number? = nil
						for _, e in events do
							if e.kind == "draw" and e.card then
								drawn = Rules.rank(e.card :: number)
							end
						end
						fly(pondSpot(), to, 1, drawn)
						if each.again then
							say(`{who} fished a {NAMES[each.rank]}! Again`, if me then "you" else "opp")
						elseif me and drawn then
							say(`Go fish! You drew a {NAMES[drawn]}`, "you")
						else
							say(`Go fish! {against} drew a card`, "opp")
						end
					else
						say("The pond is empty", "quiet")
					end
				end
			elseif each.kind == "book" then
				local me = each.seat == seat
				say(
					`{if me then "You make" else against .. " makes"} a set of {PLURAL[each.rank]}!`,
					if me then "you" else "opp"
				)
				draw()
				Motion.pop(if me then mySets else theirSets, 1.3, 0.35)
				Sound.play(if me then "good" else "bad")
				Motion.wait(0.6)
			elseif each.kind == "refill" then
				draw()
				fly(pondSpot(), if each.seat == seat then mySpot() else theirSpot(), each.count)
			end
		end
		moving = false
		draw()
		if state.turn == seat and before.turn ~= seat and not state.over then
			for _, c in hand do
				if c.frame.Visible then
					Motion.pop(c.frame, 0.9, 0.2)
				end
			end
		end
	end

	return {
		update = function(value: any, events: { Types.Event })
			if alive then
				update(value, events)
			end
		end,
		setTurn = function(value: boolean)
			mine = value
			draw()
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
