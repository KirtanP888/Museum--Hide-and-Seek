--!strict
-- Lights the museum differently for each role: very dark for guards (the flashlight does the seeing), a little brighter
-- for thieves and for caught thieves watching, and the place's own night look in the lobby. All numbers are in
-- src/shared/LightingConfig.luau. This only changes how the client draws the scene; no game rule reads it.
-- Lightning and the Sweep pulse are drawn here too, from the workspace attributes TensionEvents sets
-- ("Storm", "FlashAt", "SweepStartsAt"), so they sit on top of the role's look instead of fighting it.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("LightingConfig")) :: any
local EVENTS = Config.Events

local player = Players.LocalPlayer

local function getEffect(class: string): Instance
	local found = Lighting:FindFirstChildOfClass(class)
	if found then
		return found
	end
	local made = Instance.new(class :: any)
	made.Parent = Lighting
	return made
end
local sections: { [string]: Instance } = {
	Lighting = Lighting,
	Atmosphere = getEffect("Atmosphere"),
	ColorCorrection = getEffect("ColorCorrectionEffect"),
}
local looks = { Lobby = Config.Lobby, Guard = Config.Guard, Thief = Config.Thief }

-- What the place had to begin with, for every property any look changes: a look that leaves one out gets this.
local baseline: { [string]: { [string]: any } } = {}
for name, instance in sections do
	baseline[name] = {}
	for _, look in looks do
		for property in look[name] or {} do
			baseline[name][property] = (instance :: any)[property]
		end
	end
end
local baseClockTime = Lighting.ClockTime

local function mix(a: any, b: any, t: number): any
	if typeof(a) == "Color3" then
		return (a :: Color3):Lerp(b, t)
	end
	return a + (b - a) * t
end

-- Which look this player gets right now.
local function getLookName(): string
	if workspace:GetAttribute("RoundState") ~= "InGame" then
		return "Lobby"
	end
	local team = player.Team
	if team and team.Name == "Guards" then
		return "Guard"
	elseif (team and team.Name == "Thieves") or player:GetAttribute("Spectating") then
		return "Thief"
	end
	return "Lobby"
end

-- Lights in the museum, as they were built. The role scales them instead of every room needing its own dimmer.
local lightBrightness: { [Light]: number } = {}
local roomScale, spotScale = 1, 1
local appliedRoom, appliedSpot = 1, 1

local function scaleOf(light: Light): number
	return if light:IsA("SpotLight") then spotScale else roomScale
end

local function track(light: Instance)
	if light:IsA("Light") and not lightBrightness[light] then
		lightBrightness[light] = light.Brightness
		light.Brightness *= scaleOf(light)
		light.Destroying:Connect(function()
			lightBrightness[light] = nil
		end)
	end
end

local function watchMuseum(museum: Instance)
	for _, descendant in museum:GetDescendants() do
		track(descendant)
	end
	museum.DescendantAdded:Connect(track)
end

task.spawn(function()
	local museum = workspace:WaitForChild("Museum")
	watchMuseum(museum)
	workspace.ChildAdded:Connect(function(child) -- the builder replaces it
		if child.Name == "Museum" then
			watchMuseum(child)
		end
	end)
end)

local current: { [string]: { [string]: any } } = {}
for name in sections do
	current[name] = table.clone(baseline[name])
end

local function flashAmount(now: number): number
	local at = workspace:GetAttribute("FlashAt")
	if typeof(at) ~= "number" or now < at then
		return 0
	end
	return math.clamp(1 - math.max(0, now - at - EVENTS.FlashHold) / EVENTS.FlashFade, 0, 1)
end

local function sweepAmount(now: number): number
	local startsAt = workspace:GetAttribute("SweepStartsAt")
	if typeof(startsAt) ~= "number" or now < startsAt then
		return 0
	end
	return (1 - math.cos((now - startsAt) / EVENTS.SweepPeriod * 2 * math.pi)) / 2
end

RunService.RenderStepped:Connect(function(dt)
	local look = looks[getLookName()]
	local storm = workspace:GetAttribute("Storm") == true
	local now = workspace:GetServerTimeNow()
	local ease = 1 - math.exp(-dt * 3 / Config.FadeTime)

	for name, instance in sections do
		local target = look[name] or {}
		for property, base in baseline[name] do
			local want = if target[property] ~= nil then target[property] else base
			if storm and name == "Lighting" and (property == "Ambient" or property == "OutdoorAmbient") then
				want = (want :: Color3):Lerp(Color3.new(), 1 - EVENTS.StormAmbientScale)
			end
			local value = mix(current[name][property], want, ease)
			current[name][property] = value
			if name == "Lighting" and (property == "Ambient" or property == "OutdoorAmbient") then
				value = (value :: Color3)
					:Lerp(EVENTS.SweepColor, sweepAmount(now) * (look.SweepStrength or 1))
					:Lerp(EVENTS.FlashColor, flashAmount(now) * (look.FlashStrength or 1))
			end
			(instance :: any)[property] = value
		end
	end
	Lighting.ClockTime = if storm then EVENTS.StormClockTime else baseClockTime

	roomScale += ((look.RoomLightScale or 1) - roomScale) * ease
	spotScale += ((look.SpotLightScale or 1) - spotScale) * ease
	if math.abs(roomScale - appliedRoom) > 0.002 or math.abs(spotScale - appliedSpot) > 0.002 then
		appliedRoom, appliedSpot = roomScale, spotScale
		for light, original in lightBrightness do
			light.Brightness = original * scaleOf(light)
		end
	end
end)
