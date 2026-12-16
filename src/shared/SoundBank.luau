--!strict
-- Every sound the game plays, in one place: asset ids, base volumes, pitch ranges and how far each one carries. Swap an
-- id here and every layer follows. `Create`, `CreateAt` and `PlayOnce` make the Sounds; anything they make is tagged
-- "RoundSound" so `ClearRound` (RoundManager) can remove what a round left behind and sounds never stack across rounds.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")

-- The `rbxassetid://` ids are free Creator Store audio. An empty id plays nothing and costs nothing.

export type Def = {
	Id: string,
	Volume: number, -- base volume; the heartbeat's is its loudest and the code scales it
	Pitch: NumberRange, -- PlaybackSpeed, picked at random for each new Sound
	Looped: boolean?,
	MinDistance: number?, -- studs inside which a 3D sound is at full volume
	MaxDistance: number?, -- studs beyond which it is silent
}

local ROUND_TAG = "RoundSound"
local DEFAULT_MIN, DEFAULT_MAX = 8, 60
local CLEANUP_AFTER = 8 -- seconds before a one-shot is destroyed even if it never ends (an empty id never ends)

local SoundBank = {
	ROUND_TAG = ROUND_TAG,
}

SoundBank.Defs = {
	-- Ambient beds, one per wing that holds the exhibit, and the atrium (see AmbientAudio)
	AmbientClockwork = {
		Id = "rbxassetid://88627025242995",
		Volume = 0.25,
		Pitch = NumberRange.new(1, 1),
		Looped = true,
		MinDistance = 10,
		MaxDistance = 75,
	},
	AmbientSteam = {
		Id = "rbxassetid://9120247081",
		Volume = 0.2,
		Pitch = NumberRange.new(1, 1),
		Looped = true,
		MinDistance = 10,
		MaxDistance = 75,
	},
	AmbientWater = {
		Id = "rbxassetid://9120570661",
		Volume = 0.25,
		Pitch = NumberRange.new(1, 1),
		Looped = true,
		MinDistance = 12,
		MaxDistance = 85,
	},
	AmbientWind = {
		Id = "rbxassetid://5799870105",
		Volume = 0.2,
		Pitch = NumberRange.new(0.95, 1.05),
		Looped = true,
		MinDistance = 12,
		MaxDistance = 85,
	},
	AmbientAtrium = {
		Id = "rbxassetid://9116328633",
		Volume = 0.15,
		Pitch = NumberRange.new(1, 1),
		Looped = true,
		MinDistance = 20,
		MaxDistance = 130,
	},

	-- Heartbeat that a thief hears when a guard is close (ThiefAudio). Volume and speed are driven from these ranges.
	Heartbeat = { Id = "rbxassetid://6202853067", Volume = 0.9, Pitch = NumberRange.new(0.9, 1.7), Looped = true },

	-- Foley
	FlashlightClick = {
		Id = "rbxasset://sounds/switch.mp3",
		Volume = 0.5,
		Pitch = NumberRange.new(0.95, 1.1),
		MinDistance = 6,
		MaxDistance = 40,
	},
	-- The guards' 3, 2, 1, GO at the start of a round (HeadStartClient, T181): a tick for each number, a higher one for GO.
	CountdownTick = { Id = "rbxasset://sounds/switch.mp3", Volume = 0.6, Pitch = NumberRange.new(1.5, 1.5) },
	CountdownGo = { Id = "rbxasset://sounds/switch.mp3", Volume = 0.8, Pitch = NumberRange.new(2, 2) },
	-- Reward moments (RewardFeel, SummaryController; T188): short and quiet, so they never hide a footstep or an alarm.
	RewardPop = { Id = "rbxasset://sounds/switch.mp3", Volume = 0.4, Pitch = NumberRange.new(1.2, 1.2) },
	RewardCash = { Id = "rbxasset://sounds/switch.mp3", Volume = 0.6, Pitch = NumberRange.new(1.7, 1.7) },
	CameraStatic = {
		Id = "rbxassetid://9118013971",
		Volume = 0.6,
		Pitch = NumberRange.new(0.9, 1.15),
		MinDistance = 8,
		MaxDistance = 55,
	},
	FuseTrip = {
		Id = "rbxasset://sounds/switch.mp3",
		Volume = 1,
		Pitch = NumberRange.new(0.4, 0.45),
		MinDistance = 15,
		MaxDistance = 140,
	},
	PoseSettle = { Id = "rbxasset://sounds/switch.mp3", Volume = 0.35, Pitch = NumberRange.new(0.7, 0.8) },
	Taunt = { -- a posed thief's chirp: quiet, so only a guard nearby hears it
		Id = "rbxasset://sounds/volume_slider.ogg",
		Volume = 0.5,
		Pitch = NumberRange.new(1.3, 1.5),
		MinDistance = 6,
		MaxDistance = 35,
	},

	-- The thieves' helicopter in the intro (IntroCutscene), heard from the camera
	HeliRotor = {
		Id = "rbxassetid://18630771616",
		Volume = 0.8,
		Pitch = NumberRange.new(1, 1),
		Looped = true,
		MinDistance = 30,
		MaxDistance = 600,
	},

	-- The Thunderstorm round's rain, heard everywhere (TensionEvents). Creator Store "Rain seamless loop".
	-- Kept low, and muffled through walls (TensionEvents), so steps, torches and heartbeats stay louder.
	Rain = { Id = "rbxassetid://5828281985", Volume = 0.1, Pitch = NumberRange.new(1, 1), Looped = true },

	-- Loot coming off its stand, heard from where it happened (ArtifactService). Pro Sound Effects "Glass Breaks 5".
	GlassBreak = {
		Id = "rbxassetid://9114592509",
		Volume = 0.8,
		Pitch = NumberRange.new(0.95, 1.05),
		MinDistance = 12,
		MaxDistance = 90,
	},

	-- Background music (MusicClient, which scales it and swaps between the two). Both are APM Music from Roblox's licensed
	-- library, the same source as the "Tension" track they replace (T170): the lobby plays Tchaikovsky's "Waltz of the Flowers"
	-- (KPM Classical Series, 399 s), a round plays "Boombox Jazz" (164 s).
	Music = { Id = "rbxassetid://1842150565", Volume = 0.09, Pitch = NumberRange.new(1, 1), Looped = true },
	MusicRound = { Id = "rbxassetid://1842612641", Volume = 0.075, Pitch = NumberRange.new(1, 1), Looped = true },

	-- The museum alarm: loud, with MaxDistance reaching every wing (AlarmService, AlarmMuffle)
	Getaway = { -- heard by everyone, everywhere, while the thieves hold enough to win
		Id = "rbxassetid://131824351927349",
		Volume = 0.25,
		Pitch = NumberRange.new(1.35, 1.35),
		Looped = true,
	},
	Siren = {
		Id = "rbxassetid://131824351927349",
		Volume = 1,
		Pitch = NumberRange.new(1, 1),
		Looped = true,
		MinDistance = 30,
		MaxDistance = 450,
	},
} :: { [string]: Def }

