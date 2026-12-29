--!strict
-- The Social tab: friends who are online, and the leaderboard.
local Common = require(script.Parent.Common)
local Leaderboard = require(script.Parent.Leaderboard)
local Friends = require(script.Parent.Parent.Core.Friends)
local Layout = require(script.Parent.Parent.Core.Layout)
local Net = require(script.Parent.Parent.Core.Net)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Theme = require(script.Parent.Parent.Ui.Theme)

local REFRESH = 30
local KEEP = 60 -- seconds a friend's flairs are kept
local WIDTH = 560
local SIDE = 1100 -- from this width friends and leaderboard sit side by side
local FRIENDS = 440 -- the friends pane there
local MAIN = 52 -- the height of the two main tabs

local Screen = {}

local page = 1 -- the view last looked at
local summaries: { [number]: { at: number, flairs: { string } } } = {}

-- Flairs of friends who have played. Yields.
local function fetchFlairs(list: { Friends.Friend })
	local ids = {}
	for _, friend in list do
		local known = summaries[friend.userId]
		if (not known or os.clock() - known.at >= KEEP) and #ids < 50 then
			table.insert(ids, friend.userId)
		end
	end
	if #ids == 0 then
		return
	end
	local reply = Net.call("Summaries", { userIds = ids })
	if not reply.ok or not reply.data then
		return
	end
	for _, id in ids do
		summaries[id] = { at = os.clock(), flairs = {} }
	end
	for _, player in reply.data.players do
		summaries[player.userId] = { at = os.clock(), flairs = player.flairs or {} }
	end
end

local function record(app: any, friend: Friends.Friend): string
	local versus = app.versus[friend.userId]
	if not versus then
		return "Tap to see their profile"
	elseif Common.played(versus.total) == 0 then
		return "No matches yet"
	end
	return `You {versus.total.w} · {friend.name} {versus.total.l}`
end

local function friendsView(parent: Frame, app: any, maid: Maid.Maid)
	local column = Common.page(parent, WIDTH, Common.apart(Theme.Gap.l), 4)
	Common.button("Invite Friends", "brand", function()
		app.inviteFriend(nil)
	end, { Name = "InviteFriends", LayoutOrder = 1, Parent = column })
	local body = Kit.group({
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		Parent = column,
	}, { Kit.stack("y", Common.apart(Theme.Gap.l)) })

	local rows = maid:add(Maid.new())
	local function draw(list: { Friends.Friend }?, loaded: boolean)
		rows:clean()
		if not loaded then
			rows:add(Common.empty(body, "Finding your friends", "One moment."))
			return
		end
		if not list then
			local box = rows:add(Common.empty(body, "Could not load friends", "Roblox did not answer."))
			Common.button("Try again", "plain", function()
				draw(nil, false)
				task.spawn(function()
					draw(Friends.online(), true)
				end)
			end, { LayoutOrder = 3, Parent = box })
			return
		end
		if #list == 0 then
			rows:add(Common.empty(body, "No friends online", "Start a room and send them an invite."))
			return
		end
		for i, friend in list do
			local row = rows:add(Kit.new("TextButton", {
				Name = "Friend",
				Size = UDim2.new(1, 0, 0, 96),
				LayoutOrder = i,
				Corner = Theme.Corner.card,
				Theme = { BackgroundColor3 = "card" },
				Parent = body,
			}))
			Kit.outline(row)
			Common.tappable(row, function()
				app.showProfile(friend.userId, friend.name)
			end)
			Kit.avatar(friend.userId, 44, { Position = UDim2.fromOffset(16, 24), Parent = row })
			local known = summaries[friend.userId]
			Common.nameTag(row, friend.name, known and known.flairs, {
				Position = UDim2.fromOffset(72, 14),
				Size = UDim2.new(1, -180, 0, 22),
			}, Theme.Size.Body)
			Kit.text(if friend.inGame then "In this game" else "Online", 14, {
				Name = "Status",
				Position = UDim2.fromOffset(72, 40),
				Size = UDim2.new(1, -180, 0, 18),
				Theme = { TextColor3 = if friend.inGame then "good" else "quiet" },
				Parent = row,
			})
			Kit.text(record(app, friend), 14, {
				Name = "Record",
				Position = UDim2.fromOffset(72, 62),
				Size = UDim2.new(1, -88, 0, 18),
				Theme = { TextColor3 = "quiet" },
				Parent = row,
			})
			Common.button("Invite", "main", function()
				app.inviteFriend(friend)
			end, {
				Name = "Invite",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -16, 0, 14),
				Size = UDim2.fromOffset(84, 44),
				TextSize = Theme.Size.Body,
				Parent = row,
			})
		end
	end

	draw(nil, false)
	-- The thread is cancelled when the view is left.
	maid:add(task.spawn(function()
		local list = Friends.online()
		draw(list, true)
		while true do
			if list then
				fetchFlairs(list)
				draw(list, true)
			end
			task.wait(REFRESH)
			list = Friends.online() or list
			draw(list, true)
		end
	end))
