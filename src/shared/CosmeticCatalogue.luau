--!strict
-- Pass and developer product IDs are specific to universe 10784536876.
-- PlayerDataService and MonetizationService use the same catalogue as LobbyShop.
-- A zero ID keeps the associated Robux prompt disabled.

export type Category = "Outfit" | "Flashlight" | "Flair" | "Hat" | "Trail" | "Emote"
export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary"

export type Item = {
	Id: string,
	Name: string,
	Category: Category,
	Price: number, -- Coins; 0 for the free default of a category, and for an item sold for Robux only
	ProductId: number?, -- the developer product that sells it for Robux
	Exclusive: boolean?, -- never drops from a Gem chest
	StartsAt: number?, -- UTC seconds; with EndsAt, a limited-time item
	EndsAt: number?,
	Rarity: Rarity?, -- every item but the free defaults has one (docs/SHOP_DESIGN.md)
	Default: boolean?, -- owned by everyone from the start
	VipOnly: boolean?, -- can only be bought (with Coins) by owners of the VIP pass
	Color: Color3, -- Outfit: the figure's body colour. Flashlight: the beam's tint. Flair: the ghost mist's tint.
	Handle: Color3?, -- Flashlight: the torch's casing. Trail: the colour it fades to.
	Shape: string?, -- Hat only: a shape in HatModel
	Effect: string?, -- Hat and Trail: a light or particle effect other players see in the lobby (LobbyCosmetics)
	Move: string?, -- Emote only: a move in Emotes
	Description: string,
}

export type Pass = { Key: string, Name: string, GamePassId: number, Description: string }
export type CoinPack = { Key: string, Name: string, ProductId: number, Coins: number, Badge: string? } -- Badge: a word on the card
-- Several items sold together. StartsAt and EndsAt (UTC seconds) make it a limited offer.
export type Bundle = {
	Id: string,
	Name: string,
	ItemIds: { string },
	ProductId: number,
	GemPrice: number?,
	Gems: number?, -- Gems that come with the items (a starter pack)
	StartsAt: number?,
	EndsAt: number?,
}

local CosmeticCatalogue = {}

-- Hats, trails and emotes are lobby wear: a round takes them off (see LobbyCosmetics), so they cannot change how it is won.
CosmeticCatalogue.Categories = { "Outfit", "Flashlight", "Flair", "Hat", "Trail", "Emote" } :: { Category }
CosmeticCatalogue.CategoryTitles = {
	Outfit = "Outfits",
	Flashlight = "Flashlights",
	Flair = "Ghost Flair",
	Hat = "Lobby Hats",
	Trail = "Lobby Trails",
	Emote = "Emotes",
}

-- Lowest first. `Duplicate` is the Gems paid for getting an item a player already owns.
CosmeticCatalogue.Rarities = {
	{ Name = "Common", Color = Color3.fromRGB(168, 173, 183), Duplicate = 50 },
	{ Name = "Uncommon", Color = Color3.fromRGB(95, 191, 106), Duplicate = 90 },
	{ Name = "Rare", Color = Color3.fromRGB(76, 155, 232), Duplicate = 150 },
	{ Name = "Epic", Color = Color3.fromRGB(166, 107, 224), Duplicate = 250 },
	{ Name = "Legendary", Color = Color3.fromRGB(232, 180, 76), Duplicate = 500 },
}

-- The default of each category, used when nothing (or something unknown) is equipped.
CosmeticCatalogue.Defaults = {
	Outfit = "Standard",
	Flashlight = "StandardIssue",
	Flair = "PaleMist",
	Hat = "BareHead",
	Trail = "NoTrail",
	Emote = "Wave",
} :: { [string]: string }

