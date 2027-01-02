--!strict
-- Emoji Riddles: Flags' screen with the emojis large on a card.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FlagsView = require(script.Parent.FlagsView)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.EmojiRiddles.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local View = {}

local function show(cloth: GuiObject, state: any): (GuiObject, number)
	local root = Kit.group({ Name = "Question", Parent = cloth })
	-- Inset so that the edge is not clipped away by the cloth.
	local card = Kit.new("Frame", {
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(1, -4, 1, -4),
		Corner = Theme.Corner.card,
		Theme = { BackgroundColor3 = "card" },
		Parent = root,
	})
	Kit.new("UIStroke", { Thickness = 1.5, Theme = { Color = "edge" }, Parent = card })
	Kit.text("What do these mean?", Theme.Size.Body, {
		Name = "Prompt",
		Position = UDim2.fromOffset(8, 6),
		Size = UDim2.new(1, -16, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Center,
		Theme = { TextColor3 = "quiet" },
		Parent = card,
	})
	local emojis = Kit.text(state.emojis, 32, {
		Name = "Emojis",
		Position = UDim2.fromOffset(4, 28),
		Size = UDim2.new(1, -8, 1, -32),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
		Parent = card,
	})
	-- As large as the card allows, for however many there are.
	local count = utf8.len(state.emojis) or 5
	local function fit()
		local size = emojis.AbsoluteSize
		if size.X > 0 then
			emojis.TextSize = math.clamp(math.floor(math.min(size.X / (count * 1.35), size.Y * 0.8)), 20, 80)
		end
	end
	emojis:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return root, 1.9
end

-- A long word would break in two on a small phone's answer button.
local function answerSize(answer: string): number
	for word in string.gmatch(answer, "%S+") do
		if #word >= 10 then
			return Theme.Size.Label
		end
	end
	return if #answer >= 18 then Theme.Size.Label else 17 -- as on the other quizzes
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	return FlagsView.mount(ctx, {
		name = "EmojiRiddles",
		noun = "Riddle",
		flag = false,
		named = false,
		show = show,
		answerSize = answerSize,
		ask = Rules.ASK,
	})
end

return View
