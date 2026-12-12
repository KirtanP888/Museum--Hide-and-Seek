--!strict
-- Shapes the museum alarm (see AlarmService) by how far this player is from it: sharp and dry near the breach, dull and
-- echoing from a far wing. The equalizer and reverb are on the siren itself, so changing them here changes only this screen.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local FAR = 200 -- studs from the siren at which it is fully muffled
local MUFFLED = { High = -30, Mid = -8, Dry = -8, Wet = 0 } -- gains in dB at FAR
local SHARP = { High = 4, Mid = 2, Dry = 0, Wet = -30 } -- gains in dB at the siren

local function follow(siren: Instance)
	local holder = siren.Parent :: BasePart?
	local equalizer = siren:WaitForChild("EqualizerSoundEffect", 5) :: EqualizerSoundEffect?
	local reverb = siren:WaitForChild("ReverbSoundEffect", 5) :: ReverbSoundEffect?
	if not (siren:IsA("Sound") and holder and equalizer and reverb) then
		return
	end
	local connection
	connection = RunService.Heartbeat:Connect(function()
		if not (siren.Parent and holder:IsDescendantOf(workspace)) then
			connection:Disconnect()
			return
		end
		local t = math.clamp((workspace.CurrentCamera.CFrame.Position - holder.Position).Magnitude / FAR, 0, 1)
		equalizer.HighGain = SHARP.High + (MUFFLED.High - SHARP.High) * t
		equalizer.MidGain = SHARP.Mid + (MUFFLED.Mid - SHARP.Mid) * t
		reverb.DryLevel = SHARP.Dry + (MUFFLED.Dry - SHARP.Dry) * t
		reverb.WetLevel = SHARP.Wet + (MUFFLED.Wet - SHARP.Wet) * t
	end)
end

CollectionService:GetInstanceAddedSignal("AlarmSiren"):Connect(function(siren)
	task.spawn(follow, siren) -- waits for the effects, which can arrive a moment after the sound
end)
for _, siren in CollectionService:GetTagged("AlarmSiren") do
	task.spawn(follow, siren)
end
