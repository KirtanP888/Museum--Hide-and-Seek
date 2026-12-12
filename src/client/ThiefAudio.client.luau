--!strict
-- A thief's own sounds, heard only on their screen: a heartbeat that quickens and swells as a guard closes in (the server
-- publishes the player attribute "GuardCloseness", see TensionEvents), and a soft click when they settle into a pose.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local SoundBank = require(ReplicatedStorage:WaitForChild("SoundBank"))

local SMOOTHING = 6 -- per second; how fast the heartbeat follows a guard's approach
local SILENT = 0.01

local player = Players.LocalPlayer
local def = SoundBank.Defs.Heartbeat
local heartbeat = SoundBank.Create("Heartbeat", SoundService)
heartbeat.Volume = 0
local closeness = 0 -- smoothed, 0 to 1

RunService.Heartbeat:Connect(function(deltaTime)
	local target = player:GetAttribute("GuardCloseness")
	if workspace:GetAttribute("RoundState") ~= "InGame" or typeof(target) ~= "number" then
		target = 0
	end
	if closeness == 0 and target == 0 then
		return -- nothing to do while no guard is near
	end
	closeness += (target - closeness) * (1 - math.exp(-SMOOTHING * deltaTime))
	if closeness < SILENT and target == 0 then
		closeness = 0
		heartbeat.Volume = 0
		heartbeat:Stop()
		return
	end
	heartbeat.Volume = def.Volume * closeness
	heartbeat.PlaybackSpeed = def.Pitch.Min + (def.Pitch.Max - def.Pitch.Min) * closeness
	if not heartbeat.IsPlaying then
		heartbeat:Play()
	end
end)

local function watch(character: Model)
	local posed = character:GetAttribute("Pose") ~= nil
	character:GetAttributeChangedSignal("Pose"):Connect(function()
		local nowPosed = character:GetAttribute("Pose") ~= nil
		if nowPosed and not posed then
			SoundBank.PlayOnce("PoseSettle", SoundService)
		end
		posed = nowPosed
	end)
end

player.CharacterAdded:Connect(watch)
if player.Character then
	watch(player.Character)
end
