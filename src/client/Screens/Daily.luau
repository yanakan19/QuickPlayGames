--!strict
-- The daily challenge on Home: a card, and a popup with the rules, today's best
-- and the Play button. The server picks the game, runs it and scores it.
local Common = require(script.Parent.Common)
local Games = require(script.Parent.Parent.Core.Games)
local Net = require(script.Parent.Parent.Core.Net)
local Store = require(script.Parent.Parent.Core.Store)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rewards = require(game:GetService("ReplicatedStorage").Shared.Rewards)
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)

local DailyScreen = {}

local SHOWN = 10 -- rows of today's best
local HEIGHT = 72 -- of the two cards on Home
DailyScreen.HEIGHT = HEIGHT

-- { status = DailyStatus? , failed = true? } in the Store under "daily".
function DailyScreen.refresh()
	task.spawn(function()
		local reply = Net.call("Daily", {})
		Store.set("daily", if reply.ok and reply.data then { status = reply.data } else { failed = true })
	end)
end

local function score(gameId: string, value: number): string
	local info = Games.info(gameId)
	return Common.amount(value, info and info.unit)
end

-- The line under the title on the card.
local function line(value: any): string
	if not value then
		return "Loading..."
	end
	local status: Types.DailyStatus? = value.status
	if not status then
		return "Not Available Right Now. Tap to Try Again"
	elseif not status.played then
		return `{Games.name(status.gameId)} · One Try a Day`
	end
	local done = if status.value then score(status.gameId, status.value) else "No Score"
	return `Done Today: {done}`
end

-- Returns the card. `open` is called when it is tapped and the day is known.
function DailyScreen.card(parent: Instance, order: number, maid: Maid.Maid, open: () -> ()): TextButton
	local card = Kit.new("TextButton", {
		Name = "DailyCard",
		Size = UDim2.new(1, 0, 0, HEIGHT),
		Corner = Theme.Corner.card,
		LayoutOrder = order,
		Theme = { BackgroundColor3 = "card" },
		Parent = parent,
	})
	Kit.outline(card)
	Kit.text("Daily Challenge", Theme.Size.Heading, {
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.new(1, -116, 0, 26),
		FontFace = Theme.Title,
		Parent = card,
	})
	local under = Kit.text("", Theme.Size.Label, {
		Name = "DailyLine",
		Position = UDim2.fromOffset(16, 37),
		Size = UDim2.new(1, -116, 0, 30),
		TextWrapped = true,
		Theme = { TextColor3 = "quiet" },
		Parent = card,
	})
	local chip = Common.chip("Play", {
		Name = "DailyChip",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(0, 32),
		Parent = card,
	})
	maid:add(Store.watch("daily", function(value)
		under.Text = line(value)
		local status: Types.DailyStatus? = value.status
		local ready = status ~= nil and not status.played
		chip.Visible = status ~= nil
		chip.Text = if ready then "Play" else "Scores"
		Theme.bind(chip, {
			BackgroundColor3 = if ready then "accent" else "well",
			TextColor3 = if ready then "onAccent" else "text",
		})
	end))
	Common.tappable(card, function()
		local value: any = Store.get("daily")
		if value and value.status then
			open()
		else
			Store.set("daily", nil)
			under.Text = "Loading..."
			DailyScreen.refresh()
		end
	end)
	DailyScreen.refresh()
	return card
end

local NEVER = { day = 0, streak = 0, best = 0 }

-- What the reward card says about where things stand.
local function reward(claim: Rewards.Claim, today: number): string
	local streak = Rewards.streak(claim, today)
	local days = if streak == 1 then "1 Day in a Row" else `{streak} Days in a Row`
	local goal = Rewards.next(claim)
	return if goal then `{days} · {goal.name} at {goal.days}` else days
end

