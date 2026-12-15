--!strict
-- The shop's museum look: sapphire, brass and cream labels, and the small builders that use it.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

local Theme = {}

Theme.FELT = Color3.fromRGB(15, 34, 52)
Theme.FELT_DARK = Color3.fromRGB(24, 52, 79)
Theme.BRASS = Color3.fromRGB(255, 208, 108)
Theme.CREAM = Color3.fromRGB(255, 247, 224)
Theme.INK = Color3.fromRGB(17, 36, 54)
Theme.FADED = Color3.fromRGB(66, 79, 96)
Theme.OXBLOOD = Color3.fromRGB(158, 48, 70)
Theme.BOTTLE = Color3.fromRGB(12, 123, 95)
Theme.NAVY = Color3.fromRGB(36, 81, 151)
Theme.STONE = Color3.fromRGB(73, 93, 114)

Theme.TITLE = Font.fromEnum(Enum.Font.GothamBold)
Theme.BODY = Font.fromEnum(Enum.Font.GothamMedium)

local TOUCH = Vector2.new(64, 44) -- smallest a button gets, in pixels
local CORNER = UDim.new(0, 8)
local HOVER = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function round(parent: Instance)
	Ui.create("UICorner", { CornerRadius = CORNER, Parent = parent })
end

function Theme.rule(parent: Instance, thickness: number)
	Ui.create("UIStroke", {
		Color = Theme.BRASS,
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

function Theme.text(parent: Instance, properties: { [string]: any }): TextLabel
	local maxSize = properties.MaxTextSize or 20 -- not a TextLabel property: it goes on the constraint
	properties.MaxTextSize = nil
	properties.Parent = parent
	properties.BackgroundTransparency = 1
	properties.FontFace = properties.FontFace or Theme.BODY
	properties.TextColor3 = properties.TextColor3 or Theme.CREAM
	properties.TextScaled = true
	local label = Ui.create("TextLabel", properties)
	Ui.create("UITextSizeConstraint", { MinTextSize = 8, MaxTextSize = maxSize, Parent = label })
	return label
end

function Theme.button(parent: Instance, label: string, color: Color3): TextButton
	local result = Ui.create("TextButton", {
		Text = label,
		FontFace = Theme.BODY,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Parent = parent,
	})
	round(result)
	Theme.rule(result, 1)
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

-- A cream label card filling `cell`. It lifts and tips a little under the mouse, a finger or gamepad focus.
function Theme.card(cell: GuiObject): Frame
	local card = Ui.create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.CREAM,
		BorderSizePixel = 0,
		Active = true,
		Parent = cell,
	})
	round(card)
	Ui.create("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(246, 232, 204)),
		Rotation = 90,
		Parent = card,
	})
	Theme.rule(card, 2)
	local shadow = Ui.create("Frame", {
		Position = UDim2.fromOffset(3, 4),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		ZIndex = 0,
		Parent = cell,
	})
	round(shadow)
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
