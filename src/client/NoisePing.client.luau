--!strict
-- Marks for the guard, through walls, where a disguise broke, a coin landed or a motion sensor saw someone. A sensor's
-- mark carries its name and beeps twice.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local DURATION = 4

local ping = Instance.new("Sound")
ping.SoundId = "rbxasset://sounds/electronicpingshort.wav"
ping.Parent = SoundService

ReplicatedStorage:WaitForChild("NoisePing").OnClientEvent:Connect(function(position: Vector3, _, tag: string?)
	local spot = Instance.new("Attachment")
	spot.WorldPosition = position
	spot.Parent = workspace.Terrain

	local billboard = Instance.new("BillboardGui")
	billboard.Size = if tag then UDim2.fromOffset(120, 40) else UDim2.fromOffset(56, 56)
	billboard.AlwaysOnTop = true
	billboard.Parent = spot

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(170, 40, 35)
	label.BackgroundTransparency = 0.15
	label.Text = tag or "!"
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.RobotoCondensed
	label.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = label

	local fade = TweenInfo.new(DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(label, fade, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
	ping:Play()
	if tag then
		task.delay(0.2, function()
			ping:Play()
		end)
	end
	Debris:AddItem(spot, DURATION)
end)