-- The daily reward: one tap a day, counted and saved by the server. `say` shows a
-- short message.
function DailyScreen.reward(parent: Instance, order: number, maid: Maid.Maid, say: (string) -> ()): TextButton
	local card = Kit.new("TextButton", {
		Name = "RewardCard",
		Size = UDim2.new(1, 0, 0, HEIGHT),
		Corner = Theme.Corner.card,
		LayoutOrder = order,
		Theme = { BackgroundColor3 = "card" },
		Parent = parent,
	})
	Kit.outline(card)
	Kit.text("Daily Reward", Theme.Size.Heading, {
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.new(1, -116, 0, 26),
		FontFace = Theme.Title,
		Parent = card,
	})
	local under = Kit.text("", Theme.Size.Label, {
		Name = "RewardLine",
		Position = UDim2.fromOffset(16, 37),
		Size = UDim2.new(1, -116, 0, 30),
		TextWrapped = true,
		Theme = { TextColor3 = "quiet" },
		Parent = card,
	})
	local chip = Common.chip("Claim", {
		Name = "RewardChip",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(0, 32),
		Parent = card,
	})
	local ready = false
	maid:add(Store.watch("profile", function(profile)
		local claim: Rewards.Claim = (profile and profile.claim) or NEVER
		local today = Rewards.day(os.time())
		ready = claim.day < today
		under.Text = reward(claim, today)
		chip.Text = if ready then "Claim" else "Claimed"
		Theme.bind(chip, {
			BackgroundColor3 = if ready then "accent" else "well",
			TextColor3 = if ready then "onAccent" else "text",
		})
	end))
	local busy = false
	Common.tappable(card, function()
		if busy then
			return
		end
		if not ready then
			say("Come back tomorrow for the next one.")
			return
		end
		busy = true
		task.spawn(function()
			local reply = Net.call("Claim", {})
			busy = false
			if not reply.ok then
				say(reply.err or "That did not work. Try again.")
				return
			end
			local profile: any = Store.get("profile")
			if profile then
				local updated = table.clone(profile)
				updated.claim, updated.flairStatus = reply.data.claim, reply.data.flairStatus
				Store.set("profile", updated)
			end
			for _, name in reply.data.unlocked do
				say("Unlocked: " .. name)
			end
		end)
	end)
	return card
end

-- The rules, today's best and, until the day's try is spent, Play.
function DailyScreen.popup(play: () -> ())
	local value: any = Store.get("daily")
	local status: Types.DailyStatus? = value and value.status
	if not status then
		return
	end
	local today: Types.DailyStatus = status
	local info = Games.info(today.gameId)
	Common.popup("DailySheet", "Daily Challenge", function(content, sheet)
		local order = 0
		local function say(text: string, size: number, token: Theme.Token?, name: string?): TextLabel
			order += 1
			return Common.lines(text, size, token, { Name = name, LayoutOrder = order, Parent = content })
		end
		say(Games.name(today.gameId), Theme.Size.Heading)
		local howTo: { string } = if info then info.howTo else {}
		for _, text in howTo do
			-- lines about beating the other player mean nothing here
			if not string.find(text, "wins") then
				say(text, Theme.Size.Label)
			end
		end
		say(
			"Everyone gets the same puzzle and one try. A new one comes at midnight UTC.",
			Theme.Size.Label,
			"quiet"
		)
		if today.gameId == "Sudoku" or today.gameId == "Backwords" then
			say("A score made with a hint is not listed.", Theme.Size.Label, "quiet")
		end
		if today.played then
			say(
				if today.value
					then `Your score today: {score(today.gameId, today.value)}`
					else "You've had today's try.",
				Theme.Size.Body,
				nil,
				"DailyMine"
			)
		else
			order += 1
			local button = Common.button("Play", "main", function()
				sheet.close()
				play()
			end, { Name = "DailyPlay", LayoutOrder = order, Parent = content })
			sheet.primary = function()
				button.Active = false
				sheet.close()
				play()
			end
		end
		say("Today's Best", Theme.Size.Heading)
		local note = say("Loading...", Theme.Size.Label, "quiet", "DailyNote")
		task.spawn(function()
			local reply = Net.call("DailyBoard", {})
			if not sheet.alive then
				return
			end
			if not reply.ok then
				note.Text = reply.err or "Couldn't load the leaderboard. Try again."
				return
			end
			local board: Types.DailyBoard = reply.data
			note.Text = if board.hidden then "You're hidden from leaderboards. Change it in Settings." else ""
			if #board.rows == 0 and not board.hidden then
				note.Text = "No scores yet. Be the first."
			end
			note.Visible = note.Text ~= ""
			for i = 1, math.min(#board.rows, SHOWN) do
				local row = board.rows[i]
				order += 1
				local frame = Kit.new("Frame", {
					Name = "DailyRow" .. i,
					Size = UDim2.new(1, 0, 0, 36),
					Corner = 12,
					LayoutOrder = order,
					Theme = { BackgroundColor3 = if board.rank == i then "youSoft" else "well" },
					Parent = content,
				})
				Kit.text(tostring(row.rank), Theme.Size.Label, {
					Position = UDim2.fromOffset(10, 0),
					Size = UDim2.new(0, 28, 1, 0),
					Parent = frame,
				})
				Kit.text(row.name, Theme.Size.Label, {
					Position = UDim2.fromOffset(40, 0),
					Size = UDim2.new(1, -180, 1, 0),
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = frame,
				})
				Kit.text(score(today.gameId, row.value), Theme.Size.Label, {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -10, 0, 0),
					Size = UDim2.new(0, 130, 1, 0),
					TextXAlignment = Enum.TextXAlignment.Right,
					Parent = frame,
				})
			end
		end)
	end)
end

return DailyScreen
