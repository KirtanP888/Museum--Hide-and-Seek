-- Run with lune run tests/receipts. No Roblox connection, money or player profiles.
-- Load the real receipt callback, catalogues, chest rolls and save code with in-memory services.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local function signal()
	local callbacks = {}
	return {
		Connect = function(_, callback)
			table.insert(callbacks, callback)
		end,
		fire = function(...)
			for _, callback in callbacks do
				callback(...)
			end
		end,
	}
end

local players = { PlayerAdded = signal(), PlayerRemoving = signal() }
local player = {
	Name = "Tester",
	Parent = players,
	UserId = 1,
	CharacterAdded = signal(),
	GetPropertyChangedSignal = signal,
	GetAttribute = function(self, key)
		return self[key]
	end,
	SetAttribute = function(self, key, value)
		self[key] = value
	end,
}
function players:GetPlayers()
	return {}
end
function players:GetPlayerByUserId(id)
	return if id == 1 and player.Parent == players then player else nil
end

local saved = nil
local failOnce = false
local store = {}
function store:GetAsync()
	return saved
end
function store:UpdateAsync(_, transform)
	if failOnce then
		failOnce = false
		error("simulated outage")
	end
	saved = serde.decode("json", serde.encode("json", transform(saved)))
	return saved
end

local rolls = 0
local market = {
	PromptGamePassPurchaseFinished = signal(),
	UserOwnsGamePassAsync = function()
		return false
	end,
}
local remote = { OnServerEvent = signal() }
local modules = {
	TutorialDone = remote,
	SetSetting = remote,
	BuyCosmetic = {},
	BuyBundle = {},
	EquipCosmetic = {},
	OpenChest = {},
	ChestResult = {
		FireClient = function()
			rolls += 1
		end,
	},
	Analytics = { Coins = function() end },
}
local services = {
	Players = players,
	MarketplaceService = market,
	ReplicatedStorage = modules,
	ServerScriptService = modules,
	PolicyService = {
		GetPolicyInfoForPlayerAsync = function()
			return { ArePaidRandomItemsRestricted = false }
		end,
	},
	DataStoreService = {
		GetDataStore = function()
			return store
		end,
	},
	HttpService = {
		JSONEncode = function(_, data)
			return serde.encode("json", data)
		end,
	},
}
local now = 0
local environment = {
	os = setmetatable({
		clock = function()
			return now
		end,
	}, { __index = os }),
	game = {
		GetService = function(_, name)
			return services[name]
		end,
		BindToClose = function() end,
	},
	workspace = {
		FindFirstChild = function()
			return nil
		end,
	},
	task = {
		spawn = function(callback, ...)
			assert(coroutine.resume(coroutine.create(callback), ...))
		end,
		wait = function()
			coroutine.yield()
		end,
	},
	require = function(value)
		return assert(value)
	end,
	Color3 = roblox.Color3,
	Random = {
		new = function()
			return {
				NextNumber = function()
					return 0.25
				end,
			}
		end,
	},
	Enum = {
		ProductPurchaseDecision = { PurchaseGranted = "ok", NotProcessedYet = "pending" },
		AnalyticsEconomyTransactionType = { IAP = "IAP", Shop = "Shop", Gameplay = "Gameplay" },
	},
	warn = function(message)
		assert(message:find("simulated outage") or message:find("nothing is sold"), message)
	end,
}
local function load(folder, name)
	local path = `src/{folder}/{name}.luau`
	modules[name] =
		luau.load(fs.readFile(path), { environment = environment, injectGlobals = true, debugName = path })()
end
for _, name in { "CosmeticCatalogue", "ChestCatalogue", "Keys", "Challenges", "Referrals", "DailyRewards" } do
	load("shared", name)
end
for _, name in { "PlayerDataService", "ChestService", "MonetizationService" } do
	load("server", name)
end

-- Use the live catalogue IDs against the local MarketplaceService stub.
local catalogue = modules.CosmeticCatalogue
local ids = {}
local used = {}
local function register(id)
	assert(type(id) == "number" and id > 0 and id % 1 == 0 and not used[id], "invalid or duplicate store ID")
	used[id] = true
	return id
end
for index = 1, 3 do -- the three packs that exist on the dashboard; the T187 ones have id 0 until they are made
	ids[index] = register(catalogue.CoinPacks[index].ProductId)
end
for _, pass in catalogue.Passes do
	register(pass.GamePassId)
end
ids[4] = register(catalogue.Get("CuratorsCrown").ProductId)
ids[5] = register(catalogue.GetBundle("NightShift").ProductId)
ids[6] = register(modules.ChestCatalogue.Get("Royal").ProductId)
modules.PlayerDataService.Start()
modules.MonetizationService.Start()
local function receipt(id)
	return market.ProcessReceipt({ PlayerId = 1, ProductId = ids[id] or id, PurchaseId = `order-{id}` })
end
players.PlayerAdded.fire(player)
assert(player.DataReady and player.Coins == 0 and player.ChestsAllowed)
assert(receipt(0) == "pending" and receipt(99) == "pending" and player.Coins == 0)
for _, pass in catalogue.Passes do
	market.PromptGamePassPurchaseFinished.fire(player, pass.GamePassId, false)
	assert(not player[`Has{pass.Key}`], "cancel granted a pass")
	market.PromptGamePassPurchaseFinished.fire(player, pass.GamePassId, true)
	assert(player[`Has{pass.Key}`], "purchase did not grant pass")
end
failOnce = true
assert(receipt(1) == "pending" and player.Coins == 500 and saved == nil)
for id = 1, 5 do
	assert(receipt(id) == "ok" and receipt(id) == "ok")
