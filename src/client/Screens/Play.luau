--!strict
-- Home: the greeting, three ways in, and the games in rows that move sideways.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Common = require(script.Parent.Common)
local Icons = require(script.Parent.Icons)
local GameCard = require(script.Parent.GameCard)
local Layout = require(script.Parent.Parent.Core.Layout)
local Listing = require(script.Parent.Parent.Core.Listing)
local Store = require(script.Parent.Parent.Core.Store)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Games = require(script.Parent.Parent.Core.Games)
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)
local Xp = require(game:GetService("ReplicatedStorage").Shared.Xp)
local Flairs = require(game:GetService("ReplicatedStorage").Shared.Flairs)

local POPULAR = 10 -- the rest are behind See All
local SIDE = 64 -- the margin the arrows live in on wide screens

type Row = { key: string, title: string, frame: Frame, maid: Maid.Maid, drawn: string }

local Play = {}

-- Home showing only the favourites. It outlasts a change of tab.
local onlyFavourites = false
-- The filter's five words need this much; a narrower screen scrolls it sideways.
local FILTER_LEAST, FILTER_MOST = 350, 560

local function fitting(list: { Types.GameInfo }): { Types.GameInfo }
	local way, out = Listing.way(), {}
	for _, info in list do
		if Listing.supports(info.id, way) then
			table.insert(out, info)
		end
	end
	return out
end

local function gamesFor(key: string): { Types.GameInfo }
	if key == "favourites" then
		local all = Listing.favouritesFirst()
		local out = {}
		for _, info in all do
			if GameCard.favourite(info.id) and Listing.supports(info.id, Listing.way()) then
				table.insert(out, info)
			end
		end
		return out
	end
	local out = {}
	for _, info in fitting(Listing.popular()) do
		if key == "popular" then
			if #out < POPULAR then
				table.insert(out, info)
			end
		elseif info.category == key then
			table.insert(out, info)
		end
	end
	if key ~= "popular" then
		for _, info in fitting(Games.soon()) do
			if info.category == key then
				table.insert(out, info)
			end
		end
	end
	return out
end

-- How wide the home page's content is.
local function pageWidth(): number
	local width = Layout.size().X
	return if Layout.wide() then math.min(Layout.PAGE, width - SIDE * 2) else width - Theme.Gap.l * 2
end

