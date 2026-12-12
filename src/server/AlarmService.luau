--!strict
-- The guard tablet's alarm: a siren everyone hears, then a noise marker on every thief who isn't blended in.
-- Workspace attributes "AlarmEndsAt" and "AlarmReadyAt" (server times) replicate it.
-- The siren sounds from the breach, through an equalizer and a reverb. Each client darkens and echoes it with its distance
-- (see AlarmMuffle), so it is sharp near the breach and muffled from far wings.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local SoundBank = require(ReplicatedStorage.SoundBank)
local ThiefController = require(ReplicatedStorage.ThiefController)

local SIREN_TIME = 5 -- seconds thieves have to blend in, and the guard to put the tablet away
local COOLDOWN = 60 -- seconds from one alarm to the next

local AlarmService = {}

local SIREN_TAG = "AlarmSiren" -- on the sound, for AlarmMuffle

-- The siren, at the breach (or the atrium if there is none), with the effects AlarmMuffle adjusts.
local function createSiren(): Sound
	local at = workspace:GetAttribute("BreachCFrame")
	local position = if typeof(at) == "CFrame" then at.Position else MuseumPlan.Origin.Position
	local siren = SoundBank.CreateAt("Siren", position)
	local equalizer = Instance.new("EqualizerSoundEffect")
	equalizer.Parent = siren
	local reverb = Instance.new("ReverbSoundEffect")
	reverb.Parent = siren
	siren:AddTag(SIREN_TAG)
	return siren
end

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
	local siren = createSiren()
	siren:Play()
	task.wait(SIREN_TIME)
	if siren.Parent then -- the round may have ended and cleared it
		(siren.Parent :: Instance):Destroy()
	end
	markThieves()
end

function AlarmService.Start()
	ReplicatedStorage.TriggerAlarm.OnServerEvent:Connect(onTrigger)
end

return AlarmService
