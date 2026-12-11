--!strict
-- Lighting events during a round: thunderstorm lightning, and the Sweep alarm for the last minute.
-- The Sweep also sets the guards' "SpeedMultiplier" and workspace attribute "ThiefDrainMultiplier".

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local FLASH_INTERVAL = NumberRange.new(45, 60)
local FLASH_HOLD = 0.4 -- seconds at full brightness
local FLASH_FADE = 1
local FLASH_COLOR = Color3.new(1, 1, 1)
local STORM = { ClockTime = 0, Ambient = Color3.fromRGB(30, 34, 48), OutdoorAmbient = Color3.fromRGB(30, 34, 48) }

local SWEEP_TIME = 60 -- seconds left when the alarm starts
local SWEEP_COLOR = Color3.fromRGB(200, 20, 20)
local SWEEP_PERIOD = 2
local SWEEP_GUARD_SPEED = 1.1
local SWEEP_THIEF_DRAIN = 1.15

local TensionEvents = {}

-- Runs a round's events until the returned function is called, which also puts everything back.
function TensionEvents.Start(guards: { Player }, isStorm: boolean, endsAt: number): () -> ()
	local original = {
		ClockTime = Lighting.ClockTime,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
	}
	local base = if isStorm then STORM else original
	Lighting.ClockTime = base.ClockTime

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

		Lighting.Ambient = base.Ambient:Lerp(SWEEP_COLOR, sweep):Lerp(FLASH_COLOR, flash)
		Lighting.OutdoorAmbient = base.OutdoorAmbient:Lerp(SWEEP_COLOR, sweep):Lerp(FLASH_COLOR, flash)
	end)

	return function()
		connection:Disconnect()
		Lighting.ClockTime = original.ClockTime
		Lighting.Ambient = original.Ambient
		Lighting.OutdoorAmbient = original.OutdoorAmbient
		for _, guard in guards do
			if guard.Parent == Players then
				guard:SetAttribute("SpeedMultiplier", nil)
			end
		end
		workspace:SetAttribute("ThiefDrainMultiplier", nil)
	end
end

return TensionEvents
