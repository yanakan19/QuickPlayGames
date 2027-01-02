--!strict
-- The shared building blocks. Every screen and game view is made from these.
local Players = game:GetService("Players")

local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

local Kit = {}

export type Props = { [string]: any }

local DEFAULTS: { [string]: Props } = {
	Frame = { BorderSizePixel = 0 },
	CanvasGroup = { BorderSizePixel = 0 },
	ScrollingFrame = {
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	},
	TextLabel = { BorderSizePixel = 0, BackgroundTransparency = 1 },
	TextButton = { BorderSizePixel = 0, AutoButtonColor = false, Text = "" },
	TextBox = { BorderSizePixel = 0, ClearTextOnFocus = false, Text = "" },
	ImageLabel = { BorderSizePixel = 0, BackgroundTransparency = 1 },
	UIListLayout = { SortOrder = Enum.SortOrder.LayoutOrder },
	UIGridLayout = { SortOrder = Enum.SortOrder.LayoutOrder },
}

-- Kit.new("Frame", { Size = ..., Theme = { BackgroundColor3 = "card" }, Parent = x }, { children })
-- `Theme` binds colour tokens, `Corner` adds a UICorner (pixels, or 1 for a pill).
function Kit.new(class: string, props: Props?, children: { Instance }?): any
	local instance = Instance.new(class :: any) :: any
	for key, value in DEFAULTS[class] or {} do
		instance[key] = value
	end
	local parent: Instance? = nil
	for key, value in props or {} do
		if key == "Theme" then
			Theme.bind(instance, value)
		elseif key == "Corner" then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = if value == 1 then UDim.new(1, 0) else UDim.new(0, value)
			corner.Parent = instance
		elseif key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	instance.Parent = parent
	return instance
end

-- The dark line round a card or button.
function Kit.outline(object: GuiObject): UIStroke
	return Kit.new("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Thickness = Theme.Outline,
		Theme = { Color = "edge" },
		Parent = object,
	})
end

-- A key or tile in a game: a light outline. It is returned, for games that
-- colour it to mark a choice.
function Kit.key(object: GuiObject): UIStroke
	local stroke = Kit.outline(object)
	stroke.Thickness = 2
	-- a solid key: light from above and a darker lip along the foot
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.82, Color3.fromRGB(238, 236, 242)),
		ColorSequenceKeypoint.new(0.84, Color3.fromRGB(190, 184, 206)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 184, 206)),
	})
	shade.Parent = object
	return stroke
end

-- An invisible frame, for grouping.
function Kit.group(props: Props?, children: { Instance }?): Frame
	local all: Props = { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }
	for key, value in props or {} do
		all[key] = value
	end
	return Kit.new("Frame", all, children)
end

function Kit.stack(
	direction: "x" | "y",
	gap: number,
	align: Enum.HorizontalAlignment?,
	valign: Enum.VerticalAlignment?
): UIListLayout
	return Kit.new("UIListLayout", {
		FillDirection = if direction == "x"
			then Enum.FillDirection.Horizontal
			else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap),
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		VerticalAlignment = valign
			or (if direction == "x" then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top),
	})
end

function Kit.pad(x: number, y: number?): UIPadding
	return Kit.new("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y or x),
		PaddingBottom = UDim.new(0, y or x),
	})
end

function Kit.square(): UIAspectRatioConstraint
	return Kit.new("UIAspectRatioConstraint", { AspectRatio = 1 })
end

-- Text sizes are Theme.Size. Heading and larger use the title font.
function Kit.text(text: string, size: number, props: Props?): TextLabel
	local all: Props = {
		Text = text,
		TextSize = size,
		FontFace = if size >= Theme.Size.Heading then Theme.Title else Theme.Medium,
		Size = UDim2.new(1, 0, 0, math.ceil(size * 1.3)),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Theme = { TextColor3 = "text" },
	}
	for key, value in props or {} do
		all[key] = value
	end
	return Kit.new("TextLabel", all)
end

export type ButtonKind = "main" | "primary" | "brand" | "plain" | "soft" | "text"

local FACES: { [string]: { [string]: any } } = {
	main = { BackgroundColor3 = "accent", TextColor3 = "onAccent" },
	brand = { BackgroundColor3 = "brand", TextColor3 = "onBrand" },
	plain = { BackgroundColor3 = "card", TextColor3 = "text" },
	text = { TextColor3 = "quiet" },
}
FACES.primary = FACES.main
FACES.soft = FACES.plain

