--!strict
-- Throws a physical coin the way the thief faces. It rings on every bounce, louder the harder it lands,
-- and where it first lands it gives the guard the same noise marker as a broken disguise.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ThiefController = require(ReplicatedStorage.ThiefController)

local COOLDOWN = 6
local LIFETIME = 8
local FORWARD_SPEED, UP_SPEED = 65, 50
local MIN_IMPACT = 4 -- studs per second; softer contacts are silent
local LOUD_IMPACT = 50

local tool = script.Parent :: Tool
local handle = tool:WaitForChild("Handle") :: BasePart
local lastThrow = -COOLDOWN

tool.Activated:Connect(function()
	local character = tool.Parent :: Model
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	-- A posing thief is anchored, and a statue doesn't throw coins.
	if not root or root.Anchored or os.clock() - lastThrow < COOLDOWN then
		return
	end
	lastThrow = os.clock()

	local coin = handle:Clone()
	coin.Name = "Coin"
	coin.CanCollide = true
	coin.CustomPhysicalProperties = PhysicalProperties.new(2, 0.3, 0.6)
	coin.CFrame = root.CFrame * CFrame.new(0, 1.5, -2.5) * CFrame.Angles(0, 0, math.pi / 2) -- flat, so it flips instead of rolling
	coin.AssemblyLinearVelocity = root.CFrame.LookVector * FORWARD_SPEED + Vector3.yAxis * UP_SPEED
	coin.AssemblyAngularVelocity = root.CFrame.RightVector * 30

	local ring = Instance.new("Sound")
	ring.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	ring.PlaybackSpeed = 1.6
	ring.RollOffMaxDistance = 120
	ring.Parent = coin

	local landed = false
	local speed = coin.AssemblyLinearVelocity.Magnitude -- by the time Touched fires, the bounce has slowed the coin
	coin.Touched:Connect(function(other)
		if other:IsDescendantOf(character) or not other.CanCollide then
			return
		end
		local impact = speed
		speed = coin.AssemblyLinearVelocity.Magnitude
		if impact < MIN_IMPACT then
			return
		end
		ring.Volume = math.clamp(impact / LOUD_IMPACT, 0.1, 1)
		ring:Play()
		if not landed then
			landed = true
			ThiefController.PingGuards(coin.Position)
		end
	end)

	coin.Parent = workspace
	coin:SetNetworkOwner(nil)
	Debris:AddItem(coin, LIFETIME)
end)
