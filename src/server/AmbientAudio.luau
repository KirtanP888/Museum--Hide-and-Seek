--!strict
-- The museum's ambient beds for a round: quiet looping 3D sounds at the middle of the atrium and in each bay that shows
-- an exhibit with a bed (see SoundBank.ExhibitAmbience). RoundManager starts them when a round begins and clears them with
-- SoundBank.ClearRound when it ends, so beds never pile up. Everything is positional, so it costs nothing far from a listener.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local SoundBank = require(ReplicatedStorage.SoundBank)

local HEIGHT = 8 -- studs above the floor, so a bed isn't buried in the exhibit

local AmbientAudio = {}

function AmbientAudio.Start()
	SoundBank.ClearRound()

	local atrium = MuseumPlan.GetRoom("Atrium")
	if atrium then
		SoundBank.CreateAt("AmbientAtrium", MuseumPlan.GetCenter(atrium).Position + Vector3.yAxis * HEIGHT):Play()
	end

	for _, bay in CollectionService:GetTagged("ExhibitBay") do
		local bed = SoundBank.ExhibitAmbience[bay:GetAttribute("Exhibit") :: string]
		if bed and bay:IsA("Model") and bay:IsDescendantOf(workspace) then
			SoundBank.CreateAt(bed, bay:GetPivot().Position + Vector3.yAxis * HEIGHT):Play()
		end
	end
end

return AmbientAudio
