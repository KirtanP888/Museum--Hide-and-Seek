-- Run with `lune run tests/save`. Loads a save made before the shop overhaul and checks nothing is lost, then changes a
-- player's data while their save is being written, and checks it is saved on the next pass. PlayerDataService runs for
-- real, with a stub store and hand-stepped tasks.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

-- What the store holds: at first, a save from before the lobby hats, trails and emotes
local stored: any = {
	Coins = 1234,
	OwnedCosmetics = { MidnightStreetwear = true, SolarGold = true, GoldDust = true },
	Equipped = { Outfit = "MidnightStreetwear", Flashlight = "SolarGold", Flair = "GoldDust" },
	ProcessedReceipts = { "old-receipt" },
	TutorialSeen = true,
}
local writes = 0
local duringWrite: (() -> ())? = nil

local pauseBeforeCommit = false
local store = {}
function store:GetAsync()
	return stored
end
function store:UpdateAsync(_, transform)
	if pauseBeforeCommit then
		coroutine.yield()
	end
	local value = transform(stored)
	stored = table.clone(value)
	writes += 1
	if duringWrite then -- the real call yields here, and the game carries on
		local change = duringWrite
		duringWrite = nil
		change()
	end
	return value
end

local attributes: { [string]: any } = {}
local player = {
	UserId = 1,
	Name = "Tester",
	Parent = nil :: any,
	SetAttribute = function(_, name: string, value: any)
		attributes[name] = value
	end,
}
local added, removing, close
local Players = {
	PlayerAdded = {
		Connect = function(_, callback)
			added = callback
		end,
	},
	PlayerRemoving = {
		Connect = function(_, callback)
			removing = callback
		end,
	},
}
function Players:GetPlayers()
	return if player.Parent == Players then { player } else {}
end
player.Parent = Players

local remote = { OnServerEvent = { Connect = function() end } } -- TutorialDone and SetSetting, which Start listens to

local services = {
	Players = Players,
	DataStoreService = {
		GetDataStore = function()
			return store
		end,
	},
	HttpService = {
		JSONEncode = function()
			return "[]"
		end,
	},
	ReplicatedStorage = setmetatable({ TutorialDone = remote, SetSetting = remote }, {
		__index = function(_, name)
			return name
		end,
	}),
}

local threads: { thread } = {}
local environment: { [string]: any }
local function run(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, injectGlobals = true, environment = environment })()
end
environment = {
	game = {
		GetService = function(_, name)
			return services[name]
		end,
		BindToClose = function(_, callback)
			close = callback
		end,
	},
	task = {
		spawn = function(callback, ...)
			local thread = coroutine.create(callback)
			table.insert(threads, thread)
			assert(coroutine.resume(thread, ...))
		end,
		wait = function()
			coroutine.yield()
		end,
	},
	require = function(name)
		return run(`src/shared/{name}.luau`)
	end,
	Color3 = roblox.Color3,
}

local PlayerDataService = run("src/server/PlayerDataService.luau")
PlayerDataService.Start()
local autosave = threads[#threads]
local function autosavePass()
	assert(coroutine.resume(autosave))
end

for name, value in
	{
		DataReady = true,
		Coins = 1234,
		EquippedOutfit = "MidnightStreetwear",
		EquippedFlashlight = "SolarGold",
		EquippedFlair = "GoldDust",
		EquippedHat = "BareHead",
		EquippedTrail = "NoTrail",
		EquippedEmote = "Wave",
		TutorialSeen = true,
	}
do
	assert(attributes[name] == value, `an old save loaded {name} as {attributes[name]}`)
end

PlayerDataService.AddCoins(player, 10)
duringWrite = function()
	PlayerDataService.AddCoins(player, 5)
end
autosavePass()
assert(stored.Coins == 1244, `the first pass saved {stored.Coins}`)
for id in { MidnightStreetwear = true, SolarGold = true, GoldDust = true } do
	assert(stored.OwnedCosmetics[id], `an owned item was lost: {id}`)
end
assert(table.find(stored.ProcessedReceipts, "old-receipt"), "an old receipt was lost")
autosavePass()
assert(stored.Coins == 1249, `a change made during a save was lost: stored {stored.Coins}`)
autosavePass()
assert(writes == 2, `unchanged data was saved again: {writes} writes`)

print("Old saves load whole, and saves keep changes made while writing")

-- The last player has left the player list but their UpdateAsync hasn't returned yet.
PlayerDataService.AddCoins(player, 60)
pauseBeforeCommit = true
local leave = coroutine.create(removing)
assert(coroutine.resume(leave, player))
player.Parent = nil
assert(coroutine.status(leave) == "suspended" and stored.Coins == 1249)
local shutdown = coroutine.create(close)
assert(coroutine.resume(shutdown))
assert(coroutine.status(shutdown) == "suspended", "shutdown returned before the departing player saved")
assert(coroutine.resume(leave))
assert(coroutine.resume(shutdown))
assert(coroutine.status(shutdown) == "dead" and writes == 3 and stored.Coins == 1309)
print("Shutdown waits for the last player's pending round reward")

-- If shutdown wins the race, PlayerRemoving must not start another write.
player.Parent = Players
added(player)
assert(attributes.Coins == 1309, "the last reward was missing on rejoin")
PlayerDataService.AddCoins(player, 10)
shutdown = coroutine.create(close)
assert(coroutine.resume(shutdown))
local saving = threads[#threads]
assert(coroutine.status(saving) == "suspended")
player.Parent = nil
removing(player)
assert(coroutine.resume(saving))
assert(coroutine.resume(shutdown))
assert(coroutine.status(shutdown) == "dead" and writes == 4 and stored.Coins == 1319)
print("The rejoin kept the reward and overlapping exit hooks wrote once")
