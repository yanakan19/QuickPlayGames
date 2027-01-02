--!strict
-- The first moment: the game's own picture, then the app. Offers a retry if the server does not answer.
local Common = require(script.Parent.Common)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Theme = require(script.Parent.Parent.Ui.Theme)

local Boot = {}

export type Boot = { fail: (message: string, retry: () -> ()) -> (), done: () -> () }

local ART = 264 -- the square picture
local TILE = 60
local FACE = 112
local TALL = 456 -- everything, down to the retry button

local function dot(parent: Instance, x: number, y: number, w: number, h: number, token: Theme.Token): Frame
	return Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Corner = 1,
		Theme = { BackgroundColor3 = token },
		Parent = parent,
	})
end

-- One of the two players, as on the game's icon: you look keen, they look worried.
local function face(parent: Instance, x: number, token: Theme.Token, side: number)
	local head = dot(parent, x, ART // 2, FACE, FACE, token)
	head.ZIndex = 2
	Kit.outline(head)
	local shine = dot(head, 30, 22, 26, 16, "onBrand")
	shine.BackgroundTransparency = 0.35
	shine.Rotation = -32
	local middle = FACE // 2
	for _, eye in { -1, 1 } do
		local white = dot(head, middle + eye * 22, 52, 26, 30, "onBrand")
		Kit.outline(white)
		dot(white, 13 + side * 4, 17, 14, 14, "edge")
		local brow = dot(head, middle + eye * 23, 30, 30, 6, "edge")
		brow.Rotation = -eye * side * 24
	end
	-- A grin: the lower half of a disc, with its teeth.
	local mouth = Kit.group({
		Position = UDim2.fromOffset(middle - 24, 76),
		Size = UDim2.fromOffset(48, 20),
		ClipsDescendants = true,
		Parent = head,
	})
	dot(mouth, 24, 0, 48, 40, "edge")
	dot(mouth, 24, 0, 36, 28, "onBrand")
end

-- Drawn here from the game icons, so it needs no picture of its own.
local function art(parent: Instance)
	local square = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(ART, ART),
		Corner = 48,
		Theme = { BackgroundColor3 = "brand" },
		Parent = parent,
	})
	Kit.outline(square)
	for i, id in { "Chess", "Pool", "CupPong", "StackUp", "TicTacToe", "FourInARow" } do
		local column, row = (i - 1) % 3, (i - 1) // 3
		Icons.draw(id, TILE, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(52 + column * 80, if row == 0 then 44 else ART - 44),
			Rotation = (column - 1) * (if row == 0 then 8 else -8),
			Parent = square,
		})
	end
	face(square, ART // 2 - 58, "you", 1)
	face(square, ART // 2 + 58, "opp", -1)
	Motion.pop(square, 0.85, 0.35)
end

function Boot.open(layer: Instance): Boot
	-- Most players have the light theme, which is the default setting. Starting on it
	-- means no change of colour when their settings arrive with the first reply.
	Theme.set("light")
	local maid = Maid.new()
	local root = maid:add(Kit.new("TextButton", {
		Name = "Boot",
		Selectable = false,
		Position = UDim2.fromOffset(-200, -200),
		Size = UDim2.new(1, 400, 1, 400),
		Theme = { BackgroundColor3 = "bg" },
		Parent = layer,
	}))
	local middle = Kit.group({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, TALL),
		Parent = root,
	})
	-- A phone on its side is shorter than all this.
	local scale = Kit.new("UIScale", { Parent = middle })
	local function fit()
		local tall = root.AbsoluteSize.Y - 400
		if tall > 0 then
			scale.Scale = math.min(1, tall / TALL)
		end
	end
	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	fit()
	art(middle)
	Common.centered("Quick Play Games", 28, nil, { Position = UDim2.fromOffset(0, 280), Parent = middle })
	Common.centered(
		"1v1 games. Start in seconds.",
		16,
		"quiet",
		{ Position = UDim2.fromOffset(0, 320), Parent = middle }
	)
	local bar = Kit.progress(
		"accent",
		{ Position = UDim2.fromOffset(30, 356), Size = UDim2.fromOffset(240, 16), Parent = middle }
	)
	bar.set(0.1)
	bar.set(0.9, 4)
	local note =
		Common.centered("Loading", 12, "quiet", { Position = UDim2.fromOffset(0, 380), Parent = middle })
	local button: TextButton? = nil

	return {
		fail = function(message: string, retry: () -> ())
			note.Text = message
			bar.frame.Visible = false
			button = Common.button("Try again", "primary", function()
				if button then
					button:Destroy()
					button = nil
				end
				note.Text = "Loading"
				bar.frame.Visible = true
				retry()
			end, { Position = UDim2.fromOffset(40, 404), Size = UDim2.fromOffset(220, 52), Parent = middle })
		end,
		done = function()
			root.Interactable = false
			root.Active = false
			middle.Visible = false
			Motion.to(root, 0.25, { BackgroundTransparency = 1 })
			task.delay(0.27, function()
				maid:clean()
			end)
		end,
	}
end

return Boot
