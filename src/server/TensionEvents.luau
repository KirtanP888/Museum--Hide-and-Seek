--!strict
-- Round events: thunderstorm lightning, and the Sweep alarm for the last minute.
-- The Sweep also sets the guards' "SpeedMultiplier" and workspace attribute "ThiefDrainMultiplier".
-- The look of the lightning and the Sweep is drawn by each client (src/client/RoleLighting.client.luau), because the
-- museum is lit differently for guards and thieves. The server only says when, through these workspace attributes:
--   "Storm" (true during a thunderstorm round), "FlashAt" (server time of the lightning flash in progress or next),
--   "SweepStartsAt" (server time the red pulse starts). The numbers are in src/shared/LightingConfig.luau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LightingConfig = require(ReplicatedStorage.LightingConfig)

local EVENTS = LightingConfig.Events
local SWEEP_GUARD_SPEED = 1.1
local SWEEP_THIEF_DRAIN = 1.15

local TensionEvents = {}

-- Runs a round's events until the returned function is called, which also puts everything back.
function TensionEvents.Start(guards: { Player }, isStorm: boolean, endsAt: number): () -> ()
	local rng = Random.new()
	local function nextFlash(): number
		return workspace:GetServerTimeNow() + rng:NextNumber(EVENTS.FlashInterval.Min, EVENTS.FlashInterval.Max)
	end
	local flashAt = if isStorm then nextFlash() else math.huge
	local sweepStartsAt = endsAt - EVENTS.SweepTime
	local sweeping = false

	workspace:SetAttribute("Storm", if isStorm then true else nil)
	workspace:SetAttribute("FlashAt", if isStorm then flashAt else nil)
	workspace:SetAttribute("SweepStartsAt", sweepStartsAt)

	local connection = RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()

		if not sweeping and now >= sweepStartsAt then
			sweeping = true
			for _, guard in guards do
				if guard.Parent == Players then
					guard:SetAttribute("SpeedMultiplier", SWEEP_GUARD_SPEED)
				end
			end
			workspace:SetAttribute("ThiefDrainMultiplier", SWEEP_THIEF_DRAIN)
		end

		if isStorm and now >= flashAt + EVENTS.FlashHold + EVENTS.FlashFade then -- that flash is over
			flashAt = nextFlash()
			workspace:SetAttribute("FlashAt", flashAt)
		end
	end)

	return function()
		connection:Disconnect()
		workspace:SetAttribute("Storm", nil)
		workspace:SetAttribute("FlashAt", nil)
		workspace:SetAttribute("SweepStartsAt", nil)
		for _, guard in guards do
			if guard.Parent == Players then
				guard:SetAttribute("SpeedMultiplier", nil)
			end
		end
		workspace:SetAttribute("ThiefDrainMultiplier", nil)
	end
end

return TensionEvents
