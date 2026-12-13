--!strict
-- Everything the lobby shop sells, in one place: cosmetics (priced in Coins), the two Robux game passes and the Robux Coin
-- Packs. Read by PlayerDataService and MonetizationService (server) and LobbyShop (client). Everything here is cosmetic:
-- no item changes speed, stealth, vision range, beam size or anything else that decides a round.
--
-- PLACE OWNER: paste the real ids from the Creator Dashboard (Monetization) into the three places marked `PASTE ID`.
-- An id of 0 means "not for sale yet": the shop shows the button greyed out and nothing is ever prompted.

export type Category = "Outfit" | "Flashlight" | "Flair"

export type Item = {
	Id: string,
	Name: string,
	Category: Category,
	Price: number, -- Coins; 0 for the free default of a category
	Default: boolean?, -- owned by everyone from the start
	VipOnly: boolean?, -- can only be bought (with Coins) by owners of the VIP pass
	Color: Color3, -- Outfit: the figure's body colour. Flashlight: the beam's tint. Flair: the ghost mist's tint.
	Handle: Color3?, -- Flashlight only: the torch's casing
	Description: string,
}

export type Pass = { Key: string, Name: string, GamePassId: number, Description: string }
export type CoinPack = { Key: string, Name: string, ProductId: number, Coins: number }

local CosmeticCatalogue = {}

CosmeticCatalogue.Categories = { "Outfit", "Flashlight", "Flair" } :: { Category }
CosmeticCatalogue.CategoryTitles = { Outfit = "Outfits", Flashlight = "Flashlights", Flair = "Ghost Flair" }

-- The default of each category, used when nothing (or something unknown) is equipped.
CosmeticCatalogue.Defaults =
	{ Outfit = "Standard", Flashlight = "StandardIssue", Flair = "PaleMist" } :: { [string]: string }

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
		Color = Color3.fromRGB(30, 30, 38),
		Description = "Black tie for a night's work",
	},
	{
		Id = "MidnightStreetwear",
		Name = "Midnight Streetwear",
		Category = "Outfit",
		Price = 250,
		Color = Color3.fromRGB(28, 40, 82),
		Description = "Deep navy, easy to move in",
	},
	{
		Id = "RoyalGold",
		Name = "Royal Gold",
		Category = "Outfit",
		Price = 900,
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
		Color = Color3.fromRGB(255, 214, 140),
		Handle = Color3.fromRGB(181, 140, 70),
		Description = "A warm amber beam in a brass case",
	},
	{
		Id = "UVViolet",
		Name = "UV Violet Beam",
		Category = "Flashlight",
		Price = 350,
		Color = Color3.fromRGB(176, 120, 255),
		Handle = Color3.fromRGB(46, 30, 78),
		Description = "A violet glow",
	},
	{
		Id = "EmeraldNightVision",
		Name = "Emerald Night-Vision",
		Category = "Flashlight",
		Price = 350,
		Color = Color3.fromRGB(120, 255, 160),
		Handle = Color3.fromRGB(20, 54, 36),
		Description = "A green beam, for looks only",
	},
	{
		Id = "SolarGold",
		Name = "Solar Gold",
		Category = "Flashlight",
		Price = 900,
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
		Color = Color3.fromRGB(255, 150, 80),
		Description = "Smouldering orange",
	},
	{
		Id = "VioletHaunt",
		Name = "Violet Haunt",
		Category = "Flair",
		Price = 200,
		Color = Color3.fromRGB(190, 140, 255),
		Description = "A purple haze",
	},
	{
		Id = "SpectralGreen",
		Name = "Spectral Green",
		Category = "Flair",
		Price = 250,
		Color = Color3.fromRGB(140, 255, 190),
		Description = "The classic ghostly green",
	},
	{
		Id = "GoldDust",
		Name = "Gold Dust",
		Category = "Flair",
		Price = 600,
		VipOnly = true,
		Color = Color3.fromRGB(255, 215, 110),
		Description = "VIP only. A glittering cloud",
	},
} :: { Item }

-- Robux game passes. Check ownership with MarketplaceService:UserOwnsGamePassAsync (MonetizationService).
CosmeticCatalogue.Passes = {
	{
		Key = "VIP",
		Name = "VIP",
		GamePassId = 0, -- PASTE ID: the VIP game pass id from the Creator Dashboard
		Description = "Unlocks the VIP-only cosmetics and a gold VIP tag in the lobby",
	},
	{
		Key = "2xCoins",
		Name = "2x Tokens",
		GamePassId = 0, -- PASTE ID: the 2x Coins game pass id
		Description = "Double Tokens from every round",
	},
} :: { Pass }

-- Robux developer products that give Tokens (`Coins` in code). Handled by the one ProcessReceipt in MonetizationService.
CosmeticCatalogue.CoinPacks = {
	{ Key = "Small", Name = "Pile of Tokens", ProductId = 0, Coins = 500 }, -- PASTE ID: the small pack's product id
	{ Key = "Medium", Name = "Bag of Tokens", ProductId = 0, Coins = 1500 }, -- PASTE ID: the medium pack's product id
	{ Key = "Large", Name = "Chest of Tokens", ProductId = 0, Coins = 4000 }, -- PASTE ID: the large pack's product id
} :: { CoinPack }

local itemsById: { [string]: Item } = {}
for _, item in CosmeticCatalogue.Items do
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

function CosmeticCatalogue.GetPack(productId: number): CoinPack?
	for _, pack in CosmeticCatalogue.CoinPacks do
		if pack.ProductId ~= 0 and pack.ProductId == productId then
			return pack
		end
	end
	return nil
end

return CosmeticCatalogue
