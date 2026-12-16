-- Run with `lune run tests/catalogue`: the shop catalogue and the chests hold together.
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")

local function load(path: string, environment: { [string]: any }): any
	return luau.load(fs.readFile(path), { environment = environment, injectGlobals = true })()
end

local Catalogue = load("src/shared/CosmeticCatalogue.luau", { Color3 = roblox.Color3 })
local Chests = load("src/shared/ChestCatalogue.luau", {
	game = {
		GetService = function()
			return { CosmeticCatalogue = Catalogue }
		end,
	},
	require = function(module: any)
		return module
	end,
})

for _, item in Catalogue.ShopItems do
	if item.Default then
		assert(item.Price == 0, `{item.Id}: a default is free`)
	else
		assert(item.Price > 0 or item.ProductId ~= nil, `{item.Id} cannot be bought`)
		assert(Catalogue.Rarity(item.Rarity), `{item.Id} has no valid rarity`)
	end
	assert(table.find(Catalogue.Categories, item.Category), `{item.Id} is in no category`)
	if item.Category == "Hat" then
		assert(item.Shape, `{item.Id} has no shape`)
	elseif item.Category == "Emote" then
		assert(item.Move, `{item.Id} has no move`)
	end
end
-- Direct offers have a single route to ownership. The two reserved IDs can stay zero until launch.
local direct = {
	SeaGlass = 250,
	RoseQuartz = 600,
	BlueHour = 1150,
	PortersCap = 200,
	StudioBeret = 500,
	BronzeLaurel = 1000,
	Papyrus = 300,
	KilnGlow = 650,
	PolarLights = 1250,
	StarlightTrail = 0,
	ImperialJade = 0,
}
for id, price in direct do
	local item = assert(Catalogue.Get(id), id)
	assert(table.find(Catalogue.ShopItems, item) and not table.find(Catalogue.Items, item), id)
	assert(not item.Default and item.Exclusive and item.Price == price, id)
	if price == 0 then
		assert(type(item.ProductId) == "number" and item.ProductId >= 0, id)
	else
		assert(item.ProductId == nil, id)
	end
	if item.Category == "Trail" then
		assert(item.Handle, id)
	end
end

for _, category in Catalogue.Categories do
	assert(Catalogue.Get(Catalogue.Defaults[category]), `{category} has no default`)
	assert(Catalogue.CategoryTitles[category], `{category} has no title`)
