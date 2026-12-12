--!strict
-- One use. Puffs a cloud of smoke at the thief's feet that lasts SMOKE_TIME seconds. The cloud is a solid-looking ball the
-- guard's sight rays hit (it is in the default collision group and queryable, but nobody collides with it), so a thief
-- inside it can't be seen by a flashlight from outside. The pop is heard: it gives guards a noise marker, like a coin.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ThiefController = require(ReplicatedStorage.ThiefController)

local SMOKE_TIME = 6
local SMOKE_RADIUS = 6

local tool = script.Parent :: Tool
local used = false

tool.Activated:Connect(function()
	local character = tool.Parent :: Model
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	-- A posing thief is anchored, and a statue doesn't throw smoke bombs.
	if used or not root or root.Anchored then
		return
	end
	used = true

	local position = root.Position - Vector3.yAxis * 2 -- feet
	local smoke = Instance.new("Part")
	smoke.Name = "Smoke"
	smoke.Shape = Enum.PartType.Ball
	smoke.Size = Vector3.one * SMOKE_RADIUS * 2
	smoke.Position = position + Vector3.yAxis * (SMOKE_RADIUS - 1)
	smoke.Color = Color3.fromRGB(170, 172, 178)
	smoke.Material = Enum.Material.SmoothPlastic
	smoke.Transparency = 0.45
	smoke.Anchored = true
	smoke.CanCollide = false
	smoke.CanTouch = false
	smoke.CanQuery = true
	smoke.CastShadow = false
	smoke.Parent = workspace
	Debris:AddItem(smoke, SMOKE_TIME)

	ThiefController.PingGuards(position)
	tool:Destroy()
end)
