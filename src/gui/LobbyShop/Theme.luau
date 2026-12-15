--!strict
-- The shop's look, after Kirtan's reference recording: a bright blue window, saturated cards with white borders,
-- glossy buttons with dark outlines and ribbon headings (T177). The small builders that use it live here too.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

local Theme = {}

-- The names are the old museum ones (other files use them); the colours are the new bright set.
Theme.FELT = Color3.fromRGB(30, 104, 214) -- the window body and the daily tiles
Theme.FELT_DARK = Color3.fromRGB(17, 58, 140) -- ribbons, tabs and rows
Theme.BRASS = Color3.fromRGB(255, 206, 58) -- gold: numbers, the picked tab
Theme.CREAM = Color3.fromRGB(255, 255, 255) -- text on the blue
Theme.INK = Color3.fromRGB(12, 32, 72)
Theme.FADED = Color3.fromRGB(60, 80, 130)
Theme.OXBLOOD = Color3.fromRGB(236, 64, 108) -- a Gem purchase
Theme.BOTTLE = Color3.fromRGB(70, 200, 72) -- the big green action
Theme.NAVY = Color3.fromRGB(52, 132, 250) -- Robux and Equip
Theme.STONE = Color3.fromRGB(104, 122, 160) -- locked or only a label
Theme.OUTLINE = Color3.fromRGB(8, 24, 56) -- the dark line round buttons and text

Theme.TITLE = Font.fromEnum(Enum.Font.GothamBlack)
Theme.BODY = Font.fromEnum(Enum.Font.GothamBold)

-- Card colours, one after the other: pink, cyan, orange, purple
Theme.CARDS = {
	Color3.fromRGB(236, 84, 170),
	Color3.fromRGB(52, 190, 232),
	Color3.fromRGB(255, 154, 40),
	Color3.fromRGB(156, 96, 240),
}

local TOUCH = Vector2.new(64, 44) -- smallest a button gets, in pixels
local CORNER = UDim.new(0, 10)
local HOVER = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function round(parent: Instance, radius: UDim?)
	Ui.create("UICorner", { CornerRadius = radius or CORNER, Parent = parent })
end

-- A white border round a window, card or row
function Theme.rule(parent: Instance, thickness: number)
	Ui.create("UIStroke", {
		Color = Color3.new(1, 1, 1),
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

-- Text with an optional dark outline (`Stroke` is the thickness; it is not a TextLabel property).
function Theme.text(parent: Instance, properties: { [string]: any }): TextLabel
	local maxSize = properties.MaxTextSize or 20 -- not a TextLabel property: it goes on the constraint
	properties.MaxTextSize = nil
	local stroke = properties.Stroke
	properties.Stroke = nil
	properties.Parent = parent
	properties.BackgroundTransparency = if properties.BackgroundTransparency == nil then 1 else properties.BackgroundTransparency
	properties.FontFace = properties.FontFace or Theme.BODY
	properties.TextColor3 = properties.TextColor3 or Theme.CREAM
	properties.TextScaled = true
	local label = Ui.create("TextLabel", properties)
	Ui.create("UITextSizeConstraint", { MinTextSize = 8, MaxTextSize = maxSize, Parent = label })
	if stroke then
		Ui.create("UIStroke", {
			Color = Theme.OUTLINE,
			Thickness = stroke,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
			Parent = label,
		})
	end
	return label
end

-- A glossy rounded button: dark outline, light top, outlined white label.
function Theme.button(parent: Instance, label: string, color: Color3): TextButton
	local result = Ui.create("TextButton", {
		Text = label,
		FontFace = Theme.TITLE,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Parent = parent,
	})
	round(result)
	Ui.create("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 196, 196)),
		Rotation = 90,
		Parent = result,
	})
	Ui.create("UIStroke", {
		Color = Theme.OUTLINE,
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = result,
	})
	Ui.create("UIStroke", {
		Color = Theme.OUTLINE,
		Thickness = 1.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Parent = result,
	})
	Ui.create("UISizeConstraint", { MinSize = TOUCH, Parent = result })
	Ui.create("UITextSizeConstraint", { MinTextSize = 8, MaxTextSize = 20, Parent = result })
	Ui.create("UIPadding", {
		PaddingLeft = UDim.new(0.05, 0),
		PaddingRight = UDim.new(0.05, 0),
		PaddingTop = UDim.new(0.12, 0),
		PaddingBottom = UDim.new(0.12, 0),
		Parent = result,
	})
	return result
end

-- A dark-blue ribbon with a white outline: the section headings. `width` is in pixels.
function Theme.ribbon(parent: Instance, text: string, order: number, width: number): Frame
	local holder = Ui.create("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	local band = Ui.create("Frame", {
		Size = UDim2.new(0, width, 1, 0),
		BackgroundColor3 = Theme.FELT_DARK,
		BorderSizePixel = 0,
		Parent = holder,
	})
	round(band, UDim.new(0, 6))
	Theme.rule(band, 2)
	Ui.create("UISizeConstraint", { MaxSize = Vector2.new(10000, 32), Parent = band })
	Theme.text(band, {
		Position = UDim2.fromOffset(10, 3),
		Size = UDim2.new(1, -20, 1, -6),
		Text = text,
		FontFace = Theme.TITLE,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 20,
		Stroke = 1.5,
	})
	return holder
end

-- A saturated card filling `cell`, coloured by `index` (or `tint`), with a white border. It lifts and tips a little under
-- the mouse, a finger or gamepad focus.
function Theme.card(cell: GuiObject, index: number?, tint: Color3?): Frame
	local card = Ui.create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = tint or Theme.CARDS[((index or 1) - 1) % #Theme.CARDS + 1],
		BorderSizePixel = 0,
		Active = true,
		Parent = cell,
	})
	round(card, UDim.new(0, 12))
	Ui.create("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 205, 205)),
		Rotation = 90,
		Parent = card,
	})
	Theme.rule(card, 3)
	local shadow = Ui.create("Frame", {
		Position = UDim2.fromOffset(3, 5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		ZIndex = 0,
		Parent = cell,
	})
	round(shadow, UDim.new(0, 12))
	local function lift(up: boolean)
		local goal = { Position = UDim2.fromOffset(0, if up then -4 else 0), Rotation = if up then -0.8 else 0 }
		TweenService:Create(card, HOVER, goal):Play()
	end
	card.MouseEnter:Connect(function()
		lift(true)
	end)
	card.MouseLeave:Connect(function()
		lift(false)
	end)
	card.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			lift(true)
		end
	end)
	card.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			lift(false)
		end
	end)
	card.DescendantAdded:Connect(function(child)
		if child:IsA("GuiButton") then
			child.SelectionGained:Connect(function()
				lift(true)
			end)
			child.SelectionLost:Connect(function()
				lift(false)
			end)
		end
	end)
	return card
end

return Theme
