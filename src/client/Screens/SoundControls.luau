--!strict
-- The Music and Game Sounds levels, for Settings and the menu inside a match.
local Common = require(script.Parent.Common)
local Net = require(script.Parent.Parent.Core.Net)
local Store = require(script.Parent.Parent.Core.Store)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Music = require(script.Parent.Parent.Ui.Music)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)

local LEVELS = { "off", "soft", "loud" }
local ROWS = {
	{ key = "music", name = "Music", label = "Music" },
	{ key = "sound", name = "GameSounds", label = "Game Sounds" },
}

-- Applies at once and saves only what changed.
local function choose(key: string, level: string)
	local settings: any = table.clone(Store.get("settings"))
	settings[key] = level
	if key == "music" then
		Music.set(level)
	else
		Sound.level = level
	end
	Store.set("settings", settings)
	task.spawn(Net.call, "Settings", { [key] = level })
end

return function(parent: Instance, order: number): GuiObject
	local box = Kit.group({
		Name = "SoundControls",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		Parent = parent,
	}, { Kit.stack("y", Theme.Gap.s) })
	for i, each in ROWS do
		local row = Kit.group({
			Name = each.name,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = i,
			Parent = box,
		}, { Kit.stack("y", Theme.Gap.s) })
		Common.lines(each.label, Theme.Size.Label, "quiet", { LayoutOrder = 1, Parent = row })
		-- Room for the pills' outlines.
		local room = Kit.group({ Size = UDim2.new(1, 0, 0, Common.apart(44)), LayoutOrder = 2, Parent = row })
		local show = Common.pills(room, { "Off", "Soft", "Loud" }, nil, function(picked)
			choose(each.key, LEVELS[picked])
		end, { Position = UDim2.fromOffset(0, Theme.Outline) })
		-- Both places showing these stay in step.
		local unwatch = Store.watch("settings", function(settings)
			show(table.find(LEVELS, settings[each.key]) or 0)
		end)
		box.Destroying:Connect(unwatch)
	end
	return box
end
