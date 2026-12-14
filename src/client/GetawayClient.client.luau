--!strict
-- While the thieves hold enough to win (workspace attribute "Getaway", see TensionEvents), everyone hears an alarm and
-- reads a line for their role.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local SoundBank = require(ReplicatedStorage:WaitForChild("SoundBank"))

-- RoundClient puts the role-specific warning under the clock. Let the heartbeat
-- and nearby actions come through after the opening alarm.
local alarm = SoundBank.Create("Getaway", SoundService)
local volume = alarm.Volume
local ease =
	TweenService:Create(alarm, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 2), {
		Volume = volume * 0.4,
	})

local function update()
	local on = workspace:GetAttribute("Getaway") == true and workspace:GetAttribute("RoundState") == "InGame"
	if on and not alarm.IsPlaying then
		alarm.Volume = volume
		alarm:Play()
		ease:Play()
	elseif not on then
		ease:Cancel()
		alarm:Stop()
	end
end

workspace:GetAttributeChangedSignal("Getaway"):Connect(update)
workspace:GetAttributeChangedSignal("RoundState"):Connect(update)
update()
