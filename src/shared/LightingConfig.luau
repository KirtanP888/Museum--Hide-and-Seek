--!strict
-- Every number behind how dark the museum looks, in one place. Read by src/client/RoleLighting.client.luau (what each
-- player sees) and src/server/TensionEvents.luau (when the lightning and the Sweep happen).
--
-- Darkness is only visual: it is set per client, by role, and never touches the flashlight rules in FlashlightService.
--
-- A look names the properties it changes; anything it leaves out stays as the place has it (the night set by
-- `Build.Lighting` in studio/museum/Build.luau, which is also the lobby's look). So `Lobby = {}` means "no change".
--   Lighting, Atmosphere, ColorCorrection: property name -> value, on the Lighting service and its two child effects.
--   RoomLightScale: multiplies the Brightness of every PointLight and SurfaceLight in Workspace.Museum.
--   SpotLightScale: the same for SpotLights there (the exhibit spots), so they can stay readable when the rest is dim.
--   FlashStrength, SweepStrength: how much of the lightning and of the red Sweep pulse this role sees (0 to 1).

local LightingConfig = {}

-- Seconds to ease from one look to another when the role changes.
LightingConfig.FadeTime = 0.8

-- The lobby, and everyone who is not in a round. Empty: keep the place's own night look.
LightingConfig.Lobby = {} :: { [string]: any }

-- Guards: very dark. The flashlight (src/storage/Flashlight.model.json) has to do the seeing.
LightingConfig.Guard = {
	Lighting = {
		Brightness = 0.15,
		Ambient = Color3.fromRGB(4, 5, 7),
		OutdoorAmbient = Color3.fromRGB(8, 10, 16),
		EnvironmentDiffuseScale = 0.03,
		EnvironmentSpecularScale = 0.15,
		ExposureCompensation = -1.3,
	},
	ColorCorrection = {
		Brightness = -0.05,
		Contrast = 0.12,
		Saturation = -0.1,
		TintColor = Color3.fromRGB(225, 232, 255),
	},
	RoomLightScale = 0.1,
	SpotLightScale = 0.3,
	FlashStrength = 0.35,
	SweepStrength = 0.5,
} :: { [string]: any }

-- Thieves: they carry no light, so a little more than the guard, but darker than the lobby. Caught thieves watching
-- the rest of the round use this look too.
LightingConfig.Thief = {
	Lighting = {
		Brightness = 0.7,
		Ambient = Color3.fromRGB(22, 24, 32),
		OutdoorAmbient = Color3.fromRGB(26, 32, 48),
		EnvironmentDiffuseScale = 0.08,
		EnvironmentSpecularScale = 0.3,
		ExposureCompensation = -0.7,
	},
	ColorCorrection = { Brightness = -0.02, Contrast = 0.06, Saturation = -0.05 },
	RoomLightScale = 0.5,
	SpotLightScale = 0.75,
	FlashStrength = 0.7,
	SweepStrength = 1,
} :: { [string]: any }

-- Weather and the last minute, applied on top of whichever look a player has.
LightingConfig.Events = {
	StormClockTime = 0, -- the sky during a thunderstorm
	StormAmbientScale = 0.75, -- the look's ambient light is multiplied by this during a thunderstorm
	FlashInterval = NumberRange.new(45, 60), -- seconds between lightning flashes
	FlashHold = 0.4, -- seconds at full brightness
	FlashFade = 1,
	FlashColor = Color3.new(1, 1, 1),
	SweepTime = 60, -- seconds left when the red pulse starts
	SweepColor = Color3.fromRGB(200, 20, 20),
	SweepPeriod = 2,
}

return LightingConfig
