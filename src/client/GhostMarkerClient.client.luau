--!strict
-- Shows a living thief, through walls, where a caught teammate pinged (see GhostService). Only thieves are sent these.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local DURATION = 4

local player = Players.LocalPlayer

local ping = Instance.new("Sound")
ping.SoundId = "rbxasset://sounds/electronicpingshort.wav"
ping.Parent = SoundService

local live: { [Attachment]: TextLabel } = {}

local function clear()
	for spot in live do
		spot:Destroy()
	end
	table.clear(live)
end

ReplicatedStorage:WaitForChild("GhostPing").OnClientEvent:Connect(function(position: Vector3)
	if workspace:GetAttribute("RoundState") ~= "InGame" then
		return
	end
	local spot = Instance.new("Attachment")
	spot.WorldPosition = position
	spot.Parent = workspace.Terrain

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(84, 44)
	billboard.AlwaysOnTop = true
	billboard.Parent = spot

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(40, 120, 150)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.RobotoCondensed
	label.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label

	live[spot] = label
	TweenService:Create(
		label,
		TweenInfo.new(DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ BackgroundTransparency = 1, TextTransparency = 1 }
	):Play()
	ping:Play()
	Debris:AddItem(spot, DURATION)
end)

RunService.Heartbeat:Connect(function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for spot, label in live do
		if not spot.Parent then
			live[spot] = nil
		elseif root then
			label.Text = `GHOST {math.round((spot.WorldPosition - root.Position).Magnitude)}`
		else
			label.Text = "GHOST"
		end
	end
	if workspace:GetAttribute("RoundState") ~= "InGame" and next(live) then
		clear()
	end
end)

-- Cold air where a ghost caused mischief (see GhostService): a brief pale mist. Harmless and local to each screen.
ReplicatedStorage:WaitForChild("GhostMischief").OnClientEvent:Connect(function(position: Vector3, tint: Color3)
	if workspace:GetAttribute("RoundState") ~= "InGame" or typeof(position) ~= "Vector3" then
		return
	end
	local spot = Instance.new("Attachment")
	spot.WorldPosition = position
	spot.Parent = workspace.Terrain
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(if typeof(tint) == "Color3" then tint else Color3.fromRGB(190, 225, 245))
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.Size = NumberSequence.new(3, 8)
	mist.Lifetime = NumberRange.new(1.5, 2.5)
	mist.Speed = NumberRange.new(1, 3)
	mist.SpreadAngle = Vector2.new(180, 180)
	mist.Rate = 0
	mist.LightEmission = 0.3
	mist.Parent = spot
	mist:Emit(14)
	Debris:AddItem(spot, 3)
end)
