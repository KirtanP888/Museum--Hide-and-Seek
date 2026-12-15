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
local failNextWrite = false
local writeWarnings = 0
local store = {}
function store:GetAsync()
	return stored
end
function store:UpdateAsync(_, transform)
	if failNextWrite then
		failNextWrite = false
		error("simulated write failure")
	end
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

local done
local tutorial = {
	OnServerEvent = {
		Connect = function(_, callback)
			done = callback
		end,
	},
}
local setting = { OnServerEvent = { Connect = function() end } }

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
	ReplicatedStorage = setmetatable({ TutorialDone = tutorial, SetSetting = setting }, {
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
	warn = function(message)
		assert(message:find("simulated write failure"), message)
		writeWarnings += 1
	end,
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

-- A brand new profile should see the tutorial exactly once. Its first reward
-- can land after the exit write has already taken its snapshot.
pauseBeforeCommit = false
stored = nil
player.Parent = Players
added(player)
assert(attributes.DataReady and attributes.Coins == 0 and attributes.TutorialSeen == nil)
done(player)
assert(attributes.TutorialSeen and PlayerDataService.IsReady(player))
duringWrite = function()
	PlayerDataService.AddCoins(player, 60)
end
removing(player)
added(player)
assert(attributes.TutorialSeen and attributes.Coins == 60, "last reward lost during the exit write")
print("A fresh profile kept its tutorial completion and last reward")

-- One transient failure on the final write used to discard the dirty profile.
PlayerDataService.AddCoins(player, 10)
failNextWrite = true
local retry = coroutine.create(removing)
assert(coroutine.resume(retry, player))
assert(coroutine.status(retry) == "suspended" and stored.Coins == 60, "failed exit write discarded the profile")
assert(coroutine.resume(retry))
assert(coroutine.status(retry) == "dead" and stored.Coins == 70 and writeWarnings == 1)
print("A transient failure on exit was retried")

-- Invite rewards (T167): old saves have no counters, bad values are clamped, and a save never lowers what another
-- server already counted.
stored = {}
player.Parent = Players
added(player)
assert(
	not PlayerDataService.IsReferred(player) and PlayerDataService.GetReferrals(player) == 0,
	"bad referral defaults"
)
removing(player)
stored = { Referrals = 999, Referred = "yes" }
added(player)
assert(PlayerDataService.GetReferrals(player) == 5 and not PlayerDataService.IsReferred(player), "bad values loaded")
removing(player)
stored = { Referrals = 4 }
added(player)
assert(PlayerDataService.GetReferrals(player) == 4)
stored.Referrals = 5 -- another server paid one meanwhile
PlayerDataService.AddCoins(player, 1)
removing(player)
assert(stored.Referrals == 5, "a save lowered the referral count")
added(player)
PlayerDataService.RecordReferral(player, player)
assert(PlayerDataService.IsReferred(player) and PlayerDataService.GetReferrals(player) == 5, "count passed the limit")
removing(player)
assert(stored.Referred == true and stored.Referrals == 5, "the paid invite was not saved")
print("Invite counters load safely, never go down on save, and are saved")

-- Daily reward (T168): old saves have no claim, bad values are cleaned, and a save never undoes a later claim another
-- server made.
stored = {}
player.Parent = Players
added(player)
local day, streak = PlayerDataService.GetDaily(player)
assert(day == "" and streak == 0, "bad daily defaults")
removing(player)
stored = { DailyDay = "garbage", DailyStreak = 3 }
added(player)
day, streak = PlayerDataService.GetDaily(player)
assert(day == "" and streak == 0, "a bad daily day loaded")
removing(player)
stored = { DailyDay = "2026-12-14", DailyStreak = 99 }
added(player)
day, streak = PlayerDataService.GetDaily(player)
assert(day == "2026-12-14" and streak == 7, "the streak was not clamped")
stored.DailyDay, stored.DailyStreak = "2026-12-15", 3 -- another server paid a later day meanwhile
PlayerDataService.AddCoins(player, 1)
removing(player)
assert(stored.DailyDay == "2026-12-15" and stored.DailyStreak == 3, "a save undid a later claim")
added(player)
PlayerDataService.SetDaily(player, "2026-12-16", 4)
removing(player)
assert(stored.DailyDay == "2026-12-16" and stored.DailyStreak == 4, "the claim was not saved")
print("Daily claims load safely, never go back on save, and are saved")
