--!strict
-- The cosmetic chests: what each costs, the chance of each rarity and what can come out. The server rolls (ChestService);
-- the shop reads the same numbers to show the odds before anything is paid. There is no pity rule, so the odds shown are
-- exactly the odds rolled. Numbers are from docs/SHOP_DESIGN.md.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticCatalogue = require(ReplicatedStorage.CosmeticCatalogue)

export type Chest = {
	Id: string,
	Name: string,
	Price: number, -- Gems; 0 for a Robux chest
	ProductId: number?, -- the developer product of a Robux chest
	Exclusives: boolean?, -- can hold exclusive items
	Weights: { [string]: number }, -- percent by rarity, adding to 100
}

local ChestCatalogue = {}

ChestCatalogue.Chests = {
	{ Id = "Bronze", Name = "Bronze Crate", Price = 300, Weights = { Common = 70, Uncommon = 22, Rare = 7, Epic = 1 } },
	{
		Id = "Silver",
		Name = "Silver Case",
		Price = 700,
		Weights = { Common = 35, Uncommon = 35, Rare = 22, Epic = 7, Legendary = 1 },
	},
	{
		Id = "Gold",
		Name = "Gold Vault",
		Price = 1500,
		Weights = { Uncommon = 35, Rare = 40, Epic = 20, Legendary = 5 },
	},
	{
		Id = "Royal",
		Name = "Royal Chest",
		Price = 0,
		ProductId = 0, -- PASTE ID: the Royal Chest's product id (99 Robux)
		Exclusives = true,
		Weights = { Rare = 50, Epic = 35, Legendary = 15 },
	},
} :: { Chest }

function ChestCatalogue.Get(id: unknown): Chest?
	for _, chest in ChestCatalogue.Chests do
		if chest.Id == id then
			return chest
		end
	end
	return nil
end

-- The items of one rarity a chest can give at `now` (UTC seconds). VIP-only items come with the pass, never from a chest.
function ChestCatalogue.Pool(chest: Chest, rarity: string, now: number): { CosmeticCatalogue.Item }
	local pool = {}
	for _, item in CosmeticCatalogue.Items do
		if
			item.Rarity == rarity
			and not item.VipOnly
			and (chest.Exclusives or not item.Exclusive)
			and CosmeticCatalogue.IsOpen(item, now)
		then
			table.insert(pool, item)
		end
	end
	return pool
end

-- One rarity by its weight, then one item of it with equal chance. The random numbers are from 0 up to 1.
function ChestCatalogue.Roll(chest: Chest, now: number, rarityRoll: number, itemRoll: number): CosmeticCatalogue.Item
	local at = rarityRoll * 100
	local chosen = nil
	for _, rarity in CosmeticCatalogue.Rarities do
		local weight = chest.Weights[rarity.Name]
		if weight then
			chosen = rarity.Name
			at -= weight
			if at < 0 then
				break
			end
		end
	end
	local pool = ChestCatalogue.Pool(chest, chosen :: string, now)
	return pool[math.min(#pool, 1 + math.floor(itemRoll * #pool))]
end

return ChestCatalogue