-- The ambient bed for the exhibit standing in a bay, by exhibit id. Exhibits not listed here make no sound.
SoundBank.ExhibitAmbience = {
	GreatClockwork = "AmbientClockwork",
	AgeOfSteam = "AmbientSteam",
	GiantSquid = "AmbientWater",
	ShogunGarden = "AmbientWind",
} :: { [string]: string }

local rng = Random.new()

function SoundBank.Create(name: string, parent: Instance): Sound
	local def = SoundBank.Defs[name]
	assert(def, `SoundBank has no sound called {name}`)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = def.Id
	sound.Volume = def.Volume
	sound.PlaybackSpeed = rng:NextNumber(def.Pitch.Min, def.Pitch.Max)
	sound.Looped = def.Looped == true
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = def.MinDistance or DEFAULT_MIN
	sound.RollOffMaxDistance = def.MaxDistance or DEFAULT_MAX
	sound.Parent = parent
	CollectionService:AddTag(sound, ROUND_TAG)
	return sound
end

-- A sound that comes from a point in the world: an invisible anchored part holds it, and `ClearRound` removes both.
function SoundBank.CreateAt(name: string, position: Vector3): Sound
	local holder = Instance.new("Part")
	holder.Name = `Sound_{name}`
	holder.Size = Vector3.one
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CastShadow = false
	holder.Position = position
	holder.Parent = workspace
	CollectionService:AddTag(holder, ROUND_TAG)
	return SoundBank.Create(name, holder)
end

-- Plays a sound once from `parent` (a part for a 3D sound, or a gui or the SoundService for a flat one) and cleans it up.
function SoundBank.PlayOnce(name: string, parent: Instance): Sound
	local sound = SoundBank.Create(name, parent)
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	Debris:AddItem(sound, CLEANUP_AFTER)
	sound:Play()
	return sound
end

-- Removes every sound and sound holder a round made. Safe to call at any time, and when there is nothing to remove.
function SoundBank.ClearRound()
	for _, instance in CollectionService:GetTagged(ROUND_TAG) do
		instance:Destroy()
	end
end

return SoundBank
