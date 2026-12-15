--!strict
-- Quiet background music, heard only on this screen: a waltz in the lobby and a light jazz track in a round (it fades out,
-- swaps the track and fades in), a little louder in the lobby than in a round, silent in the intro, and
-- turned down under the alarm, the getaway siren, a thief's heartbeat and the moment of being caught. The "Mute music"
-- and "Mute sounds" settings (Keys.SETTINGS) silence it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local SoundBank = require(ReplicatedStorage:WaitForChild("SoundBank"))

local ROUND_LEVEL = 0.6 -- of the lobby's volume, while a round is on
local DUCK_LEVEL = 0.2 -- of whatever it would be, while something more important is sounding
local CAUGHT_DUCK = 4 -- seconds
local FADE = 2 -- per second; how fast the volume moves to where it should be
local SWAP_BELOW = 0.004 -- a track is swapped once it has faded below this volume

local player = Players.LocalPlayer
local def = SoundBank.Defs.Music
local trackName = "Music" -- the SoundBank entry that is loaded
local music = SoundBank.Create("Music", SoundService)
game:GetService("CollectionService"):RemoveTag(music, SoundBank.ROUND_TAG) -- it outlasts every round
music.Volume = 0
music:Play()

local caughtUntil = 0
player:GetAttributeChangedSignal("Spectating"):Connect(function()
	if player:GetAttribute("Spectating") then
		caughtUntil = os.clock() + CAUGHT_DUCK
	end
end)

local function level(): number
	local state = workspace:GetAttribute("RoundState")
	if player:GetAttribute("MusicOff") or state == "Cutscene" then
		return 0
	end
	local team = player.Team
	local hunted = team ~= nil and team.Name == "Thieves" and (player:GetAttribute("GuardCloseness") or 0) > 0
	local ducked = hunted
		or os.clock() < caughtUntil
		or workspace:GetAttribute("Getaway") == true
		or workspace:GetServerTimeNow() < (workspace:GetAttribute("AlarmEndsAt") or 0)
	return (if state == "InGame" then ROUND_LEVEL else 1) * (if ducked then DUCK_LEVEL else 1)
end

RunService.Heartbeat:Connect(function(deltaTime)
	local wanted = if workspace:GetAttribute("RoundState") == "InGame" then "MusicRound" else "Music"
	local target = def.Volume * level()
	if wanted ~= trackName then
		target = 0 -- fade the old track out first
		if music.Volume < SWAP_BELOW then
			trackName, def = wanted, SoundBank.Defs[wanted]
			music.SoundId = def.Id
			music.TimePosition = 0
			music:Play()
		end
	end
	music.Volume += (target - music.Volume) * (1 - math.exp(-FADE * deltaTime))
end)
