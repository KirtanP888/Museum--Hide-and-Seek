--!strict
-- Throws a physical coin the way the thief faces. It rings on every bounce, louder the harder it lands. Where it first
-- lands it flashes a gold ring and fools the guards' gear: the tablet and the marker treat it as a thief, PINGS times.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ThiefController = require(ReplicatedStorage.ThiefController)

local COOLDOWN = 10
local PINGS, PING_GAP = 3, 1.5 -- "thief" sightings where it lands, and the seconds between them
local LIFETIME = 8
local FORWARD_SPEED, UP_SPEED = 65, 50
local MIN_IMPACT = 4 -- studs per second; softer hits are silent
local LOUD_IMPACT = 50

local tool = script.Parent :: Tool
local handle = tool:WaitForChild("Handle") :: BasePart
local lastThrow = -COOLDOWN

-- A flat gold ring that spreads out, so the thief can see where the guards are being sent.
local function flare(position: Vector3)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.15, 2, 2)
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Color = Color3.fromRGB(255, 205, 70)
	ring.Material = Enum.Material.Neon
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Parent = workspace
	local grow = TweenInfo.new(PINGS * PING_GAP, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(ring, grow, { Size = Vector3.new(0.15, 18, 18), Transparency = 1 }):Play()
	Debris:AddItem(ring, PINGS * PING_GAP)
end

tool.Activated:Connect(function()
	local character = tool.Parent :: Model
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	-- A posing thief is anchored, and a statue doesn't throw coins.
	if not root or root.Anchored or os.clock() - lastThrow < COOLDOWN then
		return
	end
	lastThrow = os.clock()
	tool:SetAttribute("ReadyAt", workspace:GetServerTimeNow() + COOLDOWN) -- the thief HUD counts down to it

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
	ring.RollOffMaxDistance = 250
	ring.Parent = coin

	-- A bounce is read from the coin's own motion, not from Touched: the museum's parts have CanTouch off, so Touched
	-- never fires on them. Gravity only ever takes upward speed away, so a gain in it, or any change sideways, is a hit.
	local landed = false
	local before = coin.AssemblyLinearVelocity
	local listening: RBXScriptConnection
	listening = RunService.Heartbeat:Connect(function()
		if not coin.Parent then
			listening:Disconnect()
			return
		end
		local velocity = coin.AssemblyLinearVelocity
		local change = velocity - before
		local impact = before.Magnitude -- how fast it was going into the hit
		before = velocity
		if math.max(change.Y, (change * Vector3.new(1, 0, 1)).Magnitude) < MIN_IMPACT or impact < MIN_IMPACT then
			return
		end
		ring.Volume = math.clamp(impact / LOUD_IMPACT, 0.1, 1)
		ring:Play()
		if not landed then
			landed = true
			local at = coin.Position
			-- A fast coin is part way into the floor by the time its bounce is seen, which would hide the ring.
			local params = RaycastParams.new()
			params.FilterDescendantsInstances = { coin, character }
			local floor = workspace:Raycast(at + Vector3.yAxis * 3, Vector3.yAxis * -50, params)
			flare(if floor then floor.Position + Vector3.yAxis * 0.1 else at)
			local player = Players:GetPlayerFromCharacter(character)
			if player then
				ThiefController.Tell(player, "The guards think a thief is over there")
			end
			task.spawn(function()
				for _ = 1, PINGS do
					ThiefController.PingGuards(at, true)
					task.wait(PING_GAP)
				end
			end)
		end
	end)

	coin.Parent = workspace
	coin:SetNetworkOwner(nil)
	Debris:AddItem(coin, LIFETIME)
end)
