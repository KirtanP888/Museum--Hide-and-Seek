--!strict
-- Every number for how dark the museum looks to each role. Used by `RoleLighting.client` (and the storm/Sweep colours by
-- `TensionEvents`). Darkness is only visual: `FlashlightService` rules (hold time, range) do not read this.
--
-- A role entry only needs the fields it wants to change. Anything left out keeps the look the place was built with
-- (`Build.Lighting`), so `Lobby = {}` means "leave the lobby and the old night look as they are".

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
	-- How much the Sweep's red pulse and the storm's lightning show for this role (1 = full ambient swing).
	PulseStrength: number?,
}

local LightingConfig = {
	-- Seconds to fade from one look to the next (when a round starts, a thief is caught, the round ends).
	FadeTime = 1.5,

	-- Thunderstorm: ambient is multiplied by this (the server also sets the clock to midnight).
	StormScale = 0.65,

	-- Colours the ambient is pulled towards by the Sweep (last minute) and by lightning.
	SweepColor = Color3.fromRGB(200, 20, 20),
	FlashColor = Color3.new(1, 1, 1),

	Roles = {
		-- Lobby, before and after a round, and players who did not get a role.
		Lobby = {} :: Look,

		-- Guard: nearly black. The flashlight (Flashlight.model.json) is the main light.
		Guard = {
			Ambient = Color3.fromRGB(8, 9, 13),
			OutdoorAmbient = Color3.fromRGB(10, 12, 18),
			Brightness = 0.4,
			EnvironmentDiffuseScale = 0.04,
			EnvironmentSpecularScale = 0.15,
			ExposureCompensation = -0.5,
			GradeBrightness = -0.05,
			GradeContrast = 0.18,
			GradeSaturation = -0.1,
			GradeTint = Color3.fromRGB(225, 232, 250),
			AtmosphereDensity = 0.3,
			AtmosphereHaze = 1.2,
			AtmosphereColor = Color3.fromRGB(70, 82, 112),
			AtmosphereDecay = Color3.fromRGB(30, 36, 56),
			RoomLightScale = 0.08,
			PulseStrength = 0.25,
		} :: Look,

		-- Thief (and caught thieves watching): dark, but a little lighter than the guard so the way is readable.
		Thief = {
			Ambient = Color3.fromRGB(16, 18, 24),
			OutdoorAmbient = Color3.fromRGB(20, 24, 36),
			Brightness = 0.7,
			EnvironmentDiffuseScale = 0.07,
			EnvironmentSpecularScale = 0.25,
			ExposureCompensation = -0.4,
			GradeBrightness = -0.04,
			GradeContrast = 0.12,
			GradeSaturation = -0.05,
			GradeTint = Color3.fromRGB(235, 240, 255),
			AtmosphereDensity = 0.24,
			AtmosphereHaze = 0.9,
			AtmosphereColor = Color3.fromRGB(110, 128, 168),
			AtmosphereDecay = Color3.fromRGB(48, 58, 88),
			RoomLightScale = 0.2,
			PulseStrength = 0.45,
		} :: Look,
	},
}

return LightingConfig
