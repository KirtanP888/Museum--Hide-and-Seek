--!strict
-- When roles are picked, while everyone is still in the lobby, a big card says which one you got: the two names flick
-- past, then yours lands. It takes no input, and is gone before the cutscene.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local CONFIG = {
	SpinTime = 1.4, -- seconds the two names flick past
	SpinStep = 0.12, -- seconds each name shows
	HoldTime = 4.5, -- seconds the result stays; with SpinTime it must fit the 8 s of RoleSelection
	Roles = {
		Guards = {
			Name = "GUARD",
			Goal = "Find the thieves with your flashlight before they clean you out.",
			Color = Color3.fromRGB(255, 208, 108), -- brass
		},
		Thieves = {
			Name = "THIEF",
			Goal = "Steal the loot, pose as a statue, and get out.",
			Color = Color3.fromRGB(110, 190, 255), -- sapphire
		},
	},
}

local localPlayer = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "RoleReveal"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 50
gui.Enabled = false

local shade = Instance.new("Frame")
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.Parent = gui

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.45)
card.Size = UDim2.fromScale(0.8, 0.42)
card.BackgroundColor3 = Color3.fromRGB(15, 34, 52) -- the shop's sapphire felt
card.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(560, 280)
limit.Parent = card
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = card
local outline = Instance.new("UIStroke")
outline.Thickness = 3
outline.Parent = card
local scale = Instance.new("UIScale")
scale.Parent = card

local function createLabel(y: number, height: number, font: Enum.Font): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.05, y)
	label.Size = UDim2.fromScale(0.9, height)
	label.Font = font
	label.TextColor3 = Color3.fromRGB(255, 247, 224) -- cream
	label.TextScaled = true
	label.Parent = card
	return label
end
local heading = createLabel(0.08, 0.14, Enum.Font.GothamBold)
heading.Text = "YOUR ROLE IS..."
local roleName = createLabel(0.26, 0.42, Enum.Font.GothamBlack)
local goal = createLabel(0.74, 0.18, Enum.Font.GothamMedium)

local sound = Instance.new("Sound")
sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
sound.Parent = SoundService

local showing: thread? = nil

local function hide()
	if showing and coroutine.status(showing) == "suspended" then
		task.cancel(showing)
	end
	showing = nil
	gui.Enabled = false
end

local function paint(team: string)
	local role = CONFIG.Roles[team]
	roleName.Text = role.Name
	roleName.TextColor3 = role.Color
	outline.Color = role.Color
end

local function reveal(team: string)
	hide()
	goal.Text = ""
	heading.Text = "YOUR ROLE IS..."
	card.Rotation = 0
	scale.Scale = 0
	shade.BackgroundTransparency = 1
	gui.Enabled = true
	TweenService:Create(shade, TweenInfo.new(0.3), { BackgroundTransparency = 0.45 }):Play()
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	showing = task.spawn(function()
		for i = 1, math.floor(CONFIG.SpinTime / CONFIG.SpinStep) do
			paint(if i % 2 == 0 then "Guards" else "Thieves")
			sound.PlaybackSpeed = 0.8
			sound:Play()
			task.wait(CONFIG.SpinStep)
		end

		paint(team)
		heading.Text = "YOU ARE A"
		goal.Text = CONFIG.Roles[team].Goal
		sound.PlaybackSpeed = 1.3
		sound:Play()
		scale.Scale = 1.35
		card.Rotation = -5
		local land = TweenInfo.new(0.5, Enum.EasingStyle.Back)
		TweenService:Create(scale, land, { Scale = 1 }):Play()
		TweenService:Create(card, land, { Rotation = 0 }):Play()
		task.wait(CONFIG.HoldTime)

		local out = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		TweenService:Create(shade, out, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(scale, out, { Scale = 0 }):Play()
		task.wait(out.Time)
		gui.Enabled = false
	end)
end

local revealed = false

local function update()
	if workspace:GetAttribute("RoundState") ~= "RoleSelection" then
		revealed = false
		hide()
		return
	end
	local team = localPlayer.Team
	if not revealed and team and CONFIG.Roles[team.Name] then
		revealed = true
		reveal(team.Name)
	end
end

gui.Parent = localPlayer:WaitForChild("PlayerGui")
workspace:GetAttributeChangedSignal("RoundState"):Connect(update)
localPlayer:GetPropertyChangedSignal("Team"):Connect(update)
update()
