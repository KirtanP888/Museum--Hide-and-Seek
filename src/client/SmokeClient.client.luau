--!strict
-- The picture of a thief's smoke cloud (tag "SmokeCloud"): a burst as it pops, and for a guard standing in it a screen
-- full of grey. SmokeService holds the matching rules on the server.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "SmokeFog"
gui.DisplayOrder = -1 -- under the rest of the HUD, over the world and its markers
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ResetOnSpawn = false
gui.Enabled = false

local fog = Instance.new("TextLabel")
fog.Size = UDim2.fromScale(1, 1)
fog.BackgroundColor3 = Color3.fromRGB(170, 172, 178)
fog.BackgroundTransparency = 0.03
fog.Text = "SMOKE! You can't see"
fog.TextColor3 = Color3.fromRGB(40, 42, 48)
fog.TextSize = 32
fog.Font = Enum.Font.GothamBold
fog.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local function inSmoke(): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (root and player.Team and player.Team.Name == "Guards") then
		return false
	end
	for _, cloud in CollectionService:GetTagged("SmokeCloud") do
		if cloud:IsA("BasePart") and (root.Position - cloud.Position).Magnitude <= cloud.Size.X / 2 then
			return true
		end
	end
	return false
end

-- The burst as a bomb pops. Particles emitted on the server don't reach clients, so each client does its own.
CollectionService:GetInstanceAddedSignal("SmokeCloud"):Connect(function(cloud)
	local puffs = cloud:WaitForChild("ParticleEmitter", 2)
	if puffs and puffs:IsA("ParticleEmitter") then
		puffs:Emit(40)
	end
end)

RunService.Heartbeat:Connect(function()
	gui.Enabled = inSmoke()
end)