CosmeticCatalogue.Items = {
	-- Thief outfits: a body colour for the standard figure. Not worn in rounds: every thief is Standard Grey there (see
	-- ThiefOutfit).
	{
		Id = "Standard",
		Name = "Standard Grey",
		Category = "Outfit",
		Price = 0,
		Default = true,
		Color = Color3.fromRGB(150, 154, 162),
		Description = "The plain figure every thief wears",
	},
	{
		Id = "PhantomTuxedo",
		Name = "Phantom Tuxedo",
		Category = "Outfit",
		Price = 400,
		Rarity = "Uncommon",
		Color = Color3.fromRGB(30, 30, 38),
		Description = "Black tie for a night's work",
	},
	{
		Id = "MidnightStreetwear",
		Name = "Midnight Streetwear",
		Category = "Outfit",
		Price = 250,
		Rarity = "Common",
		Color = Color3.fromRGB(28, 40, 82),
		Description = "Deep navy, easy to move in",
	},
	{
		Id = "RoyalGold",
		Name = "Royal Gold",
		Category = "Outfit",
		Price = 900,
		Rarity = "Epic",
		VipOnly = true,
		Color = Color3.fromRGB(212, 175, 85),
		Description = "VIP only. Fit for the Royal Treasury",
	},

	-- Flashlight skins and beam tints: colour only, the beam's range and angle never change (see FlashlightService)
	{
		Id = "StandardIssue",
		Name = "Standard Issue",
		Category = "Flashlight",
		Price = 0,
		Default = true,
		Color = Color3.fromRGB(255, 237, 199),
		Handle = Color3.fromRGB(26, 26, 26),
		Description = "The torch you were handed",
	},
	{
		Id = "BrassVintage",
		Name = "Brass Vintage",
		Category = "Flashlight",
		Price = 300,
		Rarity = "Uncommon",
		Color = Color3.fromRGB(255, 214, 140),
		Handle = Color3.fromRGB(181, 140, 70),
		Description = "A warm amber beam in a brass case",
	},
	{
		Id = "UVViolet",
		Name = "UV Violet Beam",
		Category = "Flashlight",
		Price = 350,
		Rarity = "Uncommon",
		Color = Color3.fromRGB(176, 120, 255),
		Handle = Color3.fromRGB(46, 30, 78),
		Description = "A violet glow",
	},
	{
		Id = "EmeraldNightVision",
		Name = "Emerald Night-Vision",
		Category = "Flashlight",
		Price = 350,
		Rarity = "Uncommon",
		Color = Color3.fromRGB(120, 255, 160),
		Handle = Color3.fromRGB(20, 54, 36),
		Description = "A green beam, for looks only",
	},
	{
		Id = "SolarGold",
		Name = "Solar Gold",
		Category = "Flashlight",
		Price = 900,
		Rarity = "Epic",
		VipOnly = true,
		Color = Color3.fromRGB(255, 208, 96),
		Handle = Color3.fromRGB(212, 175, 85),
		Description = "VIP only. A golden beam in a gold case",
	},

	-- Ghost flair: the tint of the cold mist a caught thief spooks the exhibits with (see GhostService)
	{
		Id = "PaleMist",
		Name = "Pale Mist",
		Category = "Flair",
		Price = 0,
		Default = true,
		Color = Color3.fromRGB(190, 225, 245),
		Description = "A cold, pale puff",
	},
	{
		Id = "EmberGlow",
		Name = "Ember Glow",
		Category = "Flair",
		Price = 200,
		Rarity = "Common",
		Color = Color3.fromRGB(255, 150, 80),
		Description = "Smouldering orange",
	},
	{
		Id = "VioletHaunt",
		Name = "Violet Haunt",
		Category = "Flair",
		Price = 200,
		Rarity = "Common",
		Color = Color3.fromRGB(190, 140, 255),
		Description = "A purple haze",
	},
	{
		Id = "SpectralGreen",
		Name = "Spectral Green",
		Category = "Flair",
		Price = 250,
		Rarity = "Common",
		Color = Color3.fromRGB(140, 255, 190),
		Description = "The classic ghostly green",
	},
	{
		Id = "GoldDust",
		Name = "Gold Dust",
		Category = "Flair",
		Price = 600,
		Rarity = "Rare",
		VipOnly = true,
		Color = Color3.fromRGB(255, 215, 110),
		Description = "VIP only. A glittering cloud",
	},

	-- Lobby hats
	{
		Id = "BareHead",
		Name = "Bare Head",
		Category = "Hat",
		Price = 0,
		Default = true,
		Shape = "None",
		Color = Color3.fromRGB(150, 154, 162),
		Description = "No hat at all",
	},
	{
		Id = "CuratorsBeret",
		Name = "Curator's Beret",
		Category = "Hat",
		Price = 200,
		Rarity = "Common",
		Shape = "Beret",
		Color = Color3.fromRGB(150, 40, 52),
		Description = "Very artistic",
	},
	{
		Id = "TopHat",
		Name = "Top Hat",
		Category = "Hat",
		Price = 350,
		Rarity = "Uncommon",
		Shape = "Top",
		Color = Color3.fromRGB(28, 28, 34),
		Description = "For an evening opening",
	},
	{
		Id = "NightCap",
		Name = "Night Watch Cap",
		Category = "Hat",
		Price = 600,
		Rarity = "Rare",
		Shape = "Cap",
		Color = Color3.fromRGB(36, 58, 110),
		Description = "Borrowed from the night shift",
	},
	{
		Id = "PithHelmet",
		Name = "Pith Helmet",
		Category = "Hat",
		Price = 600,
		Rarity = "Rare",
		Shape = "Pith",
		Color = Color3.fromRGB(196, 170, 120),
		Description = "Straight from the Explorers wing",
	},
	{
		Id = "PharaohBand",
		Name = "Pharaoh's Band",
		Category = "Hat",
		Price = 950,
		Rarity = "Epic",
		Shape = "Band",
		Color = Color3.fromRGB(230, 186, 70),
		Description = "Not on loan",
	},
	{
		Id = "GildedLaurel",
		Name = "Gilded Laurel",
		Category = "Hat",
		Price = 2000,
		Rarity = "Legendary",
		Shape = "Laurel",
		Color = Color3.fromRGB(236, 196, 84),
		Description = "Leaves of gold",
	},
	{
		Id = "CuratorsCrown",
		Name = "Curator's Crown",
		Category = "Hat",
		Price = 0,
		Rarity = "Legendary",
		Shape = "Crown",
		ProductId = 3746002490,
		Exclusive = true,
		Color = Color3.fromRGB(240, 200, 90),
		Description = "The whole collection, on your head",
	},

	-- Lobby trails
	{
		Id = "NoTrail",
		Name = "No Trail",
		Category = "Trail",
		Price = 0,
		Default = true,
		Color = Color3.fromRGB(150, 154, 162),
		Description = "Leave no trace",
	},
	{
		Id = "ChalkTrail",
		Name = "Chalk Line",
		Category = "Trail",
		Price = 200,
		Rarity = "Common",
		Handle = Color3.fromRGB(150, 146, 136),
		Color = Color3.fromRGB(236, 232, 220),
		Description = "A chalky line behind you",
	},
	{
		Id = "BrassSparks",
		Name = "Brass Sparks",
		Category = "Trail",
		Price = 350,
		Rarity = "Uncommon",
		Handle = Color3.fromRGB(120, 84, 36),
		Color = Color3.fromRGB(212, 166, 76),
		Description = "Polished to a shine",
	},
	{
		Id = "MarbleDust",
		Name = "Marble Dust",
		Category = "Trail",
		Price = 600,
		Rarity = "Rare",
		Handle = Color3.fromRGB(110, 150, 190),
		Color = Color3.fromRGB(224, 221, 212),
		Description = "Fresh from the sculptor",
	},
	{
		Id = "LaserRed",
		Name = "Tripwire Red",
		Category = "Trail",
		Price = 950,
		Rarity = "Epic",
		Handle = Color3.fromRGB(90, 10, 20),
		Color = Color3.fromRGB(230, 60, 70),
		Description = "Looks dangerous, is not",
	},
	{
		Id = "RoyalSapphire",
		Name = "Royal Sapphire",
		Category = "Trail",
		Price = 2000,
		Rarity = "Legendary",
		Handle = Color3.fromRGB(236, 196, 84),
		Color = Color3.fromRGB(60, 110, 235),
		Description = "Deep jewel blue",
	},

	-- Emotes (the lobby)
	{
		Id = "Wave",
		Name = "Wave",
		Category = "Emote",
		Price = 0,
		Default = true,
		Move = "Wave",
		Color = Color3.fromRGB(150, 154, 162),
		Description = "A friendly hello",
	},
	{
		Id = "Salute",
		Name = "Guard Salute",
		Category = "Emote",
		Price = 200,
		Rarity = "Common",
		Move = "Salute",
		Color = Color3.fromRGB(96, 130, 190),
		Description = "All quiet, sir",
	},
	{
		Id = "Bow",
		Name = "Curator's Bow",
		Category = "Emote",
		Price = 600,
		Rarity = "Rare",
		Move = "Bow",
		Color = Color3.fromRGB(150, 40, 52),
		Description = "Thank you for visiting",
	},
	{
		Id = "Cheer",
		Name = "Victory Cheer",
		Category = "Emote",
		Price = 950,
		Rarity = "Epic",
		Move = "Cheer",
		Color = Color3.fromRGB(230, 186, 70),
		Description = "The loot is out",
	},
	{
		Id = "HeistDance",
		Name = "Grand Heist Dance",
		Category = "Emote",
		Price = 2000,
		Rarity = "Legendary",
		Move = "Dance",
		Color = Color3.fromRGB(232, 180, 76),
		Description = "You earned it",
	},

	-- Top-rarity beams
	{
		Id = "AuroraBeam",
		Name = "Aurora Beam",
		Category = "Flashlight",
		Price = 950,
		Rarity = "Epic",
		Handle = Color3.fromRGB(30, 60, 90),
		Color = Color3.fromRGB(110, 230, 220),
		Description = "Northern light in a torch",
	},
	{
		Id = "CrownJewel",
		Name = "Crown Jewel",
		Category = "Flashlight",
		Price = 2000,
		Rarity = "Legendary",
		Handle = Color3.fromRGB(236, 196, 84),
		Color = Color3.fromRGB(255, 120, 160),
		Description = "A ruby-set torch",
	},

	-- T186: rarer pieces. Epic and Legendary hats and trails carry an Effect everyone in the lobby can see.
	{
		Id = "StargazerHat",
		Name = "Stargazer's Hat",
		Category = "Hat",
		Price = 650,
		Rarity = "Rare",
		Shape = "Wizard",
		Color = Color3.fromRGB(70, 60, 160),
		Description = "It knows where the loot is",
	},
	{
		Id = "HeistHalo",
		Name = "Heist Halo",
		Category = "Hat",
		Price = 1100,
		Rarity = "Epic",
		Shape = "Halo",
		Effect = "Glow",
		Color = Color3.fromRGB(255, 214, 110),
		Description = "Innocent. Probably.",
	},
	{
		Id = "CinderCrown",
		Name = "Crown of Cinders",
		Category = "Hat",
		Price = 2400,
		Rarity = "Legendary",
		Shape = "Crown",
		Effect = "Flames",
		Color = Color3.fromRGB(255, 120, 40),
		Description = "Too hot to steal",
	},
	{
		Id = "PrismRibbon",
		Name = "Prism Ribbon",
		Category = "Trail",
		Price = 1150,
		Rarity = "Epic",
		Effect = "Rainbow",
		Color = Color3.fromRGB(255, 90, 120),
		Handle = Color3.fromRGB(90, 120, 255),
		Description = "Every colour of the night",
	},
	{
		Id = "Ghostfire",
		Name = "Ghostfire",
		Category = "Trail",
		Price = 2300,
		Rarity = "Legendary",
		Effect = "Sparks",
		Color = Color3.fromRGB(120, 255, 200),
		Handle = Color3.fromRGB(110, 40, 190),
		Description = "Cold green flames, hot purple smoke",
	},
	{
		Id = "GoldRush",
		Name = "Gold Rush",
		Category = "Trail",
		Price = 2400,
		Rarity = "Legendary",
		Effect = "Coins",
		Color = Color3.fromRGB(255, 210, 80),
		Handle = Color3.fromRGB(200, 120, 30),
		Description = "Leaves a little fortune behind",
	},
	{
		Id = "BloodMoon",
		Name = "Blood Moon",
		Category = "Flashlight",
		Price = 700,
		Rarity = "Rare",
		Color = Color3.fromRGB(235, 50, 60),
		Handle = Color3.fromRGB(90, 14, 24),
		Description = "A crimson beam from a red moon",
	},
	{
		Id = "CryoBeam",
		Name = "Cryo Beam",
		Category = "Flashlight",
		Price = 1050,
		Rarity = "Epic",
		Color = Color3.fromRGB(170, 235, 255),
		Handle = Color3.fromRGB(60, 110, 160),
		Description = "Frost on the glass, ice in the light",
	},
	{
		Id = "Supernova",
		Name = "Supernova",
		Category = "Flashlight",
		Price = 2500,
		Rarity = "Legendary",
		Color = Color3.fromRGB(255, 246, 214),
		Handle = Color3.fromRGB(236, 196, 84),
		Description = "A star in your hand",
	},
	{
		Id = "MuscleFlex",
		Name = "Muscle Flex",
		Category = "Emote",
		Price = 650,
		Rarity = "Rare",
		Move = "Flex",
		Color = Color3.fromRGB(210, 90, 60),
		Description = "Lift the loot, show the guns",
	},
	{
		Id = "VictorySpin",
		Name = "Victory Spin",
		Category = "Emote",
		Price = 1050,
		Rarity = "Epic",
		Move = "Spin",
		Color = Color3.fromRGB(120, 200, 255),
		Description = "Round and round with the haul",
	},
} :: { Item }

