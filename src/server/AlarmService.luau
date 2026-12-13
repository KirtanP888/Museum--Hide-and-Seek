--!strict
-- The guard tablet's alarm: a siren everyone hears, then a noise marker on every thief who isn't blended in.
-- Workspace attributes "AlarmEndsAt" and "AlarmReadyAt" (server times) replicate it.
-- The siren sounds from the breach, through an equalizer and a reverb. Each client darkens and echoes it with its distance
-- (see AlarmMuffle), so it is sharp near the breach and muffled from far wings.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local SoundBank = require(ReplicatedStorage.SoundBank)
local ThiefController = require(ReplicatedStorage.ThiefController)
local GuardPowers = require(ServerScriptService.GuardPowers)

-- By the triggering guard's "GuardLoadout". SirenTime is the seconds thieves have to blend in, and Cooldown the seconds
-- from one alarm to the next. A Fast Alarm guard can sound it more often, thieves have less time to
-- blend in, and the guard sees the ones who didn't through walls (GuardPowers).
local ALARMS = {
	Default = { SirenTime = 5, Cooldown = 60 },
	FastAlarm = { SirenTime = 3, Cooldown = 40 },
}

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
		workspace:GetAttribute("RoundState") ~= "InGame" -- guards keep the tablet through the reveal
		or not (player.Team and player.Team.Name == "Guards")
		or not (character and character:FindFirstChild("Tablet"))
		or now < (workspace:GetAttribute("AlarmReadyAt") or 0)
	then
		return
	end
	local alarm = ALARMS[player:GetAttribute("GuardLoadout")] or ALARMS.Default
	workspace:SetAttribute("AlarmEndsAt", now + alarm.SirenTime)
	workspace:SetAttribute("AlarmReadyAt", now + alarm.Cooldown)
	local siren = createSiren()
	siren:Play()
	task.wait(alarm.SirenTime)
	if siren.Parent then -- the round may have ended and cleared it
		(siren.Parent :: Instance):Destroy()
	end
	markThieves()
	if workspace:GetAttribute("RoundState") == "InGame" and player:GetAttribute("GuardLoadout") == "FastAlarm" then
		GuardPowers.Mark(player)
	end
end

function AlarmService.Start()
	ReplicatedStorage.TriggerAlarm.OnServerEvent:Connect(onTrigger)
end

return AlarmService
