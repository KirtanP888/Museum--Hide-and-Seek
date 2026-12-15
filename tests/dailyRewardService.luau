-- Run with `lune run tests/dailyRewardService`. Runs the real server/DailyRewardService with stub players and stub saved data:
-- a claim pays once a day, a failed save pays nothing, and only a player in the lobby can claim.
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local function load(path: string, environment: any): any
	return luau.load(fs.readFile(path), { debugName = path, injectGlobals = true, environment = environment })()
end
local DailyRewards = load("src/shared/DailyRewards.luau", {})

local player: any = { UserId = 1, Team = nil :: any, attributes = {} :: { [string]: any }, Parent = nil :: any }
function player:GetAttribute(name: string)
	return self.attributes[name]
end
function player:SetAttribute(name: string, value: any)
	self.attributes[name] = value
end
function player:GetAttributeChangedSignal()
	return { Connect = function() end }
end

local playersService = {
	PlayerAdded = { Connect = function() end },
	PlayerRemoving = { Connect = function() end },
	GetPlayers = function()
		return { player }
	end,
}

local now = 1797336000 -- 2026-12-15 12:00 UTC
local saved = true
local saves = 0
local coins = 0
local day, streak = "", 0
local loaded = true
local owned: { [string]: boolean } = {}
local data: any = {
	GetDaily = function()
		return if loaded then day else nil, streak
	end,
	SetDaily = function(_, newDay, newStreak)
		day, streak = newDay, newStreak
	end,
	Save = function()
		saves += 1
		return saved
	end,
	AddCoins = function(_, amount)
		coins += amount
	end,
	GetCoins = function()
		return coins
	end,
}
local chestEvents = {}
local remote: any = {}
local chestService: any = {
	Open = function(_, chest)
		return { ItemId = "x", Duplicate = false, Gems = 0, chest = chest.Id }
	end,
	Award = function(_, item)
		local duplicate = owned[item.Id] == true
		owned[item.Id] = true
		return { ItemId = item.Id, Duplicate = duplicate, Gems = if duplicate then 150 else 0 }
	end,
}
local services = {
	HttpService = {
		JSONEncode = function(_, value)
			return value
		end,
	},
	Players = playersService,
	ReplicatedStorage = {
		ChestCatalogue = {
			Get = function(id)
				return { Id = id }
			end,
		},
		CosmeticCatalogue = {
			Get = function(id)
				return { Id = id }
			end,
		},
		DailyRewards = DailyRewards,
		ChestResult = {
			FireClient = function(_, _, chestId, result)
				table.insert(chestEvents, { chestId = chestId, result = result })
			end,
		},
		WaitForChild = function()
			return remote
		end,
	},
}
local DailyRewardService = load("src/server/DailyRewardService.luau", {
	game = {
		GetService = function(_, name)
			return services[name]
		end,
	},
	script = {
		Parent = { Analytics = { Coins = function() end }, ChestService = chestService, PlayerDataService = data },
	},
	require = function(module)
		return module
	end,
	Enum = setmetatable({}, {
		__index = function()
			return setmetatable({}, {
				__index = function(_, name)
					return name
				end,
			})
		end,
	}),
	os = setmetatable({
		time = function()
			return now
		end,
	}, { __index = os }),
	task = {
		spawn = function(callback, ...)
			local thread = coroutine.create(callback)
			assert(coroutine.resume(thread, ...))
		end,
		wait = function()
			coroutine.yield()
		end,
	},
})
DailyRewardService.Start()
local claim = remote.OnServerInvoke

-- Day 1: Gems, once. A second claim the same day pays nothing and a rejoin (the same saved day) does not either.
local ok, text = claim(player)
assert(ok and coins == 50 and day == "2026-12-15" and streak == 1, `day 1: {text}`)
local ready = player.attributes.DailyReward
assert(ready and not ready.ready and ready.done == 1 and ready.step == 2, "the panel was not told it was claimed")
ok = claim(player)
assert(not ok and coins == 50, "paid twice in one day")

-- The next day pays day 2; a failed save pays nothing and keeps today claimable.
now += 86400
saved = false
ok, text = claim(player)
assert(not ok and coins == 50 and day == "2026-12-15" and streak == 1, `a failed save paid: {text}`)
assert(player.attributes.DailyReward.ready, "the claim was lost with the failed save")
saved = true
ok = claim(player)
assert(ok and coins == 125 and streak == 2, "day 2 did not pay 75")

-- Day 3 is a chest: it opens through ChestResult so the shop plays the opening.
now += 86400
ok, text = claim(player)
assert(ok and streak == 3 and #chestEvents == 1 and chestEvents[1].chestId == "Bronze", "the chest day opened no chest")
assert(coins == 125, "the chest day also paid Gems")

-- A player on a team, or without loaded data, cannot claim.
now += 86400
player.Team = { Name = "Thieves" }
ok = claim(player)
assert(not ok and streak == 3, "claimed from inside a round")
player.Team = nil
loaded = false
ok = claim(player)
assert(not ok and streak == 3, "claimed without loaded data")
loaded = true

-- A missed day starts again at day 1. The last day gives the cosmetic, and a second copy pays its Gem value.
now += 86400 * 3
ok = claim(player)
assert(ok and streak == 1, "a missed day kept the streak")
for _ = 1, 5 do
	now += 86400
	claim(player)
end
now += 86400
ok, text = claim(player)
assert(ok and streak == 7 and owned.MarbleDust, `day 7 gave no cosmetic: {text}`)
for _ = 1, 7 do
	now += 86400
	ok, text = claim(player)
end
assert(ok and text:find("you own it"), `a duplicate cosmetic: {text}`)

print("DailyRewardService pays once a day, not on a failed save, and only in the lobby")