-- Keep the original collection intact. After-hours pieces only appear in the direct shop.
local afterHours = {
	{
		Id = "CountdownCrown",
		Name = "Midnight Countdown Crown",
		Category = "Hat",
		Price = 3000,
		Rarity = "Legendary",
		Exclusive = true,
		StartsAt = 1797292800, -- 15 December 2026
		EndsAt = 1798761600, -- until 1 January 2027, UTC
		Shape = "Crown",
		Effect = "Confetti",
		Color = Color3.fromRGB(235, 235, 245),
		Description = "Gone at midnight on New Year's Eve",
	},
	{
		Id = "ConfettiBurst",
		Name = "Confetti Burst",
		Category = "Trail",
		Price = 1200,
		Rarity = "Epic",
		Exclusive = true,
		StartsAt = 1797292800, -- 15 December 2026
		EndsAt = 1798761600, -- until 1 January 2027, UTC
		Effect = "Confetti",
		Color = Color3.fromRGB(255, 120, 200),
		Handle = Color3.fromRGB(80, 200, 255),
		Description = "A party that follows you",
	},
	{
		Id = "SeaGlass",
		Name = "Sea Glass",
		Category = "Flair",
		Price = 250,
		Rarity = "Uncommon",
		Exclusive = true,
		Color = Color3.fromRGB(90, 216, 240),
		Description = "Cool blue mist from the ocean wing",
	},
	{
		Id = "RoseQuartz",
		Name = "Rose Quartz",
		Category = "Flair",
		Price = 600,
		Rarity = "Rare",
		Exclusive = true,
		Color = Color3.fromRGB(255, 123, 175),
		Description = "A blush of pink from the gem vault",
	},
	{
		Id = "BlueHour",
		Name = "Blue Hour",
		Category = "Flair",
		Price = 1150,
		Rarity = "Epic",
		Exclusive = true,
		Color = Color3.fromRGB(53, 91, 231),
		Description = "Midnight mist in deep cobalt",
	},
	{
		Id = "PortersCap",
		Name = "Porter's Cap",
		Category = "Hat",
		Price = 200,
		Rarity = "Common",
		Exclusive = true,
		Shape = "Cap",
		Color = Color3.fromRGB(53, 124, 131),
		Description = "A teal cap from the coat check",
	},
	{
		Id = "StudioBeret",
		Name = "Studio Beret",
		Category = "Hat",
		Price = 500,
		Rarity = "Rare",
		Exclusive = true,
		Shape = "Beret",
		Color = Color3.fromRGB(236, 108, 42),
		Description = "A splash of vermilion from the paint room",
	},
	{
		Id = "BronzeLaurel",
		Name = "Bronze Laurel",
		Category = "Hat",
		Price = 1000,
		Rarity = "Epic",
		Exclusive = true,
		Shape = "Laurel",
		Color = Color3.fromRGB(90, 191, 155),
		Description = "A victor's wreath in weathered bronze",
	},
	{
		Id = "Papyrus",
		Name = "Papyrus",
		Category = "Trail",
		Price = 300,
		Rarity = "Uncommon",
		Exclusive = true,
		Handle = Color3.fromRGB(87, 66, 110),
		Color = Color3.fromRGB(255, 243, 166),
		Description = "Parchment fading to ink",
	},
	{
		Id = "KilnGlow",
		Name = "Kiln Glow",
		Category = "Trail",
		Price = 650,
		Rarity = "Rare",
		Exclusive = true,
		Handle = Color3.fromRGB(201, 31, 74),
		Color = Color3.fromRGB(255, 181, 40),
		Description = "Molten amber cooling to cherry red",
	},
	{
		Id = "PolarLights",
		Name = "Polar Lights",
		Category = "Trail",
		Price = 1250,
		Rarity = "Epic",
		Exclusive = true,
		Handle = Color3.fromRGB(131, 60, 246),
		Color = Color3.fromRGB(58, 250, 197),
		Description = "A ribbon of mint and violet",
	},
	{
		Id = "StarlightTrail",
		Name = "Starlight Trail",
		Category = "Trail",
		Price = 0,
		Rarity = "Legendary",
		ProductId = 3746423164,
		Exclusive = true,
		Handle = Color3.fromRGB(66, 53, 213),
		Color = Color3.fromRGB(235, 249, 255),
		Description = "Silver light fading to deep indigo",
	},
	{
		Id = "ImperialJade",
		Name = "Imperial Jade",
		Category = "Hat",
		Price = 0,
		Rarity = "Legendary",
		ProductId = 3746423299,
		Exclusive = true,
		Shape = "Crown",
		Color = Color3.fromRGB(16, 185, 118),
		Description = "A jade crown for the lobby",
	},
} :: { Item }