end
assert(saved.Coins == 6000 and saved.OwnedCosmetics.CuratorsCrown)
for _, id in catalogue.GetBundle("NightShift").ItemIds do
	assert(saved.OwnedCosmetics[id])
end
failOnce = true
assert(receipt(6) == "pending" and rolls == 1)
assert(receipt(6) == "ok" and rolls == 1, "retried chest rolled twice")
local balance = saved.Coins
players.PlayerRemoving.fire(player)
player.Parent = nil
assert(receipt(6) == "pending")
player.Parent = players
players.PlayerAdded.fire(player)
for id = 1, 6 do
	assert(receipt(id) == "ok")
end
assert(saved.Coins == balance and #saved.ProcessedReceipts == 6 and rolls == 1, "receipt replay granted twice")
-- A delayed decision must not block direct products or replays already fulfilled.
player.ChestsAllowed = nil
assert(receipt(6) == "ok" and rolls == 1)
local order = { PlayerId = 1, ProductId = ids[6], PurchaseId = "awaiting-policy" }
assert(market.ProcessReceipt(order) == "pending" and rolls == 1)
player.ChestsAllowed = false
assert(market.ProcessReceipt(order) == "pending" and rolls == 1)
assert(not modules.PlayerDataService.HasReceipt(player, order.PurchaseId))
assert(market.ProcessReceipt({ PlayerId = 1, ProductId = ids[1], PurchaseId = "direct" }) == "ok")
assert(saved.Coins == balance + 500 and #saved.ProcessedReceipts == 7)
player.ChestsAllowed = true
assert(market.ProcessReceipt(order) == "ok" and rolls == 2)
assert(market.ProcessReceipt(order) == "ok" and rolls == 2 and #saved.ProcessedReceipts == 8)
-- Direct cosmetics only. Substitute IDs in this in-memory catalogue, never in the game.
local startingCoins = player.Coins
for index, id in { "StarlightTrail", "ImperialJade" } do
	local item = catalogue.Get(id)
	now += 1 -- separate requests beyond the shop rate limit
	local ok, message = modules.BuyCosmetic.OnServerInvoke(player, id)
	assert(not ok and message == "Sold for Robux only", id)
	assert(not modules.PlayerDataService.Owns(player, id) and player.Coins == startingCoins)
	item.ProductId = register(if item.ProductId == 0 then 900000 + index else item.ProductId)
	local purchase = { PlayerId = 1, ProductId = item.ProductId, PurchaseId = `test-{id}` }
	local before = #saved.ProcessedReceipts
	failOnce = true
	assert(market.ProcessReceipt(purchase) == "pending")
	assert(market.ProcessReceipt(purchase) == "ok")
	assert(market.ProcessReceipt(purchase) == "ok")
	assert(saved.OwnedCosmetics[id] and saved.Coins == startingCoins)
	assert(#saved.ProcessedReceipts == before + 1, id)
end
-- T187: the new packs and bundles have id 0 (not made yet), so nothing can be bought; with a substituted id each grant is
-- exact, idempotent and survives a failed save. Substitute ids in this in-memory catalogue, never in the game.
local nextId = 910000
for _, key in { "Huge", "Vault" } do
	local pack
	for _, candidate in catalogue.CoinPacks do
		if candidate.Key == key then
			pack = candidate
		end
	end
	assert(pack and pack.ProductId == 0 and pack.Badge, key)
	local before = saved.Coins
	local sentReceipts = #saved.ProcessedReceipts
	assert(market.ProcessReceipt({ PlayerId = 1, ProductId = 0, PurchaseId = `id0-{key}` }) == "pending")
	nextId += 1
	pack.ProductId = register(nextId)
	local order = { PlayerId = 1, ProductId = pack.ProductId, PurchaseId = `pack-{key}` }
	failOnce = true
	assert(market.ProcessReceipt(order) == "pending")
	assert(market.ProcessReceipt(order) == "ok" and market.ProcessReceipt(order) == "ok")
	assert(saved.Coins == before + pack.Coins, `{key} paid the wrong Gems`)
	assert(#saved.ProcessedReceipts == sentReceipts + 1, key)
end
for _, id in { "RookiePack", "TorchSet", "LegendSet", "NewYearBundle" } do
	local bundle = assert(catalogue.GetBundle(id), id)
	assert(bundle.ProductId == 0 and not bundle.GemPrice, `{id} is sold for Robux only`)
	now += 1
	local ok, message = modules.BuyBundle.OnServerInvoke(player, id)
	assert(not ok and (message == "Sold for Robux only" or message == "This offer is not on"), `{id}: {message}`)
	local before, sentReceipts = saved.Coins, #saved.ProcessedReceipts
	local owned = {}
	for _, itemId in bundle.ItemIds do
		owned[itemId] = saved.OwnedCosmetics[itemId] == true
	end
	nextId += 1
	bundle.ProductId = register(nextId)
	local order = { PlayerId = 1, ProductId = bundle.ProductId, PurchaseId = `bundle-{id}` }
	failOnce = true
	assert(market.ProcessReceipt(order) == "pending")
	assert(market.ProcessReceipt(order) == "ok" and market.ProcessReceipt(order) == "ok")
	local expected = before + (bundle.Gems or 0)
	for _, itemId in bundle.ItemIds do
		assert(saved.OwnedCosmetics[itemId], `{id} did not give {itemId}`)
		if owned[itemId] then
			expected += catalogue.DuplicateValue(catalogue.Get(itemId)) -- an item already owned pays its duplicate value
		end
	end
	assert(saved.Coins == expected, `{id}: Gems {saved.Coins}, expected {expected}`)
	assert(#saved.ProcessedReceipts == sentReceipts + 1, id)
end
print("Pass cancellation, direct purchases, receipt replay, retries and eligibility passed")