-- "main" (yellow, one per screen), "brand" (purple), "plain" (card coloured) and
-- "text" (words only). "primary" and "soft" are the old names of main and plain.
function Kit.button(text: string, kind: ButtonKind, onClick: () -> (), props: Props?): TextButton
	local all: Props = {
		Text = text,
		TextSize = if kind == "text" then Theme.Size.Body else Theme.Size.Heading,
		FontFace = Theme.Title,
		Size = UDim2.new(1, 0, 0, 52),
		Corner = Theme.Corner.button,
		Theme = FACES[kind],
	}
	if kind == "text" then
		all.BackgroundTransparency = 1
	end
	for key, value in props or {} do
		all[key] = value
	end
	local button = Kit.new("TextButton", all)
	Motion.press(button)
	if kind ~= "text" then
		Kit.outline(button)
	end
	button.Activated:Connect(onClick)
	return button
end

export type Progress = { frame: Frame, bar: Frame, set: (fraction: number, seconds: number?) -> () }

-- A track that fills from the left.
function Kit.progress(token: Theme.Token, props: Props?): Progress
	local all: Props = {
		Size = UDim2.new(1, 0, 0, 12),
		Corner = 1,
		Theme = { BackgroundColor3 = "well" },
	}
	for key, value in props or {} do
		all[key] = value
	end
	local frame = Kit.new("Frame", all)
	local bar = Kit.new("Frame", { Corner = 1, Theme = { BackgroundColor3 = token }, Parent = frame })
	local function set(fraction: number, seconds: number?)
		local size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
		bar.Visible = fraction > 0
		if seconds then
			Motion.to(bar, seconds, { Size = size })
		else
			bar.Size = size
		end
	end
	set(0)
	return { frame = frame, bar = bar, set = set }
end

-- The CPU's face: a friendly robot in the opponent's colour, drawn from frames.
function Kit.robot(size: number, props: Props?): Frame
	local all: Props = {
		Name = "Robot",
		Size = UDim2.fromOffset(size, size),
		Corner = 1,
		Theme = { BackgroundColor3 = "opp" },
	}
	for key, value in props or {} do
		all[key] = value
	end
	local disc = Kit.new("Frame", all)
	-- A part of the face, in shares of the disc.
	local function part(x: number, y: number, w: number, h: number, token: Theme.Token, round: number)
		Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromOffset(math.max(2, math.round(w * size)), math.max(2, math.round(h * size))),
			Corner = if round >= 1 then 1 else math.round(round * size),
			ZIndex = disc.ZIndex,
			Theme = { BackgroundColor3 = token },
			Parent = disc,
		})
	end
	part(0.5, 0.22, 0.06, 0.14, "onClose", 0) -- aerial
	part(0.5, 0.15, 0.13, 0.13, "onClose", 1)
	part(0.17, 0.57, 0.1, 0.2, "onClose", 0.04) -- ears
	part(0.83, 0.57, 0.1, 0.2, "onClose", 0.04)
	part(0.5, 0.57, 0.6, 0.48, "onClose", 0.14) -- head
	part(0.37, 0.51, 0.13, 0.13, "opp", 1) -- eyes
	part(0.63, 0.51, 0.13, 0.13, "opp", 1)
	part(0.5, 0.69, 0.27, 0.07, "opp", 1) -- smile
	return disc
end

-- Round headshot. CPU players (userId 0) get the robot.
function Kit.avatar(userId: number, size: number, props: Props?): Frame
	local all: Props = {
		Size = UDim2.fromOffset(size, size),
		Corner = 1,
		ClipsDescendants = true,
		Theme = { BackgroundColor3 = "well" },
	}
	for key, value in props or {} do
		all[key] = value
	end
	if userId <= 0 then
		all.Theme, all.ClipsDescendants = nil, nil
		all.Corner = nil
		local robot = Kit.robot(size, { Corner = 1, Position = all.Position, AnchorPoint = all.AnchorPoint })
		robot.LayoutOrder = all.LayoutOrder or 0
		robot.Parent = all.Parent
		return robot
	end
	local frame = Kit.new("Frame", all)
	local image = Kit.new("ImageLabel", { Size = UDim2.fromScale(1, 1), Corner = 1, Parent = frame })
	task.spawn(function()
		local ok, url = pcall(function()
			return Players:GetUserThumbnailAsync(
				userId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size100x100
			)
		end)
		if ok and image.Parent then
			image.Image = url
		end
	end)
	return frame
end

return Kit
