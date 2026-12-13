--!strict
-- The guards' Motion Sensors. A guard may have MAX_SENSORS out at once (another replaces their oldest), each with a
-- "Number" from 1. A sensor sends the tablet's alert, naming itself, when a thief who isn't blended in walks within
-- TRIGGER_RANGE of it. "SensorsPlaced" on the guard counts theirs.
-- Each sensor has a small red light, so a careful thief can see it and go round. They live here, not in the tool, so they
-- keep working when the guard dies and are all cleared when the round ends.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Teams = game:GetService("Teams")

local ThiefController = require(ReplicatedStorage.ThiefController)
local SmokeService = require(ServerScriptService.SmokeService)

local MAX_SENSORS = 3
local TRIGGER_RANGE = 25 -- studs
local ALERT_COOLDOWN = 5 -- seconds before the same sensor alerts again
local CHECK_INTERVAL = 0.25

local MotionSensors = {}

local placed: { [Player]: { BasePart } } = {}
local lastAlert: { [BasePart]: number } = {}

local function createSensor(position: Vector3): BasePart
	local sensor = Instance.new("Part")
	sensor.Name = "MotionSensor"
	sensor.Size = Vector3.new(0.8, 0.5, 0.8)
	sensor.Position = position + Vector3.yAxis * 0.25
	sensor.Color = Color3.fromRGB(30, 30, 34)
	sensor.Material = Enum.Material.Metal
	sensor.Anchored = true
	sensor.CanCollide = false
	sensor.CanQuery = false
	sensor.CanTouch = false
	local lamp = Instance.new("Part")
	lamp.Name = "Light"
	lamp.Shape = Enum.PartType.Ball
	lamp.Size = Vector3.one * 0.35
	lamp.Position = sensor.Position + Vector3.yAxis * 0.4
	lamp.Color = Color3.fromRGB(255, 40, 40)
	lamp.Material = Enum.Material.Neon
	lamp.Anchored = true
	lamp.CanCollide = false
	lamp.CanQuery = false
	lamp.CanTouch = false
	lamp.Parent = sensor
	local glow = Instance.new("PointLight")
	glow.Color = lamp.Color
	glow.Range = 6
	glow.Brightness = 1.5
	glow.Parent = lamp
	sensor.Parent = workspace
	return sensor
end

local function remove(sensor: BasePart)
	lastAlert[sensor] = nil
	sensor:Destroy()
end

function MotionSensors.Place(guard: Player, position: Vector3)
	local mine = placed[guard] or {}
	placed[guard] = mine
	local number = #mine + 1
	if #mine >= MAX_SENSORS then
		local oldest = table.remove(mine, 1) :: BasePart
		number = oldest:GetAttribute("Number") :: number
		remove(oldest)
	end
	local sensor = createSensor(position)
	sensor:SetAttribute("Number", number)
	table.insert(mine, sensor)
	guard:SetAttribute("SensorsPlaced", #mine)
end

function MotionSensors.Clear(guard: Player?)
	for player, mine in placed do
		if not guard or player == guard then
			for _, sensor in mine do
				remove(sensor)
			end
			placed[player] = nil
			player:SetAttribute("SensorsPlaced", nil)
		end
	end
end

-- Not blended in, and not still wearing the plaster look of the last pose. A thief with Silent Footsteps is only noticed
-- while sprinting.
local function isMoving(thief: Player): boolean
	local character = thief.Character
	if thief:GetAttribute("ThiefPerk") == "SilentFootsteps" and not ThiefController.IsSprinting(thief) then
		return false
	end
	return character ~= nil and not character:GetAttribute("Plastered")
end

local function check()
	local now = os.clock()
	for _, mine in placed do
		for _, sensor in mine do
			for _, thief in Teams.Thieves:GetPlayers() do
				local root = thief.Character and thief.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if
					root
					and isMoving(thief)
					and not SmokeService.covers(root.Position)
					and (root.Position - sensor.Position).Magnitude <= TRIGGER_RANGE
					and now - (lastAlert[sensor] or -ALERT_COOLDOWN) >= ALERT_COOLDOWN
				then
					lastAlert[sensor] = now
					ThiefController.PingGuards(root.Position, true, `SENSOR {sensor:GetAttribute("Number")}`)
				end
			end
		end
	end
end

function MotionSensors.Start()
	Players.PlayerRemoving:Connect(MotionSensors.Clear)
	task.spawn(function()
		while true do
			task.wait(CHECK_INTERVAL)
			check()
		end
	end)
end

return MotionSensors
