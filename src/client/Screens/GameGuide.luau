--!strict
-- A short guide to the whole game, opened from Settings. The one place that says
-- how XP is earned.
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Xp = require(game:GetService("ReplicatedStorage").Shared.Xp)

local STEPS = {
	{ "Jump In", "Pick a game on Home, search for one, or tap Quick Match." },
	{ "Play Friends", "Create a lobby and share its code, or invite your friends." },
	{ "On Your Own", "Puzzles and score games have Practice. The rest have the CPU." },
	{ "Favourites", "Tap the star on a game to keep it at the top." },
}

local GameGuide = {}

function GameGuide.open()
	Common.popup("GameGuideSheet", "Game Guide", function(content)
		local function block(order: number, title: string, text: string, name: string?)
			local card = Kit.new("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Corner = 16,
				LayoutOrder = order,
				Theme = { BackgroundColor3 = "well" },
				Parent = content,
			}, { Kit.stack("y", Theme.Gap.xs), Kit.pad(Theme.Gap.l, Theme.Gap.m) })
			Common.lines(title, Theme.Size.Body, nil, { LayoutOrder = 1, Parent = card })
			Common.lines(text, Theme.Size.Label, nil, { Name = name, LayoutOrder = 2, Parent = card })
		end
		for i, step in STEPS do
			block(i, step[1], step[2])
		end
		block(#STEPS + 1, "Levels and XP", Xp.howLine(), "XpInfo")
	end)
end

return GameGuide
