--!strict
-- Home: the greeting, three ways in, and the games in rows that move sideways.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Common = require(script.Parent.Common)
local Daily = require(script.Parent.Daily)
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

local POPULAR = 10 -- the rest are behind See All
local WHO = 62 -- the greeting: the name, a gap, the level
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
	local gaps = column:FindFirstChildOfClass("UIListLayout") :: UIListLayout

	local head = Kit.group({ Name = "Head", LayoutOrder = 1, Parent = column })
	-- The name, with the level on a line of its own under it: a long name or a
	-- large number never runs into the other.
	local who = Kit.group({ Name = "Who", Size = UDim2.new(1, 0, 0, WHO), Parent = head })
	local named = maid:add(Maid.new())
	local level = Kit.text("", 14, {
		Name = "Level",
		Position = UDim2.fromOffset(0, 44),
		Size = UDim2.new(1, 0, 0, 18),
		Theme = { TextColor3 = "quiet" },
		Parent = who,
	})
	maid:add(Store.watch("profile", function(profile)
		named:clean()
		local name = if profile then profile.name else Players.LocalPlayer.DisplayName
		local row = Common.nameTag(who, "Hi, " .. name, profile and profile.flairs, {
			Size = UDim2.new(1, 0, 0, 36),
		}, Theme.Size.Title)
		named:add(row)
		local n, into, need = Xp.progress(if profile then profile.xp else 0)
		level.Text = `Level {n} · {into} of {need} XP`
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

	-- The day's two things, side by side.
	local dailies = Kit.group({ Name = "Dailies", LayoutOrder = 2, Parent = column })
	local challenge = Daily.card(dailies, 1, maid, app.daily)
	local reward = Daily.reward(dailies, 2, maid, app.toast)

	local ways = Kit.group({ Name = "Ways", Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 3, Parent = column })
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
	local none = Common.empty(column, "No favourites yet", "Tap the star on any game to keep it here.", 4)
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
	local entries = { { "favourites", "Favourites" }, { "popular", "Popular" } }
	for _, group in Listing.GROUPS do
		table.insert(entries, { group.id, group.name })
	end
	for i, entry in entries do
		local frame = Kit.group({ Name = entry[2], LayoutOrder = i + 4, Parent = column })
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
			-- Favourites show under their own filter, and only there.
			local wanted = onlyFavourites == (row.key == "favourites")
			row.frame.Visible = wanted and #gamesFor(row.key) > 0
		end
	end
	redraw = draw

	local function layout()
		local wide = Layout.wide()
		-- A short phone closes up the page, so the games start on the first screen.
		local short = not wide and Layout.size().Y < 640
		local width = pageWidth()
		limit.MaxSize = Vector2.new(width + Theme.Gap.l * 2, math.huge)
		if wide then
			-- Narrower windows put the buttons under the greeting.
			local under = width < 1300
			local y = if under then WHO + Theme.Gap.l else 0
			head.Size = UDim2.new(1, 0, 0, y + math.max(58, if under then 0 else WHO))
			who.Position = UDim2.new()
			who.Size = UDim2.new(1, if under then 0 else -828, 0, WHO)
			actions.AnchorPoint = Vector2.new(if under then 0 else 1, 0)
			actions.Position = if under then UDim2.fromOffset(0, y) else UDim2.new(1, -Theme.Gap.s, 0, 5)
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
			local y = WHO + (if short then Theme.Gap.s else Theme.Gap.l)
			local high, row = if short then 44 else 52, if short then 52 else 68
			head.Size = UDim2.new(1, 0, 0, y + row + high + Theme.Outline)
			who.Position, who.Size = UDim2.new(), UDim2.new(1, 0, 0, WHO)
			actions.AnchorPoint, actions.Position = Vector2.zero, UDim2.new()
			actions.Size = UDim2.fromScale(1, 1)
			local half = UDim2.new(0.5, -6, 0, high)
			quick.Position, quick.Size = UDim2.fromOffset(0, y), half
			party.Position, party.Size = UDim2.new(0.5, 6, 0, y), half
			join.Position, join.Size = UDim2.fromOffset(0, y + row), half
			invite.Position, invite.Size = UDim2.new(0.5, 6, 0, y + row), half
		end
		-- Inset by the outline, which is drawn outside them.
		local edge, high, above = Theme.Outline, Daily.HEIGHT, Daily.BADGE
		dailies.Size = UDim2.new(1, 0, 0, above + high + edge * 2)
		local half = UDim2.new(0.5, -edge - 4, 0, high)
		challenge.Position, challenge.Size = UDim2.fromOffset(edge, above + edge), half
		reward.Position, reward.Size = UDim2.new(0.5, 4, 0, above + edge), half
		gaps.Padding = UDim.new(0, if short then 10 else 24)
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
	maid:add(Layout.watch(layout))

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
