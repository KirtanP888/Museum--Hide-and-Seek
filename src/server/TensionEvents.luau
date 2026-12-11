--!strict
-- Lighting events during a round: thunderstorm lightning, and the Sweep alarm for the last minute.
-- The Sweep also sets the guards' "SpeedMultiplier" and workspace attribute "ThiefDrainMultiplier".
-- Ambient light is no longer set here: each client lights the museum for its own role (`RoleLighting.client`), so this
-- publishes the workspace attributes "StormActive", "SweepPulse" and "FlashPulse" (0 to 1) and the clock, and the colours
-- and strengths live in `LightingConfig`.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local FLASH_INTERVAL = NumberRange.new(45, 60)
local FLASH_HOLD = 0.4 -- seconds at full brightness
local FLASH_FADE = 1
local STORM_CLOCK_TIME = 0

local SWEEP_TIME = 60 -- seconds left when the alarm starts
local SWEEP_PERIOD = 2
local SWEEP_GUARD_SPEED = 1.1
local SWEEP_THIEF_DRAIN = 1.15

local TensionEvents = {}

-- Runs a round's events until the returned function is called, which also puts everything back.
function TensionEvents.Start(guards: { Player }, isStorm: boolean, endsAt: number): () -> ()
	local originalClockTime = Lighting.ClockTime
	if isStorm then
		Lighting.ClockTime = STORM_CLOCK_TIME
	end
	workspace:SetAttribute("StormActive", isStorm)

	local rng = Random.new()
	local function nextFlash(): number
		return workspace:GetServerTimeNow() + rng:NextNumber(FLASH_INTERVAL.Min, FLASH_INTERVAL.Max)
	end
	local flashAt = if isStorm then nextFlash() else math.huge
	local sweeping = false

	local connection = RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		local sweep, flash = 0, 0

		local sweepTime = now - (endsAt - SWEEP_TIME)
		if sweepTime >= 0 then
			if not sweeping then
				sweeping = true
				for _, guard in guards do
					if guard.Parent == Players then
						guard:SetAttribute("SpeedMultiplier", SWEEP_GUARD_SPEED)
					end
				end
				workspace:SetAttribute("ThiefDrainMultiplier", SWEEP_THIEF_DRAIN)
			end
			sweep = (1 - math.cos(sweepTime / SWEEP_PERIOD * 2 * math.pi)) / 2
		end

		if now >= flashAt then
			flash = 1 - math.max(0, now - flashAt - FLASH_HOLD) / FLASH_FADE
			if flash <= 0 then
				flash = 0
				flashAt = nextFlash()
			end
		end

		workspace:SetAttribute("SweepPulse", sweep)
		workspace:SetAttribute("FlashPulse", flash)
	end)

	return function()
		connection:Disconnect()
		Lighting.ClockTime = originalClockTime
		workspace:SetAttribute("StormActive", nil)
		workspace:SetAttribute("SweepPulse", nil)
		workspace:SetAttribute("FlashPulse", nil)
		for _, guard in guards do
			if guard.Parent == Players then
				guard:SetAttribute("SpeedMultiplier", nil)
			end
		end
		workspace:SetAttribute("ThiefDrainMultiplier", nil)
	end
end

return TensionEvents