-- The width of a card, its picture, and how many fit across.
local function measure(): (number, number, number)
	if not Layout.wide() then
		return 148, 80, 2
	end
	local width = pageWidth()
	local across = math.max(1, (width + Theme.Gap.l) // (200 + Theme.Gap.l))
	local card = (width - Theme.Gap.l * (across - 1)) // across
	return card, if card >= 180 then 112 else 80, across
end

local function arrow(forward: boolean, onClick: () -> (), props: Kit.Props): TextButton
	props.Name = if forward then "Next" else "Previous"
	props.Size = UDim2.fromOffset(44, 44)
	props.Corner = Theme.Corner.button
	props.Text = if forward then "›" else "‹"
	props.TextSize = 28
	props.FontFace = Theme.Title
	props.Theme = { BackgroundColor3 = "card", TextColor3 = "text" }
	local button: TextButton = Kit.new("TextButton", props)
	Kit.outline(button)
	if Icons.centre(button, if forward then "arrowRight" else "arrowLeft", 20, "text") then
		button.Text = ""
	end
	Common.tappable(button, onClick)
	return button
end

local function drawRow(app: any, row: Row)
	local list = gamesFor(row.key)
	local width, icon, across = measure()
	local ids = {}
	for i, info in list do
		ids[i] = info.id
	end
	local wide = Layout.wide()
	local signature = `{width} {icon} {wide} {table.concat(ids, " ")}`
	if signature == row.drawn then
		return
	end
	row.drawn = signature
	row.maid:clean()
	row.frame.Visible = #list > 0
	if #list == 0 then
		return
	end
	local height = GameCard.height(icon)
	row.frame.Size = UDim2.new(1, 0, 0, 44 + height + Theme.Gap.s)

	local head = row.maid:add(Kit.group({ Size = UDim2.new(1, 0, 0, 44), Parent = row.frame }))
	Kit.text(row.title, Theme.Size.Heading, { Size = UDim2.new(1, -96, 1, 0), Parent = head })
	Common.button("See All  ›", "text", function()
		if row.key == "favourites" then
			app.allGames("all", "favourites")
		elseif row.key == "popular" then
			app.allGames("all", "popular")
		else
			app.allGames(row.key, "popular")
		end
	end, {
		Name = "SeeAll",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(88, 44),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Right,
		Theme = { TextColor3 = "text" },
		Parent = head,
	})

	-- Room round the cards for their outline. On phones the strip
	-- runs to the edge of the screen, so it is clear there is more.
	local spill = if wide then Theme.Gap.xs else Theme.Gap.l
	local strip: ScrollingFrame = row.maid:add(Kit.new("ScrollingFrame", {
		Name = "Strip",
		Position = UDim2.fromOffset(-Theme.Gap.xs, 44 - Theme.Gap.xs),
		Size = UDim2.new(1, Theme.Gap.xs + spill, 0, height + Theme.Gap.s + Theme.Gap.xs),
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		-- With a mouse the arrows move the row, so the wheel stays with the page.
		ScrollingEnabled = not (wide and UserInputService.MouseEnabled),
		Parent = row.frame,
	}, { Kit.stack("x", Theme.Gap.l, nil, Enum.VerticalAlignment.Top), Kit.pad(Theme.Gap.xs) }))
	for i, info in list do
		local card: GuiObject = if Games.has(info.id)
			then GameCard.new(app, info, width, icon, row.maid, strip)
			else row.maid:add(GameCard.soon(info, width, icon, strip))
		card.LayoutOrder = i
	end

	if wide and #list > across then
		local page = across * (width + Theme.Gap.l)
		local last = #list * (width + Theme.Gap.l) - page
		local target = strip.CanvasPosition.X
		local function move(direction: number)
			target = math.clamp(target + direction * page, 0, last)
			Motion.to(strip, 0.25, { CanvasPosition = Vector2.new(target, 0) })
		end
		local middle = 44 + height // 2 - 22
		row.maid:add(arrow(false, function()
			move(-1)
		end, { Position = UDim2.fromOffset(-56, middle), Parent = row.frame }))
		row.maid:add(arrow(true, function()
			move(1)
		end, { Position = UDim2.new(1, 12, 0, middle), Parent = row.frame }))
	end
end

function Play.build(parent: Frame, app: any, maid: Maid.Maid)
	local column = Common.page(parent, Layout.PAGE, 24)
	local limit = column:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint

	local head = Kit.group({ Name = "Head", LayoutOrder = 1, Parent = column })
	-- The name with the level beside it, or under it where the two do not fit.
	local who = Kit.group({ Name = "Who", Size = UDim2.new(1, 0, 0, 36), Parent = head })
	local named = maid:add(Maid.new())
	local level = Kit.text("", 14, {
		Name = "Level",
		Size = UDim2.fromOffset(0, 18),
		AutomaticSize = Enum.AutomaticSize.X,
		TextTruncate = Enum.TextTruncate.None,
		Theme = { TextColor3 = "quiet" },
		Parent = who,
	})
	local wrapped = false
	local arrange: (() -> ())? = nil
	local tag: Frame? = nil
	local label: TextLabel? = nil
	local flairs = 0
	local function place()
		local row, text = tag, label
		if not row or not text or who.AbsoluteSize.X <= 0 then
			return
		end
		local name = text.TextBounds.X + flairs * (24 + Theme.Gap.xs)
		local need = name + Theme.Gap.m + level.TextBounds.X
		local under = need > who.AbsoluteSize.X
		-- A name with no flairs fills its row, so the row is cut to the name.
		row.Size = if under then UDim2.new(1, 0, 0, 36) else UDim2.fromOffset(math.ceil(name) + 2, 36)
		level.Position = if under
			then UDim2.fromOffset(0, 40)
			else UDim2.fromOffset(math.ceil(name) + Theme.Gap.m, 11)
		if under ~= wrapped then
			wrapped = under
			if arrange then
				arrange()
			end
		end
	end
	maid:add(who:GetPropertyChangedSignal("AbsoluteSize"):Connect(place))
	maid:add(level:GetPropertyChangedSignal("TextBounds"):Connect(place))
	maid:add(Store.watch("profile", function(profile)
		named:clean()
		local name = if profile then profile.name else Players.LocalPlayer.DisplayName
		local row, text = Common.nameTag(who, "Hi, " .. name, profile and profile.flairs, {
			Size = UDim2.new(1, 0, 0, 36),
		}, Theme.Size.Title)
		named:add(row)
		tag, label = row, text
		flairs = math.min(if profile and profile.flairs then #profile.flairs else 0, Flairs.MAX)
		named:add(text:GetPropertyChangedSignal("TextBounds"):Connect(place))
		local n, into, need = Xp.progress(if profile then profile.xp else 0)
		level.Text = `Level {n} · {into} of {need} XP`
		place()
	end))

	-- The four buttons share one box, so they can never run past the edge.
	local actions = Kit.group({ Name = "Actions", Parent = head })

	local quick = Common.button("Quick Match", "main", function()
		app.quickPicker()
	end, { Name = "QuickMatch", Parent = actions })
	local party = Common.button("Create Lobby", "soft", function()
		app.createLobby()
	end, { Name = "CreateLobby", Parent = actions })
	local join = Common.button("Join with Code", "plain", function()
		app.joinScreen()
	end, { Name = "JoinCode", Parent = actions })
	local invite = Common.button("Invite Friends", "brand", function()
		app.inviteFriend(nil)
	end, { Name = "InviteFriends", Parent = actions })

	local ways = Kit.group({ Name = "Ways", Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 2, Parent = column })
	local strip = Kit.new("ScrollingFrame", {
		Name = "WayStrip",
		Position = UDim2.fromOffset(0, -3),
		ScrollingDirection = Enum.ScrollingDirection.X,
		Parent = ways,
	})
	local room = Kit.group({ Position = UDim2.fromOffset(3, 3), Parent = strip })
	local function count(): number
		local n = 0
		for _, info in Listing.favouritesFirst() do
			if GameCard.favourite(info.id) then
				n += 1
			end
		end
		return n
	end
	local labels = table.clone(Listing.WAY_NAMES)
	local FAVOURITES = #labels + 1
	labels[FAVOURITES] = `Favourites ({count()})`
	local function selected(): number
		return if onlyFavourites then FAVOURITES else table.find(Listing.WAYS, Listing.way()) :: number
	end
	local redraw: () -> ()
	local showWay = Common.filter(room, labels, selected(), function(i)
		onlyFavourites = i == FAVOURITES
		-- Favourites are shown however they can be played.
		Listing.setWay(if onlyFavourites then "all" else Listing.WAYS[i])
		redraw()
	end)
	local favourites = room:FindFirstChild("Way" .. labels[FAVOURITES], true) :: TextButton
	favourites.Name = "WayFavourites"
	local none = Common.empty(column, "No favourites yet", "Tap the star on any game to keep it here.", 3)
	none.Name = "NoFavourites"

	-- Looks like a field; the typing happens in All Games, which has the search.
	local find = Kit.new("TextButton", {
		Name = "SearchBar",
		Corner = Theme.Corner.button,
		Theme = { BackgroundColor3 = "well" },
		Parent = ways,
	})
	Kit.outline(find)
	Icons.ui("search", 20, "quiet", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Parent = find,
	})
	Kit.text("Search for a Game", 16, {
		Position = UDim2.fromOffset(40, 0),
		Size = UDim2.new(1, -48, 1, 0),
		Theme = { TextColor3 = "quiet" },
		Parent = find,
	})
	Common.tappable(find, function()
		app.allGames("all", "popular", true)
	end)

	local rows: { Row } = {}
	for i, entry in
		{
			{ "favourites", "Favourites" },
			{ "popular", "Popular" },
			{ "board", "Board" },
			{ "brain", "Brain" },
			{ "arcade", "Arcade" },
		}
	do
		local frame = Kit.group({ Name = entry[2], LayoutOrder = i + 2, Parent = column })
		table.insert(
			rows,
			{ key = entry[1], title = entry[2], frame = frame, maid = maid:add(Maid.new()), drawn = "" }
		)
	end

	local function draw()
		local n = count()
		favourites.Text = `Favourites ({n})`
		none.Visible = onlyFavourites and n == 0
		for _, row in rows do
			drawRow(app, row)
			local wanted = not onlyFavourites or row.key == "favourites"
			row.frame.Visible = wanted and #gamesFor(row.key) > 0
		end
	end
	redraw = draw

	local function layout()
		local wide = Layout.wide()
		local width = pageWidth()
		limit.MaxSize = Vector2.new(width + Theme.Gap.l * 2, math.huge)
		local tall = if wrapped then 58 else 36
		if wide then
			-- Narrower windows put the buttons under the greeting.
			local under = width < 1100
			local y = if under then tall + Theme.Gap.s else 0
			head.Size = UDim2.new(1, 0, 0, y + 58)
			who.Position = UDim2.fromOffset(0, if under or wrapped then 0 else 8)
			who.Size = UDim2.new(1, if under then 0 else -828, 0, tall)
			actions.AnchorPoint = Vector2.new(if under then 0 else 1, 0)
			actions.Position = if under then UDim2.fromOffset(0, y) else UDim2.new(1, -Theme.Gap.s, 0, 0)
			-- A tablet is narrower than the row: the four shrink together.
			actions.Size = UDim2.fromOffset(if under then math.min(804, width - Theme.Gap.s) else 804, 52)
			local function at(button: GuiObject, x: number, w: number)
				button.Position = UDim2.fromScale(x / 804, 0)
				button.Size = UDim2.new(w / 804, 0, 0, 52)
			end
			at(quick, 0, 240)
			at(party, 252, 176)
			at(join, 440, 176)
			at(invite, 628, 176)
		else
			local y = tall + Theme.Gap.s
			head.Size = UDim2.new(1, 0, 0, y + 52 * 2 + 16 + Theme.Outline)
			who.Position, who.Size = UDim2.new(), UDim2.new(1, 0, 0, tall)
			actions.AnchorPoint, actions.Position = Vector2.zero, UDim2.new()
			actions.Size = UDim2.fromScale(1, 1)
			local half = UDim2.new(0.5, -6, 0, 52)
			quick.Position, quick.Size = UDim2.fromOffset(0, y), half
			party.Position, party.Size = UDim2.new(0.5, 6, 0, y), half
			join.Position, join.Size = UDim2.fromOffset(0, y + 68), half
			invite.Position, invite.Size = UDim2.new(0.5, 6, 0, y + 68), half
		end
		-- Beside the filter where there is room, else on its own line under it.
		local inline = wide and width >= 800
		local filter = math.clamp(if inline then FILTER_MOST else width - 6, FILTER_LEAST, FILTER_MOST)
		room.Size = UDim2.fromOffset(filter, 40)
		strip.CanvasSize = UDim2.fromOffset(filter + 6, 0)
		strip.Size = if inline then UDim2.fromOffset(filter + 6, 46) else UDim2.new(1, 0, 0, 46)
		if inline then
			ways.Size = UDim2.new(1, 0, 0, 40)
			find.AnchorPoint = Vector2.new(1, 0)
			find.Position = UDim2.new(1, -Theme.Gap.s, 0, 0)
			find.Size = UDim2.fromOffset(math.min(320, width - filter - 32), 40)
		else
			ways.Size = UDim2.new(1, 0, 0, 96)
			find.AnchorPoint = Vector2.zero
			find.Position = UDim2.fromOffset(3, 52)
			find.Size = UDim2.new(1, -6, 0, 44)
		end
		draw()
	end
	arrange = layout
	maid:add(Layout.watch(function()
		layout()
		place()
	end))

	-- Only a changed list redraws a row, so a new profile costs little.
	maid:add(Store.watch("profile", draw))
	maid:add(Store.watch("popular", draw))
	maid:add(Store.watch("way", function()
		if Listing.way() ~= "all" then
			onlyFavourites = false
		end
		showWay(selected())
		draw()
	end))
end

return Play
