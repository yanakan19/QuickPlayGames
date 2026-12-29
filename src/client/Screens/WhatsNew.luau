--!strict
-- The version history. It also opens by itself once after an update.
local Common = require(script.Parent.Common)
local Net = require(script.Parent.Parent.Core.Net)
local Store = require(script.Parent.Parent.Core.Store)
local Images = require(script.Parent.Parent.Ui.Images)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)

local Versions = require(game:GetService("ReplicatedStorage").Shared.Versions) :: any

local WhatsNew = {}

function WhatsNew.latest(): string
	return Versions[1].version
end

-- The wide picture at the top. Until it is uploaded, one is drawn in its place.
local function banner(content: Frame)
	local id = (Images.sheets :: { [string]: string })["welcome"] or ""
	local art: GuiObject = Kit.new(if id == "" then "Frame" else "ImageLabel", {
		Name = "Banner",
		Size = UDim2.new(1, 0, 0, 96),
		Corner = 16,
		LayoutOrder = 1,
		Theme = { BackgroundColor3 = "accent" },
		Parent = content,
	})
	if id ~= "" then
		(art :: ImageLabel).Image = id
	else
		for i, line in { "Quick Play Games", "1v1 games. Start in seconds." } do
			Common.centered(line, if i == 1 then Theme.Size.Title else Theme.Size.Label, "onAccent", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 0, 0.5, if i == 1 then -10 else 18),
				Parent = art,
			})
		end
	end
	-- Four wide to one high, whatever the popup's width.
	local function shape()
		if art.AbsoluteSize.X > 0 then
			art.Size = UDim2.new(1, 0, 0, math.round(art.AbsoluteSize.X / 4))
		end
	end
	art:GetPropertyChangedSignal("AbsoluteSize"):Connect(shape)
	shape()
end

-- `welcome` when it opens by itself; from Settings it keeps the button's name.
function WhatsNew.open(welcome: boolean?)
	Common.popup("WhatsNewSheet", if welcome then "Welcome Back" else "What's New", function(content)
		banner(content)
		for i, entry in Versions do
			local block = Kit.new("Frame", {
				Name = "Version" .. entry.version,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Corner = 16,
				LayoutOrder = i + 1,
				Theme = { BackgroundColor3 = "well" },
				Parent = content,
			}, { Kit.stack("y", Theme.Gap.xs), Kit.pad(Theme.Gap.l, Theme.Gap.m) })
			Common.lines(entry.title, Theme.Size.Heading, nil, { LayoutOrder = 1, Parent = block })
			Common.lines(`Version {entry.version} · {entry.date}`, Theme.Size.Label, "quiet", {
				LayoutOrder = 2,
				Parent = block,
			})
			for n, note in entry.notes do
				Common.lines("• " .. note, Theme.Size.Label, nil, { LayoutOrder = 2 + n, Parent = block })
			end
		end
	end)
end

local function seen()
	local settings: any = Store.get("settings")
	local updated = table.clone(settings)
	updated.whatsNew = WhatsNew.latest()
	Store.set("settings", updated)
	task.spawn(Net.call, "Settings", { whatsNew = updated.whatsNew })
end

-- Called once the app has loaded. `free` says Home is showing with nothing over it
-- and nothing going on; until it does, this waits.
function WhatsNew.start(free: () -> boolean)
	local settings: any = Store.get("settings")
	local profile: any = Store.get("profile")
	if not settings or not profile or settings.whatsNew == WhatsNew.latest() then
		return
	end
	-- Someone new has nothing to catch up on.
	if profile.xp == 0 and profile.played == 0 and #profile.history == 0 then
		seen()
		return
	end
	task.spawn(function()
		repeat
			task.wait(1)
		until free()
		-- They may have opened it from Settings while we waited.
		if (Store.get("settings") :: any).whatsNew ~= WhatsNew.latest() then
			WhatsNew.open(true)
			seen()
		end
	end)
end

return WhatsNew