-- Robux game passes. Check ownership with MarketplaceService:UserOwnsGamePassAsync (MonetizationService).
CosmeticCatalogue.Passes = {
	{
		Key = "VIP",
		Name = "VIP",
		GamePassId = 2120366088,
		Description = "Unlocks the VIP-only cosmetics and a gold VIP tag in the lobby",
	},
	{
		Key = "2xCoins",
		Name = "2x Gems",
		GamePassId = 2123632299,
		Description = "Double Gems from every round",
	},
	{
		Key = "RoleGuarantee",
		Name = "Role Guarantee",
		GamePassId = 2120647877,
		Description = "Choose to guard or steal: guaranteed when there is room",
	},
} :: { Pass }

-- Robux developer products that give Gems (`Coins` in code). Handled by the one ProcessReceipt in MonetizationService.
CosmeticCatalogue.CoinPacks = {
	{ Key = "Small", Name = "Pile of Gems", ProductId = 3746002213, Coins = 500 },
	{ Key = "Medium", Name = "Bag of Gems", ProductId = 3746002322, Coins = 1500, Badge = "POPULAR" },
	{ Key = "Large", Name = "Chest of Gems", ProductId = 3746002415, Coins = 4000 },
	-- T187: the top of the ladder, each step more Gems for the Robux. ProductId 0 until the owner makes the product.
	{ Key = "Huge", Name = "Mountain of Gems", ProductId = 0, Coins = 10000, Badge = "GOOD VALUE" },
	{ Key = "Vault", Name = "Vault of Gems", ProductId = 0, Coins = 25000, Badge = "BEST VALUE" },
} :: { CoinPack }

