--!strict
-- The guard tablet's alarm: a siren everyone hears, then a noise marker on every thief who isn't blended in.
-- Workspace attributes "AlarmEndsAt" and "AlarmReadyAt" (server times) replicate it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local ThiefController = require(ReplicatedStorage.ThiefController)

local SIREN_TIME = 5 -- seconds thieves have to blend in, and the guard to put the tablet away
local COOLDOWN = 60 -- seconds from one alarm to the next

local AlarmService = {}

local siren = Instance.new("AudioPlayer")
siren.Name = "Siren"
siren.Asset = "rbxassetid://131824351927349"
siren.Looping = true
siren.Volume = 0.4

local function markThieves()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and player.Team and player.Team.Name == "Thieves" and not (character :: Model):GetAttribute("Pose") then
			ThiefController.PingGuards(root.Position, true)
		end
	end
end

local function onTrigger(player: Player)
	local now = workspace:GetServerTimeNow()
	local character = player.Character
	if
		not (player.Team and player.Team.Name == "Guards")
		or not (character and character:FindFirstChild("Tablet"))
		or now < (workspace:GetAttribute("AlarmReadyAt") or 0)
	then
		return
	end
	workspace:SetAttribute("AlarmEndsAt", now + SIREN_TIME)
	workspace:SetAttribute("AlarmReadyAt", now + COOLDOWN)
	siren:Play()
	task.wait(SIREN_TIME)
	siren:Stop()
	markThieves()
end

function AlarmService.Start()
	local output = Instance.new("AudioDeviceOutput")
	local wire = Instance.new("Wire")
	wire.SourceInstance = siren
	wire.TargetInstance = output
	wire.Parent = siren
	output.Parent = siren
	siren.Parent = SoundService
	ReplicatedStorage.TriggerAlarm.OnServerEvent:Connect(onTrigger)
end

return AlarmService
