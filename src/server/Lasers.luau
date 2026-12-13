--!strict
-- Laser tripwires: a thin red beam at shin height across a few doorways (DOORWAYS). A thief who walks through one during
-- a round sends the guards the tablet's alert, as a Motion Sensor does. The beam is always in sight, can be jumped, and
-- every room behind one has another way in. The server alone decides; the parts are only the picture.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Teams = game:GetService("Teams")

local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local ThiefController = require(ReplicatedStorage.ThiefController)
local LaserCross = require(ServerScriptService.LaserCross)

local HEIGHT = 1.5 -- studs above the floor; a jump reaches 7
local ALERT_COOLDOWN = 5 -- seconds before the same beam alerts again
local CHECK_INTERVAL = 0.1

-- At: the middle of a doorway in MuseumPlan.Doorways (museum coordinates); Along: the way its wall runs.
local DOORWAYS = {
	{ At = Vector3.new(-94, 0, -44), Along = Vector3.xAxis, Width = 12 }, -- Marble Court to the Curiosity Cabinet
	{ At = Vector3.new(94, 0, 44), Along = Vector3.xAxis, Width = 12 }, -- Hall of Giants to the Gem Cabinet
	{ At = Vector3.new(101, 0, -84), Along = Vector3.xAxis, Width = 12 }, -- Reading Room to the Keeper's Study
	{ At = Vector3.new(-129, 0, 70.5), Along = Vector3.zAxis, Width = 12 }, -- Old Masters to the Portrait Gallery
}

local Lasers = {}

type Laser = { frame: CFrame, half: number, lastAlert: number }

local lasers: { Laser } = {}
local last: { [Model]: { LaserCross.Point } } = {} -- where each thief was at the last check, per laser

local function part(name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material)
	local made = Instance.new("Part")
	made.Name = name
	made.Size = size
	made.CFrame = cframe
	made.Color = color
	made.Material = material
	made.Anchored = true
	made.CanCollide = false
	made.CanQuery = false
	made.CanTouch = false
	made.CastShadow = false
	made.Parent = workspace
end

local function add(spec: { At: Vector3, Along: Vector3, Width: number })
	-- X runs along the wall, Z through the doorway.
	local frame = CFrame.fromMatrix(MuseumPlan.Origin:PointToWorldSpace(spec.At), spec.Along, Vector3.yAxis)
	local half = spec.Width / 2
	part(
		"Laser",
		Vector3.new(spec.Width, 0.12, 0.12),
		frame * CFrame.new(0, HEIGHT, 0),
		Color3.fromRGB(255, 30, 30),
		Enum.Material.Neon
	)
	for _, side in { -1, 1 } do
		part(
			"LaserPost",
			Vector3.new(0.4, HEIGHT + 0.4, 0.6),
			frame * CFrame.new(side * (half - 0.2), (HEIGHT + 0.4) / 2, 0),
			Color3.fromRGB(45, 47, 52),
			Enum.Material.Metal
		)
	end
	table.insert(lasers, { frame = frame, half = half, lastAlert = -ALERT_COOLDOWN })
end

local function check()
	if workspace:GetAttribute("RoundState") ~= "InGame" then
		table.clear(last)
		return
	end
	local now = os.clock()
	local seen = {}
	for _, thief in Teams.Thieves:GetPlayers() do
		local character = thief.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not (character and root and humanoid) or humanoid.Health <= 0 then
			continue
		end
		local feet = root.Position - Vector3.yAxis * (root.Size.Y / 2 + humanoid.HipHeight)
		local previous = last[character]
		local points = {}
		for i, laser in lasers do
			local at = laser.frame:PointToObjectSpace(feet)
			points[i] = { across = at.Z, along = at.X, feet = at.Y }
			if
				previous
				and now - laser.lastAlert >= ALERT_COOLDOWN
				and LaserCross.crossed(previous[i], points[i], laser.half, HEIGHT)
			then
				laser.lastAlert = now
				ThiefController.PingGuards(root.Position, true)
			end
		end
		seen[character] = points
	end
	last = seen
end

function Lasers.Start()
	for _, spec in DOORWAYS do
		add(spec)
	end
	task.spawn(function()
		while true do
			task.wait(CHECK_INTERVAL)
			check()
		end
	end)
end

return Lasers