CosmeticCatalogue.Bundles = {
	{
		Id = "NightShift",
		Name = "Night Shift",
		ItemIds = { "NightCap", "ChalkTrail", "Salute" },
		ProductId = 3746002466,
		GemPrice = 700,
	},
	-- T187: Robux-only sets of pieces that are also in the chests; ProductId 0 until the owner makes the product.
	-- Fixed contents, nothing random.
	{
		Id = "RookiePack",
		Name = "Rookie Thief",
		ItemIds = { "StargazerHat", "BloodMoon", "MuscleFlex" },
		ProductId = 0,
		Gems = 3000,
	},
	{
		Id = "TorchSet",
		Name = "Torch Collection",
		ItemIds = { "BloodMoon", "CryoBeam", "Supernova" },
		ProductId = 0,
	},
	{
		Id = "LegendSet",
		Name = "Legend Showcase",
		ItemIds = { "CinderCrown", "Ghostfire", "GoldRush" },
		ProductId = 0,
	},
	{
		Id = "NewYearBundle",
		Name = "New Year",
		ItemIds = { "CountdownCrown", "ConfettiBurst" },
		ProductId = 0,
		StartsAt = 1797292800,
		EndsAt = 1798761600,
	},
} :: { Bundle }

-- Whether an offer is on at `now` (UTC seconds). The server asks with os.time(); a client only draws the countdown.
function CosmeticCatalogue.IsOpen(offer: { StartsAt: number?, EndsAt: number? }, now: number): boolean
	return now >= (offer.StartsAt or 0) and now < (offer.EndsAt or math.huge)
