--!strict
-- A thief in a figure's place sees a ring round their feet: the green arc is the way the figure faces, the brass marker
-- the way they face. Turning the marker into the arc locks them in (see ThiefController). Only this client draws it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Keys = require(ReplicatedStorage:WaitForChild("Keys"))
local SoundBank = require(ReplicatedStorage:WaitForChild("SoundBank"))
local ThiefController = require(ReplicatedStorage:WaitForChild("ThiefController"))

local RADIUS = 2.6 -- studs from the thief's middle to the ring
local SEGMENTS = 60
local STONE = Color3.fromRGB(150, 146, 136)
local GREEN = Color3.fromRGB(86, 176, 104)
local BRASS = Color3.fromRGB(212, 166, 76)

-- On a phone the stamina dial sits over the thief's feet, so the camera looks a little lower while the ring is up
local TOUCH_DROP = Vector3.new(0, -2, 0)

local player = Players.LocalPlayer

local function piece(size: Vector3, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = size
	part.Parent = parent
	return part
end

-- Built once round the origin, with the green arc towards -Z (a CFrame's look direction).
local ring = Instance.new("Model")
ring.Name = "TakeoverRing"
local length = 2 * math.pi * RADIUS / SEGMENTS
for i = 1, SEGMENTS do
	local degrees = (i - 0.5) * 360 / SEGMENTS
	local green = math.min(degrees, 360 - degrees) <= ThiefController.ALIGN_TOLERANCE
	local segment = piece(
		Vector3.new(length + 0.02, if green then 0.14 else 0.08, if green then 0.6 else 0.3),
		if green then GREEN else STONE,
		ring
	)
	segment.CFrame = CFrame.Angles(0, math.rad(degrees), 0) * CFrame.new(0, 0, -RADIUS)
end
ring.WorldPivot = CFrame.identity
local marker = piece(Vector3.new(0.3, 0.2, 1.1), BRASS, ring)

RunService.PreRender:Connect(function()
	local facing = player:GetAttribute("BlendFacing")
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if typeof(facing) ~= "Vector3" or not (humanoid and root) or workspace:GetAttribute("RoundState") == "PostGame" then
		ring.Parent = nil
		if humanoid then
			humanoid.CameraOffset = Vector3.zero
		end
		return
	end
	humanoid.CameraOffset = if Keys.Device() == "Touch" then TOUCH_DROP else Vector3.zero
	local feet = root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight
	local centre = Vector3.new(root.Position.X, feet + 0.08, root.Position.Z)
	local flat = Vector3.new(facing.X, 0, facing.Z)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	ring:PivotTo(CFrame.lookAlong(centre, flat.Unit))
	marker.CFrame = CFrame.lookAlong(centre + look.Unit * RADIUS + Vector3.yAxis * 0.1, look.Unit)
	marker.Color = if player:GetAttribute("BlendLocked") then Color3.new(1, 1, 1) else BRASS
	ring.Parent = workspace.CurrentCamera
end)

player:GetAttributeChangedSignal("BlendLocked"):Connect(function()
	if player:GetAttribute("BlendLocked") then
		SoundBank.PlayOnce("FlashlightClick", SoundService)
	end
end)
