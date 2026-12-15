--!strict
-- Lighting events during a round: thunderstorm lightning, the Sweep alarm for the last minute, and the getaway: once the
-- money already out plus the money on thieves' backs reaches the target, the same red pulse beats faster and the
-- workspace attribute "Getaway" is true (GetawayClient shows the line and sounds the alarm). Nothing says who carries it.
-- The Sweep also sets the guards' "SpeedMultiplier" and workspace attribute "ThiefDrainMultiplier".
-- Ambient light is no longer set here: each client lights the museum for its own role (`RoleLighting.client`), so this
-- publishes the workspace attributes "StormActive", "SweepPulse" and "FlashPulse" (0 to 1) and the clock, and the colours
-- and strengths live in `LightingConfig`.
-- A thunderstorm also loops the rain sound for the round and fades it out at the end.
-- Each thief also gets the player attribute "GuardCloseness": 0 to 1 as a guard comes within HEARTBEAT_RANGE (1 is on top
-- of them), nil when none is near. The thief's client turns it into a heartbeat (see ThiefAudio).

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Teams = game:GetService("Teams")
local TweenService = game:GetService("TweenService")

local SoundBank = require(ReplicatedStorage.SoundBank)

local FLASH_INTERVAL = NumberRange.new(15, 30) -- often enough that a flash is a real chance for the guards
local FLASH_HOLD = 0.4 -- seconds at full brightness
local FLASH_FADE = 1
local STORM_CLOCK_TIME = 0
local RAIN_FADE = 2 -- seconds the rain takes to die away at the end
local RAIN_MUFFLE = -24 -- decibels taken off the rain's high end (and a third of that off the middle)

local SWEEP_TIME = 60 -- seconds left when the alarm starts
local SWEEP_PERIOD = 2
local SWEEP_GUARD_SPEED = 1.1
local SWEEP_THIEF_DRAIN = 1.15

local GETAWAY_PERIOD = 0.9 -- seconds per red pulse

local HEARTBEAT_RANGE = 40 -- studs from a guard at which a thief starts to hear their own heart
local PROXIMITY_TICK = 0.1 -- seconds between checks
local CLOSENESS_STEP = 0.02 -- publish only changes this large, so the attribute doesn't spam replication

local TensionEvents = {}

-- A guard is a player, or the practice guard's model. Nil once they are gone from the game.
local function guardBody(guard: Instance): Instance?
	if not guard.Parent then
		return nil
	end
	return if guard:IsA("Player") then guard.Character else guard
end

local function publishCloseness(guards: { Instance })
	local positions = {}
	for _, guard in guards do
		local body = guardBody(guard)
		local root = body and body:FindFirstChild("HumanoidRootPart")
		if root then
			table.insert(positions, (root :: BasePart).Position)
		end
	end
	for _, thief in (Teams:FindFirstChild("Thieves") :: Team):GetPlayers() do
		local root = thief.Character and thief.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local nearest = math.huge
		if root then
			for _, position in positions do
				nearest = math.min(nearest, (root.Position - position).Magnitude)
			end
		end
		local closeness = if nearest < HEARTBEAT_RANGE
			then math.floor((1 - nearest / HEARTBEAT_RANGE) / CLOSENESS_STEP + 0.5) * CLOSENESS_STEP
			else nil
		if closeness ~= thief:GetAttribute("GuardCloseness") then
			thief:SetAttribute("GuardCloseness", closeness)
		end
	end
end

local function isGetaway(): boolean
	local needed = workspace:GetAttribute("MoneyNeeded")
	if type(needed) ~= "number" or needed <= 0 then
		return false
	end
	local total = workspace:GetAttribute("MoneyEscaped") or 0
	for _, thief in (Teams:FindFirstChild("Thieves") :: Team):GetPlayers() do
		total += thief:GetAttribute("CarryValue") or 0
	end
	return total >= needed
end

-- Runs a round's events until the returned function is called, which also puts everything back.
function TensionEvents.Start(guards: { Instance }, isStorm: boolean, endsAt: number): () -> ()
	local originalClockTime = Lighting.ClockTime
	if isStorm then
		Lighting.ClockTime = STORM_CLOCK_TIME
	end
	workspace:SetAttribute("StormActive", isStorm)
	local rain = if isStorm then SoundBank.Create("Rain", SoundService) else nil
	if rain then
		-- AmbientAudio clears every round sound just after this; the rain is stopped below instead.
		CollectionService:RemoveTag(rain, SoundBank.ROUND_TAG)
		local muffle = Instance.new("EqualizerSoundEffect")
		muffle.HighGain, muffle.MidGain, muffle.LowGain = RAIN_MUFFLE, RAIN_MUFFLE / 3, 0
		muffle.Parent = rain
		rain:Play()
	end

	local rng = Random.new()
	local function nextFlash(): number
		return workspace:GetServerTimeNow() + rng:NextNumber(FLASH_INTERVAL.Min, FLASH_INTERVAL.Max)
	end
	local flashAt = if isStorm then nextFlash() else math.huge
	local sweeping = false
	local getawayAt: number? = nil -- when the getaway began, while it lasts
	local checkedAt = 0

	local connection = RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		local sweep, flash = 0, 0

		local sweepTime = now - (endsAt - SWEEP_TIME)
		if sweepTime >= 0 then
			if not sweeping then
				sweeping = true
				for _, guard in guards do
					if guard.Parent then
						guard:SetAttribute("SpeedMultiplier", SWEEP_GUARD_SPEED)
					end
				end
				workspace:SetAttribute("ThiefDrainMultiplier", SWEEP_THIEF_DRAIN)
			end
			sweep = (1 - math.cos(sweepTime / SWEEP_PERIOD * 2 * math.pi)) / 2
		end

		-- One red channel for both, so the Sweep and the getaway never fight over the lights: the brighter one shows.
		if getawayAt then
			sweep = math.max(sweep, (1 - math.cos((now - getawayAt) / GETAWAY_PERIOD * 2 * math.pi)) / 2)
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

		if now - checkedAt >= PROXIMITY_TICK then
			checkedAt = now
			publishCloseness(guards)
			local getaway = isGetaway()
			if getaway ~= (getawayAt ~= nil) then
				getawayAt = if getaway then now else nil
				workspace:SetAttribute("Getaway", getaway or nil)
			end
		end
	end)

	return function()
		connection:Disconnect()
		if rain then
			TweenService:Create(rain, TweenInfo.new(RAIN_FADE), { Volume = 0 }):Play()
			Debris:AddItem(rain, RAIN_FADE)
		end
		for _, player in Players:GetPlayers() do
			player:SetAttribute("GuardCloseness", nil)
		end
		Lighting.ClockTime = originalClockTime
		workspace:SetAttribute("StormActive", nil)
		workspace:SetAttribute("SweepPulse", nil)
		workspace:SetAttribute("FlashPulse", nil)
		workspace:SetAttribute("Getaway", nil)
		for _, guard in guards do
			if guard.Parent then
				guard:SetAttribute("SpeedMultiplier", nil)
			end
		end
		workspace:SetAttribute("ThiefDrainMultiplier", nil)
	end
end

return TensionEvents
