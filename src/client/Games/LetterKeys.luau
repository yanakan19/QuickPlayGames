--!strict
-- The A to Z keyboard of Hangman and Word Chain, on screen and on a real one.
local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Theme = require(script.Parent.Parent.Ui.Theme)

local ROWS = { "qwertyuiop", "asdfghjkl", "zxcvbnm" }

local LetterKeys = {}

export type Board = {
	frame: Frame,
	keys: { [string]: TextButton },
	-- Lay the keys out in a space this wide, with rows this tall.
	layout: (width: number, keyHeight: number, rowGap: number) -> (),
}

function LetterKeys.new(parent: Instance, maid: Maid.Maid, press: (string) -> ()): Board
	local frame = Kit.group({ Name = "Keyboard", Parent = parent })
	local keys: { [string]: TextButton } = {}
	for _, row in ROWS do
		for letter in string.gmatch(row, ".") do
			local button = Kit.new("TextButton", {
				Name = "Key" .. string.upper(letter),
				Text = string.upper(letter),
				TextSize = 20,
				FontFace = Theme.Title,
				Corner = Theme.Corner.key,
				Theme = { BackgroundColor3 = "card", TextColor3 = "text" },
				Parent = frame,
			})
			Kit.key(button)
			Motion.press(button)
			keys[letter] = button
			maid:add(button.Activated:Connect(function()
				press(letter)
			end))
		end
	end
	Keys.bind(maid, Keys.letters(), function(code)
		press(string.lower(code.Name))
	end)
	local function layout(width: number, keyHeight: number, rowGap: number)
		local unit = (width - 4 * 9) / 10
		frame.Size = UDim2.fromOffset(width, keyHeight * 3 + rowGap * 2)
		for i, row in ROWS do
			local x = (width - unit * #row - 4 * (#row - 1)) / 2
			for letter in string.gmatch(row, ".") do
				local button = keys[letter]
				button.Position = UDim2.fromOffset(math.round(x), (i - 1) * (keyHeight + rowGap))
				button.Size = UDim2.fromOffset(math.floor(unit), keyHeight)
				x += unit + 4
			end
		end
	end
	return { frame = frame, keys = keys, layout = layout }
end

return LetterKeys