end

local function sideBySide(parent: Frame, app: any, maid: Maid.Maid)
	local both = maid:add(Kit.group({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, Theme.Gap.l),
		Size = UDim2.new(1, -32, 1, -16),
		Parent = parent,
	}, { Kit.new("UISizeConstraint", { MaxSize = Vector2.new(1224, math.huge) }) }))
	-- The two halves are headed as large, as the tabs are on narrower screens.
	for i, title in { "Friends", "Leaderboard" } do
		Common.centered(title, Theme.Size.Title, nil, {
			Position = if i == 1 then UDim2.new() else UDim2.fromOffset(FRIENDS + Theme.Gap.l, 0),
			Size = if i == 1
				then UDim2.fromOffset(FRIENDS, 40)
				else UDim2.new(1, -FRIENDS - Theme.Gap.l, 0, 40),
			Parent = both,
		})
	end
	local friends = Kit.group({
		Name = "Friends",
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(0, FRIENDS, 1, -48),
		Parent = both,
	})
	local board = Kit.group({
		Name = "Board",
		Position = UDim2.fromOffset(FRIENDS + Theme.Gap.l, 48),
		Size = UDim2.new(1, -FRIENDS - Theme.Gap.l, 1, -48),
		Parent = both,
	})
	friendsView(friends, app, maid)
	Leaderboard.build(board, app, maid, true)
end

local function tabbed(parent: Frame, app: any, maid: Maid.Maid)
	local top = maid:add(Kit.group({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, Theme.Gap.m),
		Size = UDim2.new(1, -32, 0, MAIN),
		Parent = parent,
	}, { Kit.new("UISizeConstraint", { MaxSize = Vector2.new(WIDTH - 32, math.huge) }) }))
	-- 12 show between the tabs and what is under them.
	local body = maid:add(Kit.group({
		Position = UDim2.fromOffset(0, MAIN + 27),
		Size = UDim2.new(1, 0, 1, -MAIN - 27),
		ClipsDescendants = true,
		Parent = parent,
	}))
	local inner = maid:add(Maid.new())
	local function show(index: number)
		page = index
		inner:clean()
		local holder = inner:add(Kit.group({ Name = "View", Parent = body }))
		if index == 1 then
			friendsView(holder, app, inner)
		else
			Leaderboard.build(holder, app, inner, false)
		end
	end
	-- The two main tabs: one size of words, larger than anything under them.
	Common.pills(top, { "Friends", "Leaderboard" }, page, show, { Size = UDim2.fromScale(1, 1) })
	for _, button in top:GetDescendants() do
		if button:IsA("TextButton") then
			button.TextSize = Theme.Size.Heading
		end
	end
	show(page)
end

function Screen.build(parent: Frame, app: any, maid: Maid.Maid)
	local view = maid:add(Maid.new())
	local drawn: boolean? = nil
	maid:add(Layout.watch(function()
		local side = Layout.size().X >= SIDE
		if drawn == side then
			return
		end
		drawn = side
		view:clean();
		(if side then sideBySide else tabbed)(parent, app, view)
	end))
end

return Screen