end
for _, bundle in Catalogue.Bundles do
	assert(#bundle.ItemIds > 0, `bundle {bundle.Id} is empty`)
	for _, id in bundle.ItemIds do
		local item = Catalogue.Get(id)
		assert(item and not item.Default and not item.VipOnly, `bundle {bundle.Id} cannot sell {id}`)
	end
end

assert(Catalogue.IsOpen({}, 5), "an offer with no window is always on")
assert(not Catalogue.IsOpen({ StartsAt = 10 }, 9) and Catalogue.IsOpen({ StartsAt = 10 }, 10))
assert(Catalogue.IsOpen({ EndsAt = 10 }, 9) and not Catalogue.IsOpen({ EndsAt = 10 }, 10))

-- Every chest, rolled many times, comes out as its odds say
local ROLLS = 40000
local seed = 0
local function nextRandom(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end
for _, chest in Chests.Chests do
	local total = 0
	for rarity, weight in chest.Weights do
		total += weight
		assert(#Chests.Pool(chest, rarity, 0) >= 4, `{chest.Id}: fewer than 4 {rarity} items`)
	end
	assert(total == 100, `{chest.Id}: the odds add to {total}`)
	local counts = {}
	for _ = 1, ROLLS do
		local item = Chests.Roll(chest, 0, nextRandom(), nextRandom())
		counts[item.Rarity] = (counts[item.Rarity] or 0) + 1
		assert(not item.VipOnly and not item.Default, `{chest.Id} gave {item.Id}`)
		assert(chest.Exclusives or not item.Exclusive, `{chest.Id} gave the exclusive {item.Id}`)
	end
	for _, rarity in Catalogue.Rarities do
		local share = 100 * (counts[rarity.Name] or 0) / ROLLS
		local stated = chest.Weights[rarity.Name] or 0
		assert(math.abs(share - stated) < 1.5, `{chest.Id} {rarity.Name}: {share}% rolled, {stated}% stated`)
	end
end

print("catalogue OK")

-- T186: the rarer pieces
local newPieces = {
	StargazerHat = { "Hat", "Rare" },
	HeistHalo = { "Hat", "Epic" },
	CinderCrown = { "Hat", "Legendary" },
	PrismRibbon = { "Trail", "Epic" },
	Ghostfire = { "Trail", "Legendary" },
	GoldRush = { "Trail", "Legendary" },
	BloodMoon = { "Flashlight", "Rare" },
	CryoBeam = { "Flashlight", "Epic" },
	Supernova = { "Flashlight", "Legendary" },
	MuscleFlex = { "Emote", "Rare" },
	VictorySpin = { "Emote", "Epic" },
	CountdownCrown = { "Hat", "Legendary" },
	ConfettiBurst = { "Trail", "Epic" },
}
local effects = { Glow = true, Flames = true, Confetti = true, Rainbow = true, Sparks = true, Coins = true }
local floorPrice = { Rare = 600, Epic = 950, Legendary = 2000 }
for id, kind in newPieces do
	local item = assert(Catalogue.Get(id), id)
	assert(item.Category == kind[1] and item.Rarity == kind[2], `{id}: category or rarity`)
	assert(item.Price >= floorPrice[item.Rarity], `{id}: a {item.Rarity} costs at least {floorPrice[item.Rarity]}`)
	assert(not item.VipOnly and item.ProductId == nil, id)
	if item.Effect then
		assert(effects[item.Effect], `{id}: unknown effect {item.Effect}`)
	end
	-- Epic and Legendary hats and trails show something others can see
	if (item.Category == "Hat" or item.Category == "Trail") and item.Rarity ~= "Rare" then
		assert(item.Effect, `{id} has no effect`)
	end
	-- A limited piece is a direct offer with a window; the rest are in the chests
	local limited = item.EndsAt ~= nil
	assert((table.find(Catalogue.Items, item) == nil) == limited, `{id}: limited pieces are direct offers only`)
	if limited then
		assert(item.Exclusive and item.StartsAt and item.EndsAt > item.StartsAt, id)
	end
end
-- every chest rarity still has pieces to give while a limited offer is open or closed
for _, chest in Chests.Chests do
	for rarity in chest.Weights do
		assert(#Chests.Pool(chest, rarity, 1798000000) > 0, `{chest.Id} has no {rarity}`)
		assert(#Chests.Pool(chest, rarity, 1900000000) > 0, `{chest.Id} has no {rarity} after the offer`)
	end
end
-- a closed limited offer cannot come out of a chest or be on sale
local crown = assert(Catalogue.Get("CountdownCrown"))
assert(Catalogue.IsOpen(crown, 1798000000) and not Catalogue.IsOpen(crown, 1900000000))
print("T186 catalogue ok")

-- T187: the Gem pack ladder and the new Robux sets
local last, keys = 0, {}
for _, pack in Catalogue.CoinPacks do
	assert(pack.Coins > last, `{pack.Key}: each pack gives more Gems than the one before`)
	assert(not keys[pack.Key] and pack.ProductId >= 0, pack.Key)
	last, keys[pack.Key] = pack.Coins, true
end
assert(Catalogue.CoinPacks[#Catalogue.CoinPacks].Badge == "BEST VALUE", "the top pack carries the best-value badge")
for id, gems in { RookiePack = 3000, TorchSet = 0, LegendSet = 0, NewYearBundle = 0 } do
	local bundle = assert(Catalogue.GetBundle(id), id)
	assert(bundle.GemPrice == nil, `{id} is Robux only`)
	assert((bundle.Gems or 0) == gems, id)
	assert(bundle.ProductId == 0 or bundle.ProductId > 0, id)
	local owned = {}
	for _, itemId in bundle.ItemIds do
		assert(not owned[itemId], `{id} lists {itemId} twice`)
		owned[itemId] = true
		-- only looks and Gems: every item is a cosmetic of a category with no effect on a round
		assert(Catalogue.Get(itemId).Category ~= nil)
	end
end
local newYear = assert(Catalogue.GetBundle("NewYearBundle"))
assert(
	newYear.StartsAt and newYear.EndsAt and not Catalogue.IsOpen(newYear, newYear.EndsAt),
	"the New Year bundle ends"
)
print("T187 catalogue ok")
