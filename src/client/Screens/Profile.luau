--!strict
-- A player's level, matches against people and the CPU, how you compare, their
-- latest matches, then each game.
local Players = game:GetService("Players")

local Common = require(script.Parent.Common)
local Icons = require(script.Parent.Icons)
local Levels = require(script.Parent.Levels)
local Personalise = require(script.Parent.Personalise)
local Bests = require(script.Parent.Parent.Core.Bests)
local Games = require(script.Parent.Parent.Core.Games)
local Layout = require(script.Parent.Parent.Core.Layout)
local Net = require(script.Parent.Parent.Core.Net)
local Router = require(script.Parent.Parent.Core.Router)
local Store = require(script.Parent.Parent.Core.Store)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)
local Xp = require(game:GetService("ReplicatedStorage").Shared.Xp)

local FIRST = 5 -- matches listed before "Show all"
local TOP = 5 -- games listed before "Show all"
local SIDE = 1100 -- from this width the three parts sit side by side

local Profile = {}

-- Catalog order first, so lists do not jump around.
local function ids(map: { [string]: any }): { string }
	local out = {}
	for id in map do
		table.insert(out, id)
	end
	table.sort(out, function(a, b)
		return Games.name(a) < Games.name(b)
	end)
	return out
end

local function group(parent: Instance, gap: number, order: number?, props: Kit.Props?): Frame
	local all: Kit.Props = {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order or 0,
		Parent = parent,
	}
	for key, value in props or {} do
		all[key] = value
	end
	return Kit.group(all, { Kit.stack("y", gap) })
end

-- An icon, a name and up to two lines under it.
local function line(
	parent: Instance,
	gameId: string,
	order: number,
	detail: string,
	best: string?,
	even: boolean?
): Frame
	local height = if best or even then 64 else 48
	local row = Kit.group({ Size = UDim2.new(1, 0, 0, height), LayoutOrder = order, Parent = parent })
	Icons.draw(gameId, 44, { Position = UDim2.fromOffset(0, 2), Parent = row })
	local function text(value: string, y: number, size: number, token: Theme.Token): TextLabel
		return Kit.text(value, size, {
			Position = UDim2.fromOffset(56, y),
			Size = UDim2.new(1, -56, 0, 20),
			Theme = { TextColor3 = token },
			Parent = row,
		})
	end
	text(Games.title(gameId), 2, Theme.Size.Body, "text").FontFace = Theme.Title
	text(detail, 26, Theme.Size.Label, "quiet").Name = "Detail"
	if best then
		text(best, 44, Theme.Size.Tag, "quiet").Name = "Best"
	end
	return row
end

local function best(profile: Types.Profile, id: string): string?
	local record = profile.games[id]
	if not record then
		return nil
	end
	local info = Games.info(id)
	local today, all = Bests.mark(profile, id)
	local out = if info and info.best
		then Common.bests("score", today, all or record.best)
		else Common.bests("streak", today, all or record.bestStreak)
	return if out == "" then nil else out
end

-- A popup of its own with the whole of a list; `add` puts row `at` in it.
local function whole(name: string, title: string, count: number, add: (parent: Frame, at: number) -> ())
	Common.popup(name, title, function(content)
		for i = 1, count do
			add(content, i)
		end
	end)
end

