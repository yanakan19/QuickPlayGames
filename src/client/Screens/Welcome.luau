--!strict
-- The welcome for someone brand new: three short cards, about half a minute, and
-- then one easy game. Skippable, and never shown twice.
local Common = require(script.Parent.Common)
local Net = require(script.Parent.Parent.Core.Net)
local Store = require(script.Parent.Parent.Core.Store)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)

local Welcome = {}

Welcome.GAME = "TicTacToe" -- the easy first game, against the CPU

local PAGES = {
	{
		title = "Quick Games",
		lines = { "Short games you can play in a minute or two.", "On your own, or against someone else." },
	},
	{
		title = "Play Anyone",
		lines = {
			"Quick Match finds you an opponent.",
			"Create Lobby or Invite Friends to play people you know.",
		},
	},
	{
		title = "Every Day",
		lines = {
			"A new Daily Challenge, the same puzzle for everyone.",
			"Claim your reward on Home. Now try a game.",
		},
	},
}

-- Told to the server as soon as it opens, so leaving half way still counts.
local function seen()
	local settings: any = Store.get("settings")
	if settings then
		Store.set("settings", table.clone(settings))
	end
	task.spawn(function()
		Net.call("Settings", { welcomed = true })
	end)
end

local function open(play: () -> ())
	Common.popup("WelcomeSheet", "Welcome", function(content, sheet)
		local page = 1
		local title = Common.lines("", Theme.Size.Heading, nil, {
			Name = "WelcomeTitle",
			LayoutOrder = 1,
			Parent = content,
		})
		local words = Kit.new("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			Parent = content,
		})
		Kit.stack("y", Theme.Gap.s).Parent = words
		local count = Common.lines("", Theme.Size.Label, "quiet", { LayoutOrder = 3, Parent = content })
		local next: TextButton
		local function show()
			local now = PAGES[page]
			title.Text = now.title
			for _, child in words:GetChildren() do
				if child:IsA("TextLabel") then
					child:Destroy()
				end
			end
			for i, line in now.lines do
				Common.lines(line, Theme.Size.Body, nil, { LayoutOrder = i, Parent = words })
			end
			count.Text = `{page} of {#PAGES}`
			next.Text = if page == #PAGES then "Play My First Game" else "Next"
		end
		local function forward()
			if page < #PAGES then
				page += 1
				show()
			else
				sheet.close()
				play()
			end
		end
		next = Common.button(
			"Next",
			"main",
			forward,
			{ Name = "WelcomeNext", LayoutOrder = 4, Parent = content }
		)
		sheet.primary = forward
		Common.button(
			"Skip",
			"soft",
			sheet.close,
			{ Name = "WelcomeSkip", LayoutOrder = 5, Parent = content }
		)
		show()
	end)
end

-- Waits for a quiet moment on Home. `due` is the server's word that this player
-- is brand new.
function Welcome.start(due: boolean?, free: () -> boolean, play: () -> ())
	if not due then
		return
	end
	task.spawn(function()
		repeat
			task.wait(0.5)
		until free()
		seen()
		open(play)
	end)
end

return Welcome
