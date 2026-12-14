--!strict
-- A thief in a figure's place sees a ring round their feet: the green arc is the way the figure faces, the brass marker
-- the way they face. Turning the marker into the arc locks them in (see ThiefController). Only this client draws it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Keys = require(ReplicatedStorage:WaitForChild("Keys"))
local ThiefController = require(ReplicatedStorage:WaitForChild("ThiefController"))

local RADIUS = 2.6 -- studs from the thief's middle to the ring
local SEGMENTS = 60
local STONE = Color3.fromRGB(150, 146, 136)
local GREEN = Color3.fromRGB(86, 176, 104)
local BRASS = Color3.fromRGB(212, 166, 76)

-- Keep the bottom of the ring above the stamina dial. Only own the offset while framing a takeover.
local framed: Humanoid? = nil
local originalOffset = Vector3.zero
local drop = 0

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

RunService.PreRender:Connect(function(dt)
	local facing = player:GetAttribute("BlendFacing")
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	local visible = typeof(facing) == "Vector3" and root ~= nil and workspace:GetAttribute("RoundState") == "InGame"
	if framed and framed ~= humanoid then
		framed.CameraOffset = originalOffset
		framed = nil
		drop = 0
	end
	if visible and humanoid and not framed then
		framed = humanoid
		originalOffset = humanoid.CameraOffset
	end
	if framed then
		local target = if not visible then 0 elseif Keys.Device() == "Touch" then 2 else 1.5
		local alpha = if player:GetAttribute("ReducedMotion") then 1 else 1 - math.exp(-14 * dt)
		drop += (target - drop) * alpha
		if math.abs(target - drop) < 0.01 then
			drop = target
		end
		framed.CameraOffset = originalOffset - Vector3.yAxis * drop
		if not visible and drop == 0 then
			framed = nil
		end
	end
	if not visible or not (humanoid and root) then
		ring.Parent = nil
		return
	end
	local feet = root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight
	local centre = Vector3.new(root.Position.X, feet + 0.08, root.Position.Z)
	local flat = Vector3.new(facing.X, 0, facing.Z)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	ring:PivotTo(CFrame.lookAlong(centre, flat.Unit))
	marker.CFrame = CFrame.lookAlong(centre + look.Unit * RADIUS + Vector3.yAxis * 0.1, look.Unit)
	marker.Color = if player:GetAttribute("BlendLocked") then Color3.new(1, 1, 1) else BRASS
	ring.Parent = workspace.CurrentCamera
end)
