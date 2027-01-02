--!strict
-- The popup behind a match's menu button: who is playing, then the sound options.
local Common = require(script.Parent.Common)
local MatchBars = require(script.Parent.MatchBars)
local SoundControls = require(script.Parent.SoundControls)
local Bests = require(script.Parent.Parent.Core.Bests)
local Games = require(script.Parent.Parent.Core.Games)
local Net = require(script.Parent.Parent.Core.Net)
local Store = require(script.Parent.Parent.Core.Store)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)

local LEVELS = { easy = "Easy", medium = "Medium", hard = "Hard" }

local MatchMenu = {}

-- "3W · 2L" for this game, or overall where this one has not been played.
local function record(profile: Types.Profile, gameId: string): string
	local found = profile.games[gameId]
	if found and found.w + found.l + found.d > 0 then
		return `{found.w}W · {found.l}L`
	end
	return `{profile.total.w}W · {profile.total.l}L overall`
end

local function row(
	content: Frame,
	order: number,
	mine: boolean,
	player: Types.PlayerInfo
): (TextLabel, TextLabel)
	local frame = Kit.new("Frame", {
		Name = if mine then "MyStats" else "TheirStats",
		Size = UDim2.new(1, 0, 0, 40),
		Corner = 16,
		LayoutOrder = order,
		Theme = { BackgroundColor3 = "well" },
		Parent = content,
	})
	MatchBars.face(mine, player.userId, 24, frame).Position = UDim2.fromOffset(10, 8)
	local name = Kit.text(if mine then "You" else player.name, 16, {
		Position = UDim2.fromOffset(42, 2),
		Size = UDim2.new(1, -170, 0, 20),
		FontFace = Theme.Bold,
		Parent = frame,
	})
	local level = Kit.text("", 12, {
		Name = "Level",
		Position = UDim2.fromOffset(42, 21),
		Size = UDim2.new(1, -170, 0, 16),
		Theme = { TextColor3 = "quiet" },
		Parent = frame,
	})
	local value = Kit.text("", 14, {
		Name = "Record",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(122, 20),
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = frame,
	})
	level.Text = if player.cpu then LEVELS[player.cpu] else "Level " .. player.level
	return name, value
end

-- `live`: the match has not ended, so the popup says that it goes on.
function MatchMenu.open(session: any, live: boolean)
	local seat: number = session.seat
	local me: Types.PlayerInfo, them: Types.PlayerInfo = session.players[seat], session.players[3 - seat]
	local gameId: string = session.gameId
	Common.popup("MatchMenu", "Menu", function(content)
		local order = 1
		local function line(text: string, name: string)
			order += 1
			Common.lines(
				text,
				Theme.Size.Tag,
				"quiet",
				{ Name = name, LayoutOrder = order, Parent = content }
			)
		end
		line(`{Games.title(gameId)}: wins and losses`, "StatsTitle")
		order += 1
		local _, mine = row(content, order, true, me)
		local profile: Types.Profile? = Store.get("profile")
		if profile then
			mine.Text = record(profile, gameId)
		end
		if session.solo then
			local today, all = Bests.score(profile, gameId)
			local best = Common.bests("score", today, all)
			mine.Text = ""
			line(
				if session.daily
					then "Daily Challenge. One try today."
					elseif best == "" then "Practice. No best yet."
					else best,
				"Best"
			)
		else
			order += 1
			local _, theirs = row(content, order, false, them)
			if them.cpu then
				-- The CPU keeps no record: mine against this level instead.
				local levels = profile and profile.cpu[gameId]
				local tally = levels and levels[them.cpu]
				mine.Text = if tally then `{tally.w}W · {tally.l}L` else "0W · 0L"
				theirs.Text = ""
				line("Your record is against this CPU level.", "CpuNote")
			elseif session.online then
				theirs.Text = "…"
				task.spawn(function()
					local reply = Net.call("Profile", { userId = them.userId })
					if theirs.Parent then
						theirs.Text = if reply.ok and reply.data
							then record(reply.data, gameId)
							else "No record"
					end
				end)
			end
		end
		if live then
			line("The game does not pause while this is open.", "Live")
		end
		SoundControls(content, order + 1)
	end)
end

return MatchMenu
