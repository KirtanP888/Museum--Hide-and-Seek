--!strict
-- Throws a noise canister the way the thief faces. It bounces, and pops with a bang once it has settled where it lies (or
-- after FUSE seconds at most). The pop is a noise, not a thief: guards are pinged there a few times, so they walk to it,
-- and the thief's blend is not touched.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ThiefController = require(ReplicatedStorage.ThiefController)

local COOLDOWN = 10
local PINGS, PING_GAP = 3, 1.5 -- noise sightings where it pops, and the seconds between them
local FUSE = 2.5 -- seconds at most before it pops, even if still rolling
local SETTLED_SPEED = 3 -- studs per second; slower than this counts as landed
local MIN_FLIGHT = 0.3 -- seconds before a canister can count as settled, so it is not judged at the throw
local LIFETIME = 8
local FORWARD_SPEED, UP_SPEED = 60, 40

local tool = script.Parent :: Tool
local handle = tool:WaitForChild("Handle") :: BasePart
local lastThrow = -COOLDOWN

local function pop(canister: BasePart, character: Model)
	local at = canister.Position
	local bang = Instance.new("Sound")
	bang.SoundId = "rbxasset://sounds/impact_explosion_03.mp3"
	bang.PlaybackSpeed = 2
	bang.Volume = 0.8
	bang.RollOffMaxDistance = 250
	bang.Parent = canister
	bang:Play()

	local player = Players:GetPlayerFromCharacter(character)
	if player then
		ThiefController.Tell(player, "Bang! The guards are drawn to the noise")
	end
	task.spawn(function()
		for _ = 1, PINGS do
			ThiefController.PingGuards(at)
			task.wait(PING_GAP)
		end
	end)
end

tool.Activated:Connect(function()
	local character = tool.Parent :: Model
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	-- A posing thief is anchored, and a statue doesn't throw canisters.
	if not root or root.Anchored or os.clock() - lastThrow < COOLDOWN then
		return
	end
	lastThrow = os.clock()
	tool:SetAttribute("ReadyAt", workspace:GetServerTimeNow() + COOLDOWN) -- the thief HUD counts down to it

	local canister = handle:Clone()
	canister.Name = "Canister"
	canister.CanCollide = true
	canister.CustomPhysicalProperties = PhysicalProperties.new(2, 0.3, 0.6)
	canister.CFrame = root.CFrame * CFrame.new(0, 1.5, -2.5)
	canister.AssemblyLinearVelocity = root.CFrame.LookVector * FORWARD_SPEED + Vector3.yAxis * UP_SPEED
	canister.AssemblyAngularVelocity = root.CFrame.RightVector * 20

	local started = os.clock()
	local popped = false
	local listening: RBXScriptConnection
	listening = RunService.Heartbeat:Connect(function()
		if popped or not canister.Parent then
			listening:Disconnect()
			return
		end
		local age = os.clock() - started
		local settled = age > MIN_FLIGHT and canister.AssemblyLinearVelocity.Magnitude < SETTLED_SPEED
		if settled or age > FUSE then
			popped = true
			listening:Disconnect()
			pop(canister, character)
		end
	end)

	canister.Parent = workspace
	canister:SetNetworkOwner(nil)
	Debris:AddItem(canister, LIFETIME)
end)
