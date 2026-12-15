--!strict
-- A thief's own sounds, heard only on their screen: a heartbeat that quickens and swells as a guard closes in (the server
-- publishes the player attribute "GuardCloseness", see TensionEvents), a low click for wall cover and a brighter click for a locked statue.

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
	local team = player.Team -- a caught thief keeps the last value the server sent, so look at the team too
	local thief = team ~= nil and team.Name == "Thieves"
	if not thief or workspace:GetAttribute("RoundState") ~= "InGame" or typeof(target) ~= "number" then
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

-- The first statue pose may still be wrong. Save the confirmation for actual lock-in,
-- even if the correct pose and the takeover arrive together.
player:GetAttributeChangedSignal("BlendMode"):Connect(function()
	if player:GetAttribute("BlendMode") == "Wall" then
		SoundBank.PlayOnce("PoseSettle", SoundService)
	end
end)

player:GetAttributeChangedSignal("BlendLocked"):Connect(function()
	if player:GetAttribute("BlendLocked") then
		SoundBank.PlayOnce("FlashlightClick", SoundService)
	end
end)