end

CosmeticCatalogue.ShopItems = table.clone(CosmeticCatalogue.Items)
for _, item in afterHours do
	table.insert(CosmeticCatalogue.ShopItems, item)
end

local itemsById: { [string]: Item } = {}
for _, item in CosmeticCatalogue.ShopItems do
	assert(not itemsById[item.Id], `Duplicate cosmetic id {item.Id}`)
	itemsById[item.Id] = item
end

function CosmeticCatalogue.Get(id: unknown): Item?
	return if typeof(id) == "string" then itemsById[id] else nil
end

-- The item with that id if it belongs to `category`, else the category's default. Never nil.
function CosmeticCatalogue.Resolve(id: unknown, category: Category): Item
	local item = CosmeticCatalogue.Get(id)
	if item and item.Category == category then
		return item
	end
	return itemsById[CosmeticCatalogue.Defaults[category]]
end

function CosmeticCatalogue.Rarity(name: string?): { Name: string, Color: Color3, Duplicate: number }?
	for _, rarity in CosmeticCatalogue.Rarities do
		if rarity.Name == name then
			return rarity
		end
	end
	return nil
end

-- The Gems paid for getting `item` a second time.
function CosmeticCatalogue.DuplicateValue(item: Item): number
	local rarity = CosmeticCatalogue.Rarity(item.Rarity)
	return if rarity then rarity.Duplicate else 0
end

function CosmeticCatalogue.GetBundle(id: unknown): Bundle?
	for _, bundle in CosmeticCatalogue.Bundles do
		if bundle.Id == id then
			return bundle
		end
	end
	return nil
end

function CosmeticCatalogue.GetPack(productId: number): CoinPack?
	for _, pack in CosmeticCatalogue.CoinPacks do
		if pack.ProductId ~= 0 and pack.ProductId == productId then
			return pack
		end
	end
	return nil
end

return CosmeticCatalogue