-- `even`: beside Player History, so both cards have rows of one height.
local function byGame(parent: Instance, profile: Types.Profile, order: number, even: boolean)
	local stats = profile.stats
	Common.section(parent, "Game Statistics", order)
	if next(stats.games) == nil then
		Common.empty(parent, "No records yet", "Play someone and it shows up here.", order + 1).Name = "Card"
		return
	end
	-- The most played first.
	local list = ids(stats.games)
	local function played(id: string): number
		local split = stats.games[id]
		return Common.played(split.people) + Common.played(split.cpu)
	end
	table.sort(list, function(a, b)
		local x, y = played(a), played(b)
		if x ~= y then
			return x > y
		end
		return Games.name(a) < Games.name(b)
	end)
	local function add(to: Instance, at: number)
		local id = list[at]
		local split = stats.games[id]
		local parts = {}
		if Common.played(split.people) > 0 then
			table.insert(parts, `People {split.people.w} - {split.people.l}`)
		end
		if Common.played(split.cpu) > 0 then
			table.insert(parts, `CPU {split.cpu.w} - {split.cpu.l}`)
		end
		line(to, id, at, table.concat(parts, " · "), best(profile, id), even and to.Name == "ByGame")
	end
	local panel = Common.panel(parent, if even then 8 else 16, order + 1)
	panel.Name = "ByGame"
	for i = 1, math.min(TOP, #list) do
		add(panel, i)
	end
	if #list > TOP then
		Common.button(`Show all ({#list})`, "plain", function()
			whole("GamesAll", "Game Statistics", #list, add)
		end, { Name = "ByGameMore", LayoutOrder = 1000, Size = UDim2.new(1, 0, 0, 44), Parent = panel })
	end
end

local function recent(app: any, parent: Instance, profile: Types.Profile, order: number, even: boolean)
	Common.section(parent, "Player History", order)
	if #profile.history == 0 then
		Common.empty(parent, "No matches yet", "The last 50 matches are listed here.", order + 1).Name =
			"Card"
		return
	end
	local function add(to: Instance, i: number)
		local entry = profile.history[i]
		local row = Kit.new("TextButton", {
			Name = "Match",
			Size = UDim2.new(1, 0, 0, if even and to.Name == "RecentList" then 64 else 48),
			BackgroundTransparency = 1,
			LayoutOrder = i,
			Parent = to,
		})
		Icons.draw(entry.game, 44, { Position = UDim2.fromOffset(0, 2), Parent = row })
		local against = if entry.level then "CPU" else entry.opponent
		local said = if entry.outcome == "win"
			then `Won against {against}`
			elseif entry.outcome == "loss" then `Lost to {against}`
			else `Drew with {against}`
		Kit.text(Games.name(entry.game), Theme.Size.Body, {
			Position = UDim2.fromOffset(56, 2),
			Size = UDim2.new(1, -112, 0, 20),
			FontFace = Theme.Title,
			Parent = row,
		})
		Kit.text(os.date("%d %b", entry.at) :: string, Theme.Size.Tag, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 4),
			Size = UDim2.fromOffset(52, 16),
			TextXAlignment = Enum.TextXAlignment.Right,
			Theme = { TextColor3 = "quiet" },
			Parent = row,
		})
		Kit.text(said, Theme.Size.Label, {
			Name = "Said",
			Position = UDim2.fromOffset(56, 26),
			Size = UDim2.new(1, -56, 0, 20),
			Theme = {
				TextColor3 = if entry.outcome == "win"
					then "good"
					elseif entry.outcome == "loss" then "opp"
					else "quiet",
			},
			Parent = row,
		})
		if entry.opponentId > 0 then
			Common.tappable(row, function()
				app.showProfile(entry.opponentId, entry.opponent)
			end)
		end
	end
	local panel = Common.panel(parent, if even then 8 else 16, order + 1)
	panel.Name = "RecentList"
	for i = 1, math.min(FIRST, #profile.history) do
		add(panel, i)
	end
	if #profile.history > FIRST then
		Common.button(`Show all ({#profile.history})`, "plain", function()
			whole("HistoryAll", "Player History", #profile.history, add)
		end, { Name = "RecentMore", LayoutOrder = 1000, Size = UDim2.new(1, 0, 0, 44), Parent = panel })
	end
end

local function levelCard(app: any, parent: Instance, profile: Types.Profile, mine: boolean, order: number)
	local card = Common.panel(parent, 16, order)
	card.Name = "LevelCard"
	local who = Kit.group({ Size = UDim2.new(1, 0, 0, 64), LayoutOrder = 1, Parent = card })
	Kit.avatar(profile.userId, 64, { Parent = who })
	Common.nameTag(who, profile.name, profile.flairs, {
		Position = UDim2.fromOffset(76, 4),
		Size = UDim2.new(1, -76, 0, 36),
	}, Theme.Size.Title)
	local level, into, need = Xp.progress(profile.xp)
	Kit.text(`Level {level}`, Theme.Size.Label, {
		Name = "Level",
		Position = UDim2.fromOffset(76, 42),
		Size = UDim2.new(1, -76, 0, 20),
		Theme = { TextColor3 = "quiet" },
		Parent = who,
	})
	local progress = Kit.progress("accent", { LayoutOrder = 2, Parent = card })
	Kit.outline(progress.frame)
	progress.set(into / need)
	Kit.text(`{into} of {need} XP to level {level + 1}`, Theme.Size.Label, {
		LayoutOrder = 3,
		Theme = { TextColor3 = "quiet" },
		Parent = card,
	})
	local buttons =
		Kit.group({ Size = UDim2.new(1, 0, 0, 44 + Theme.Outline), LayoutOrder = 4, Parent = card })
	if mine then
		Common.button("Personalise", "plain", function()
			Personalise.open(app)
		end, {
			Name = "Personalise",
			Size = UDim2.fromOffset(136, 44),
			TextSize = Theme.Size.Body,
			Parent = buttons,
		})
	end
	local levels: TextButton
	levels = Common.button("Levels", "main", function()
		Levels.open(profile.xp, levels)
	end, {
		Name = "Levels",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(100, 44),
		TextSize = Theme.Size.Body,
		Parent = buttons,
	})
end

local function matches(parent: Instance, stats: Types.Stats, mine: boolean, order: number)
	local card = Common.panel(parent, 8, order)
	card.Name = "AllMatches"
	local head = Kit.group({ Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 1, Parent = card })
	Kit.text("All Matches", Theme.Size.Heading, { Size = UDim2.new(1, -80, 1, 0), Parent = head })
	Kit.text(Common.number(stats.matches), Theme.Size.Heading, {
		Name = "Total",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 80, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = head,
	})
	local function block(title: string, name: string, tally: Types.Tally, rate: number?, at: number)
		Kit.text(title, Theme.Size.Label, {
			LayoutOrder = at,
			Theme = { TextColor3 = "quiet" },
			Parent = card,
		})
		local row =
			Kit.group({ Name = name, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = at + 1, Parent = card })
		for i, value in
			{
				{ "Won", "WON", Common.number(tally.w) },
				{ "Lost", "LOST", Common.number(tally.l) },
				{ "Rate", "WIN RATE", if rate then `{rate}%` else "-" },
			}
		do
			local cell = Kit.group({
				Position = UDim2.fromScale((i - 1) / 3, 0),
				Size = UDim2.fromScale(1 / 3, 1),
				Parent = row,
			})
			Kit.text(value[3], Theme.Size.Title, {
				Name = value[1],
				Size = UDim2.new(1, 0, 0, 34),
				TextXAlignment = Enum.TextXAlignment.Center,
				Theme = { TextColor3 = if i == 3 and rate then "good" else "text" },
				Parent = cell,
			})
			Kit.text(value[2], Theme.Size.Tag, {
				Position = UDim2.fromOffset(0, 34),
				Size = UDim2.new(1, 0, 0, 16),
				TextXAlignment = Enum.TextXAlignment.Center,
				FontFace = Theme.Bold,
				Theme = { TextColor3 = "quiet" },
				Parent = cell,
			})
		end
	end
	block("Against People", "People", stats.people, stats.peopleRate, 2)
	if mine then
		block("Single-Player and CPU Stats", "Cpu", stats.cpu, stats.cpuRate, 4)
		Kit.text(`Single-player games: {Common.number(stats.solo or 0)}`, Theme.Size.Label, {
			Name = "SinglePlayer",
			LayoutOrder = 6,
			Theme = { TextColor3 = "quiet" },
			Parent = card,
		})
	end
end

-- Only ever between you and them. `versus` is nil when it could not be read.
local function headToHead(parent: Instance, profile: Types.Profile, order: number)
	local panel = Common.panel(parent, 8, order)
	panel.Name = "HeadToHead"
	Kit.text("Head to Head", Theme.Size.Heading, {
		Size = UDim2.new(1, 0, 0, 26),
		LayoutOrder = 0,
		Parent = panel,
	})
	local versus = profile.versus
	if not versus or Common.played(versus.total) == 0 then
		local text = if versus then "No history yet" else "Not available right now"
		Common.lines(text, Theme.Size.Body, "quiet", { LayoutOrder = 1, Parent = panel })
		return
	end
	Common.lines(Common.headline(versus.total, profile.name), 20, nil, { LayoutOrder = 1, Parent = panel })
	local shown = 0
	for _, id in ids(versus.games) do
		if not Games.info(id) then
			continue
		end
		shown += 1
		local i = shown
		local tally = versus.games[id]
		Common.lines(
			`{Games.name(id)}  {tally.w}-{tally.l}`,
			16,
			"quiet",
			{ LayoutOrder = 1 + i, Parent = panel }
		)
	end
end

local function mode(): number
	local width = Layout.size().X
	return if width >= SIDE then 3 elseif Layout.wide() then 2 else 1
end

local WIDTHS = { 560, 960, 1224 + 32 }

-- Keeps the two list cards as tall as each other, however little is in one.
local function level(a: GuiObject, b: GuiObject)
	local least = {}
	for _, card in { a, b } do
		table.insert(least, Kit.new("UISizeConstraint", { Parent = card }))
	end
	local function match()
		local tall = math.max(a.AbsoluteSize.Y, b.AbsoluteSize.Y)
		for _, limit in least do
			if limit.MinSize.Y < tall then
				limit.MinSize = Vector2.new(0, tall)
			end
		end
	end
	a:GetPropertyChangedSignal("AbsoluteSize"):Connect(match)
	b:GetPropertyChangedSignal("AbsoluteSize"):Connect(match)
	match()
end

-- Fills `holder` for the width there is.
local function render(app: any, holder: Frame, profile: Types.Profile, mine: boolean)
	local columns = mode()
	local function cards(parent: Instance)
		levelCard(app, parent, profile, mine, 1)
		matches(parent, profile.stats, mine, 2)
		if not mine then
			headToHead(parent, profile, 3)
		end
	end
	local function lists(parent: Instance)
		byGame(parent, profile, 6, columns == 3)
	end

	if columns == 1 then
		local column = group(holder, Common.apart(Theme.Gap.l))
		cards(column)
		recent(app, column, profile, 4, false)
		lists(column)
		return
	end
	local row = Kit.group({
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = holder,
	})
	-- Shares of the width, in the proportions of the approved picture.
	local shares = if columns == 3 then { 448, 364, 364 } else { 1, 1 }
	local sum = 0
	for _, share in shares do
		sum += share
	end
	local gaps = (#shares - 1) * Theme.Gap.xl
	local before = 0
	local places: { Frame } = {}
	for i, share in shares do
		places[i] = group(row, Common.apart(Theme.Gap.l), i, {
			Position = UDim2.new(before / sum, (i - 1) * Theme.Gap.xl - before / sum * gaps, 0, 0),
			Size = UDim2.new(share / sum, -share / sum * gaps, 0, 0),
		})
		before += share
	end
	cards(places[1])
	recent(app, places[2], profile, 4, columns == 3)
	lists(places[columns])
	if columns == 3 then
		local history = places[2]:FindFirstChild("RecentList") or places[2]:FindFirstChild("Card")
		local records = places[3]:FindFirstChild("ByGame") or places[3]:FindFirstChild("Card")
		level(history :: GuiObject, records :: GuiObject)
	end
end

local function load(app: any, column: Frame, userId: number, maid: Maid.Maid, name: string?)
	local mine = userId == Players.LocalPlayer.UserId
	local content = maid:add(Maid.new())
	local holder = group(column, 12, 2)
	local last: Types.Profile? = nil
	local limit = column:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint

	local function show(profile: Types.Profile)
		last = profile
		content:clean()
		limit.MaxSize = Vector2.new(WIDTHS[mode()], math.huge)
		local inner = content:add(group(holder, 16))
		render(app, inner, profile, mine)
	end

	local drawn = mode()
	maid:add(Layout.watch(function()
		limit.MaxSize = Vector2.new(WIDTHS[mode()], math.huge)
		if mode() ~= drawn then
			drawn = mode()
			if last then
				show(last)
			end
		end
	end))

	local cached: Types.Profile? = Store.get("profile")
	if mine and cached then
		show(cached)
		-- New flairs, a match just played.
		local seen = cached
		maid:add(Store.watch("profile", function(profile)
			if profile ~= seen and last then
				seen = profile
				show(profile)
			end
		end))
	else
		content:add(Common.empty(holder, "Loading", name or "One moment."))
	end

	local function fetch()
		local reply = Net.call("Profile", { userId = userId })
		if not holder.Parent then
			return
		end
		if reply.ok and reply.data then
			local profile: Types.Profile = reply.data
			if mine then
				last = last or profile
				Store.set("profile", profile)
				if last == profile then
					show(profile)
				end
			else
				if profile.versus then
					app.versus[userId] = profile.versus
				end
				show(profile)
			end
		elseif not (mine and cached) then
			content:clean()
			local box = content:add(Common.empty(holder, "Nothing to show", reply.err or "Try again."))
			Common.button("Try again", "plain", function()
				task.spawn(fetch)
			end, { LayoutOrder = 3, Parent = box })
		end
	end
	maid:add(task.spawn(fetch))
end

function Profile.tab(parent: Frame, app: any, maid: Maid.Maid)
	local column, scroll = Common.page(parent, WIDTHS[mode()], 16)
	load(app, column, Players.LocalPlayer.UserId, maid, nil)
	Common.centreColumn(column, scroll, maid)
end

function Profile.open(app: any, userId: number, name: string?)
	Router.push("Profile" .. userId, "side", function(screen)
		local column, scroll = Common.page(screen.frame, WIDTHS[mode()], 16)
		Common.header(column, "Player", screen.close, 1)
		load(app, column, userId, screen.maid, name)
		Common.centreColumn(column, scroll, screen.maid)
	end)
end

return Profile
