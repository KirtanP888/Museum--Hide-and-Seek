-- Run with `lune run tests/catalogue`: the shop catalogue holds together.
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")

local Catalogue = luau.load(fs.readFile("src/shared/CosmeticCatalogue.luau"), {
	environment = { Color3 = roblox.Color3 },
	injectGlobals = true,
})()

local RARITIES = { Common = true, Uncommon = true, Rare = true, Epic = true, Legendary = true }

for _, item in Catalogue.Items do
	if item.Default then
		assert(item.Price == 0, `{item.Id}: a default is free`)
	else
		assert(item.Price > 0, `{item.Id} has no price`)
		assert(RARITIES[item.Rarity], `{item.Id} has no valid rarity`)
	end
	assert(table.find(Catalogue.Categories, item.Category), `{item.Id} is in no category`)
end
for _, category in Catalogue.Categories do
	assert(Catalogue.Get(Catalogue.Defaults[category]), `{category} has no default`)
end
for _, bundle in Catalogue.Bundles do
	for _, id in bundle.ItemIds do
		assert(Catalogue.Get(id), `bundle {bundle.Id} sells an unknown item {id}`)
	end
end

assert(Catalogue.IsOpen({}, 5), "an offer with no window is always on")
assert(not Catalogue.IsOpen({ StartsAt = 10 }, 9) and Catalogue.IsOpen({ StartsAt = 10 }, 10))
assert(Catalogue.IsOpen({ EndsAt = 10 }, 9) and not Catalogue.IsOpen({ EndsAt = 10 }, 10))

print("catalogue OK")
