--!strict
-- The shop's museum look: green felt, aged brass, cream label cards and serif titles, and the small builders that use it.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

local Theme = {}

Theme.FELT = Color3.fromRGB(24, 44, 36)
Theme.FELT_DARK = Color3.fromRGB(16, 30, 25)
Theme.BRASS = Color3.fromRGB(181, 145, 82)
Theme.CREAM = Color3.fromRGB(234, 225, 203)
Theme.INK = Color3.fromRGB(40, 33, 27)
Theme.FADED = Color3.fromRGB(108, 98, 84)
Theme.OXBLOOD = Color3.fromRGB(112, 36, 40)
Theme.BOTTLE = Color3.fromRGB(46, 96, 70)
Theme.NAVY = Color3.fromRGB(44, 68, 104)
Theme.STONE = Color3.fromRGB(128, 122, 112)

Theme.TITLE = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
Theme.BODY = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.SemiBold)

local TOUCH = Vector2.new(64, 44) -- smallest a button gets, in pixels
local CORNER = UDim.new(0, 3)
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
