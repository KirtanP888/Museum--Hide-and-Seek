--!strict
-- The rotating exhibits: what their signs say and how they are lit. Id is the name of the model in
-- ReplicatedStorage.Exhibits. Key lights the front, Back the far side.

export type Exhibit = {
	Id: string,
	Name: string,
	Theme: string,
	Blurb: string,
	Key: Color3,
	Back: Color3,
	Brightness: number,
}

local function exhibit(
	id: string,
	name: string,
	theme: string,
	key: string,
	back: string,
	brightness: number,
	blurb: string
): Exhibit
	return {
		Id = id,
		Name = name,
		Theme = theme,
		Blurb = blurb,
		Key = Color3.fromHex(key),
		Back = Color3.fromHex(back),
		Brightness = brightness,
	}
end

local ExhibitCatalogue: { Exhibit } = {
	exhibit(
		"TyrantKing",
		"The Tyrant King",
		"Age of Dinosaurs",
		"#FFE2B4",
		"#7FB4A0",
		4,
		"Twelve metres of hunter, mounted mid-stride among the cycads of the late Cretaceous."
	),
	exhibit(
		"SunPharaoh",
		"Tomb of the Sun Pharaoh",
		"Ancient Egypt",
		"#FFC873",
		"#FF8C42",
		4,
		"A painted chamber opened for the first time in three thousand years, its guardians still at their posts."
	),
	exhibit(
		"LunarLanding",
		"One Small Step",
		"Space Exploration",
		"#F4F8FF",
		"#6F8FD8",
		5,
		"A lander, a rover and a set of footprints that no wind will ever blow away."
	),
	exhibit(
		"GreatClockwork",
		"The Great Clockwork",
		"Time and Machines",
		"#FFD08A",
		"#C9793A",
		4,
		"Step inside a tower clock. Every wheel here turns, and every one of them is needed."
	),
	exhibit(
		"AmethystGeode",
		"Heart of Amethyst",
		"Minerals and Crystals",
		"#E9D2FF",
		"#8A5CFF",
		4,
		"A cavity in cooling lava, filled one grain at a time for a hundred million years."
	),
	exhibit(
		"GiantSquid",
		"Giant of the Deep",
		"The Ocean",
		"#A9DCFF",
		"#2F6FB8",
		4,
		"Two creatures that meet only in the dark: the giant squid and the whale that hunts it."
	),
	exhibit(
		"ShogunGarden",
		"Garden of the Shogun",
		"Feudal Japan",
		"#FFE7D6",
		"#FF9FB4",
		4,
		"Armour, blossom and raked gravel: a warrior's house on the one quiet day of spring."
	),
	exhibit(
		"FirstFlight",
		"Twelve Seconds",
		"History of Flight",
		"#FFF0D2",
		"#9CC4E8",
		4,
		"Spruce, muslin and bicycle chain. The first flight was shorter than this hall."
	),
	exhibit(
		"AgeOfSteam",
		"The Age of Steam",
		"Railways",
		"#FFD9A6",
		"#E0703A",
		4,
		"An express locomotive at the platform, boiler hot and ninety tonnes of it ready to move."
	),
	exhibit(
		"TerracottaArmy",
		"The Silent Army",
		"Imperial China",
		"#FFCB94",
		"#B4643C",
		4,
		"Buried in ranks to guard an emperor, and no two faces alike."
	),
	exhibit(
		"SeaWolves",
		"Sea Wolves",
		"The Viking Age",
		"#FFE0B0",
		"#5E86A8",
		4,
		"A longship drawn up on the shingle: shallow enough for rivers, strong enough for an ocean."
	),
	exhibit(
		"JaguarTemple",
		"Temple of the Jaguar",
		"The Maya",
		"#FFE9B8",
		"#5FA86A",
		4,
		"The forest kept this stairway hidden for a thousand years. It has not let go of it yet."
	),
	exhibit(
		"InventorsDream",
		"The Inventor's Dream",
		"Renaissance Workshop",
		"#FFD9A0",
		"#D08A4A",
		4,
		"Wings, screws and wheels from notebooks five centuries ahead of their time."
	),
	exhibit(
		"CodeOfLife",
		"The Code of Life",
		"Human Biology",
		"#EAF6FF",
		"#4FC3C8",
		4,
		"Three billion letters, written in an alphabet of four, coiled in every cell you have."
	),
	exhibit(
		"RestlessEarth",
		"Restless Earth",
		"Volcanoes",
		"#FFD2B0",
		"#FF5A1F",
		4,
		"A mountain cut open from crater to chamber, to show what the ground is floating on."
	),
}

return ExhibitCatalogue
