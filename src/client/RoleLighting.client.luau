--!strict
-- Lights the museum for this player's role: nearly black for guards (the flashlight does the work), a little brighter for
-- thieves, as built in the lobby. A guard looking at the tablet (the local player attribute "TabletOpen", set by the tablet) sees the feeds in night vision. Everything is local to this client, so the two sides really see different brightness.
-- Numbers: `LightingConfig`. The storm and the Sweep still show, as the workspace attributes "StormActive", "SweepPulse"
-- and "FlashPulse" that `TensionEvents` sets; this script mixes them into the ambient light.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LightingConfig = require(ReplicatedStorage:WaitForChild("LightingConfig"))

local localPlayer = Players.LocalPlayer

type Look = { [string]: any }

local function findOrCreate(class: string): any
	local found = Lighting:FindFirstChildOfClass(class)
	if found then
		return found
	end
	local created = Instance.new(class :: any)
	created.Parent = Lighting -- only this client has it
	return created
end
local atmosphere = findOrCreate("Atmosphere")
local grade = findOrCreate("ColorCorrectionEffect")

-- The look the place was built with. Roles override only the fields they list.
local asBuilt: Look = {
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
	Brightness = Lighting.Brightness,
	EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
	EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
	ExposureCompensation = Lighting.ExposureCompensation,
	GradeBrightness = grade.Brightness,
	GradeContrast = grade.Contrast,
	GradeSaturation = grade.Saturation,
	GradeTint = grade.TintColor,
	AtmosphereDensity = atmosphere.Density,
	AtmosphereHaze = atmosphere.Haze,
	AtmosphereColor = atmosphere.Color,
	AtmosphereDecay = atmosphere.Decay,
	RoomLightScale = 1,
	RoomLightCap = 1000,
	PulseStrength = 1,
	FlashStrength = 1,
}

local function resolve(role: string): Look
	local look = table.clone(asBuilt)
	for field, value in (LightingConfig.Roles :: any)[role] do
		look[field] = value
	end
	return look
end

local function mix(from: Look, to: Look, alpha: number): Look
	local result = {}
	for field, a in from do
		local b = to[field]
		result[field] = if typeof(a) == "Color3" then a:Lerp(b, alpha) else a + (b - a) * alpha
	end
	return result
end

local function getRole(): string
	if workspace:GetAttribute("RoundState") ~= "InGame" then
		return "Lobby" -- includes the cutscene, which is shot in the as-built light
	end
	local team = localPlayer.Team
	if team then
		if team.Name == "Guards" and localPlayer:GetAttribute("TabletOpen") then
			return "NightVision"
		end
		return if team.Name == "Guards" then "Guard" elseif team.Name == "Thieves" then "Thief" else "Lobby"
	end
	return if localPlayer:GetAttribute("Spectating") or localPlayer:GetAttribute("Watching") then "Thief" else "Lobby"
end

-- Lamps and exhibit spots in the museum. The guard's flashlight lives on the character, so it is never scaled.
local baseBrightness: { [Light]: number } = setmetatable({}, { __mode = "k" }) :: any
local lightScale = 1
local lightCap = 1000 -- a lamp is never brighter than this before scaling: it keeps the bright exhibit rooms in check

local function effective(light: Light): number
	return math.min(baseBrightness[light], lightCap) * lightScale
end

local function trackLight(light: Light)
	if baseBrightness[light] then
		return
	end
	baseBrightness[light] = light.Brightness / math.max(lightScale, 0.001) -- already scaled if it was added late
	light.Brightness = effective(light)
	light:GetPropertyChangedSignal("Brightness"):Connect(function()
		-- The server changes some lights itself (exhibit spots): its value is the new unscaled one.
		if math.abs(light.Brightness - effective(light)) > 0.001 then
			baseBrightness[light] = light.Brightness
			light.Brightness = effective(light)
		end
	end)
end

local function isMuseumLight(instance: Instance): boolean
	local museum = workspace:FindFirstChild("Museum")
	return instance:IsA("Light") and museum ~= nil and instance:IsDescendantOf(museum)
end

local function setLightScale(scale: number, cap: number)
	if math.abs(scale - lightScale) < 0.002 and math.abs(cap - lightCap) < 0.01 then
		return
	end
	lightScale = scale
	lightCap = cap
	for light in baseBrightness do
		light.Brightness = effective(light)
	end
end

workspace.DescendantAdded:Connect(function(instance)
	if isMuseumLight(instance) then
		trackLight(instance :: Light)
	end
end)
task.spawn(function()
	local museum = workspace:WaitForChild("Museum")
	for _, instance in museum:GetDescendants() do
		if instance:IsA("Light") then
			trackLight(instance)
		end
	end
end)

local function scale(color: Color3, factor: number): Color3
	return Color3.new(color.R * factor, color.G * factor, color.B * factor)
end

local role = getRole()
local from, to = resolve(role), resolve(role)
local fadeStart = -math.huge
local fadeTime = LightingConfig.FadeTime

RunService.RenderStepped:Connect(function()
	local newRole = getRole()
	if newRole ~= role then
		from = mix(from, to, math.clamp((os.clock() - fadeStart) / fadeTime, 0, 1))
		to = resolve(newRole)
		fadeTime = if newRole == "NightVision" or role == "NightVision"
			then LightingConfig.NightVisionFadeTime
			else LightingConfig.FadeTime
		role = newRole
		fadeStart = os.clock()
	end
	local look = mix(from, to, math.clamp((os.clock() - fadeStart) / fadeTime, 0, 1))

	-- Storm, lightning and Sweep pulse on top of the role's ambient light.
	local storm = if workspace:GetAttribute("StormActive") then LightingConfig.StormScale else 1
	local strength = look.PulseStrength
	local sweep = (workspace:GetAttribute("SweepPulse") or 0) * strength
	local flash = (workspace:GetAttribute("FlashPulse") or 0) * look.FlashStrength
	if localPlayer:GetAttribute("ReducedMotion") then
		flash = 0 -- no lightning, and the alarm glows steadily instead of pulsing
		sweep = if workspace:GetAttribute("SweepPulse") then 0.35 * strength else 0
	end
	local function pulse(color: Color3): Color3
		return scale(color, storm):Lerp(LightingConfig.SweepColor, sweep):Lerp(LightingConfig.FlashColor, flash)
	end

	Lighting.Ambient = pulse(look.Ambient)
	Lighting.OutdoorAmbient = pulse(look.OutdoorAmbient)
	Lighting.Brightness = look.Brightness
	Lighting.EnvironmentDiffuseScale = look.EnvironmentDiffuseScale
	Lighting.EnvironmentSpecularScale = look.EnvironmentSpecularScale
	Lighting.ExposureCompensation = look.ExposureCompensation
	grade.Brightness = look.GradeBrightness
	grade.Contrast = look.GradeContrast
	grade.Saturation = look.GradeSaturation
	grade.TintColor = look.GradeTint
	atmosphere.Density = look.AtmosphereDensity
	atmosphere.Haze = look.AtmosphereHaze
	atmosphere.Color = look.AtmosphereColor
	atmosphere.Decay = look.AtmosphereDecay
	setLightScale(look.RoomLightScale, look.RoomLightCap)
end)
