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
