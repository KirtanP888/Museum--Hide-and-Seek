--!strict
-- Every number for how dark the museum looks to each role. Used by `RoleLighting.client` (and the storm/Sweep colours by
-- `TensionEvents`). Darkness is only visual: `FlashlightService` rules (hold time, range) do not read this.
--
-- A role entry only needs the fields it wants to change. Anything left out keeps the look the place was built with
-- (`Build.Lighting`), so `Lobby = {}` means "leave the lobby and the old night look as they are".

local GUARD_EXPOSURE = -0.25 -- stops, applied only to the guard camera

export type Look = {
	-- Lighting
	Ambient: Color3?, -- fill light on everything, indoors
	OutdoorAmbient: Color3?, -- fill light on everything exposed to the sky
	Brightness: number?, -- strength of the moon/sun light (the glass roofs)
	EnvironmentDiffuseScale: number?, -- how much the sky lights surfaces (0 = none)
	EnvironmentSpecularScale: number?, -- how much the sky is reflected
	ExposureCompensation: number?, -- whole-picture brightness in stops; negative is darker
	-- ColorCorrectionEffect
	GradeBrightness: number?, -- added to every pixel; keep small
	GradeContrast: number?, -- more contrast keeps the beam bright while the dark gets darker
	GradeSaturation: number?,
	GradeTint: Color3?,
	-- Atmosphere (the haze that dims things far away)
	AtmosphereDensity: number?,
	AtmosphereHaze: number?,
	AtmosphereColor: Color3?,
	AtmosphereDecay: Color3?,
	-- Lights placed in the museum (room lamps, exhibit spots). 1 = as built, 0 = all off.
	-- The guard's flashlight is not in the museum, so it is never scaled.
	RoomLightScale: number?,
	-- No museum lamp counts as brighter than this before RoomLightScale: it tones down the brightest exhibit rooms (spots of
	-- 4 to 7) and leaves ordinary lamps (about 1 to 3) alone. Default: no cap.
	RoomLightCap: number?,
	-- How much the Sweep's red pulse and the storm's lightning show for this role (1 = full ambient swing).
	PulseStrength: number?,
	-- How much a lightning flash (storm only) lights the scene for this role. The guards' advantage in a storm.
	FlashStrength: number?,
}

local LightingConfig = {
	-- Seconds to fade from one look to the next (when a round starts, a thief is caught, the round ends).
	FadeTime = 1.5,
	-- Seconds to fade into and out of the tablet's night vision: quick, so opening the tablet feels instant.
	NightVisionFadeTime = 0.25,

	-- Thunderstorm: ambient is multiplied by this (the server also sets the clock to midnight).
	StormScale = 0.65,
	-- Thunderstorm: the rain's noise leaves this share of a thief's footstep volume (0 = silent, 1 = as normal).
	-- Guards' own steps are not changed.
	StormFootstepVolume = 0.1,

	-- Colours the ambient is pulled towards by the Sweep (last minute) and by lightning.
	SweepColor = Color3.fromRGB(200, 20, 20),
	FlashColor = Color3.new(1, 1, 1),

	Roles = {
		-- Lobby, before and after a round, and players who did not get a role.
		Lobby = {} :: Look,

		-- Guard: dim, but rooms and figures can be made out without the flashlight (Flashlight.model.json), which is still
		-- the brightest thing. Darker than the Thief look.
		Guard = {
			Ambient = Color3.fromRGB(28, 32, 45),
			OutdoorAmbient = Color3.fromRGB(36, 43, 62),
			Brightness = 0.85,
			EnvironmentDiffuseScale = 0.12,
			EnvironmentSpecularScale = 0.25,
			ExposureCompensation = GUARD_EXPOSURE,
			GradeBrightness = 0,
			GradeContrast = 0.1,
			GradeSaturation = -0.08,
			GradeTint = Color3.fromRGB(228, 235, 250),
			AtmosphereDensity = 0.23,
			AtmosphereHaze = 0.9,
			AtmosphereColor = Color3.fromRGB(90, 106, 142),
			AtmosphereDecay = Color3.fromRGB(44, 52, 80),
			RoomLightScale = 0.35,
			RoomLightCap = 2.5,
			PulseStrength = 0.25,
			FlashStrength = 1,
		} :: Look,

		-- Thief (and caught thieves watching): clearly brighter than the guard, a moonlit museum you can find your way and
		-- the loot in. Still night, so the lit statues and the flashlight beams stand out.
		Thief = {
			Ambient = Color3.fromRGB(46, 52, 70),
			OutdoorAmbient = Color3.fromRGB(58, 68, 96),
			Brightness = 1.2,
			EnvironmentDiffuseScale = 0.2,
			EnvironmentSpecularScale = 0.35,
			ExposureCompensation = 0.15,
			GradeBrightness = 0.02,
			GradeContrast = 0.08,
			GradeSaturation = 0,
			GradeTint = Color3.fromRGB(238, 243, 255),
			AtmosphereDensity = 0.2,
			AtmosphereHaze = 0.7,
			AtmosphereColor = Color3.fromRGB(120, 140, 185),
			AtmosphereDecay = Color3.fromRGB(60, 72, 108),
			RoomLightScale = 0.6,
			PulseStrength = 0.45,
			FlashStrength = 0.15,
		} :: Look,

		-- A guard looking at the tablet: the camera feeds have night vision, a bright green picture of every room, so the
		-- guard can read the feeds better than their own dim view. Only while the tablet is open.
		NightVision = {
			Ambient = Color3.fromRGB(70, 90, 74),
			OutdoorAmbient = Color3.fromRGB(80, 100, 84),
			Brightness = 1,
			EnvironmentDiffuseScale = 0.3,
			EnvironmentSpecularScale = 0.2,
			ExposureCompensation = 0.9,
			GradeBrightness = 0.06,
			GradeContrast = 0.2,
			GradeSaturation = -0.6,
			GradeTint = Color3.fromRGB(150, 255, 170),
			AtmosphereDensity = 0.1,
			AtmosphereHaze = 0.3,
			AtmosphereColor = Color3.fromRGB(90, 140, 100),
			AtmosphereDecay = Color3.fromRGB(40, 70, 48),
			RoomLightScale = 0.7,
			PulseStrength = 0.2,
			FlashStrength = 0.6,
		} :: Look,
	},
}

return LightingConfig
