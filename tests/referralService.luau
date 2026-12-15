-- Run with `lune run tests/referralService`. Runs the real server/ReferralService with stub players and stub saved data,
-- stepping its 5-second waits by hand: it pays only an inviter who stays in the server with the invited player for
-- Referrals.DWELL seconds, and each invited player pays once.
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local function load(path: string, environment: any): any
	return luau.load(fs.readFile(path), { debugName = path, injectGlobals = true, environment = environment })()
end
local Referrals = load("src/shared/Referrals.luau", {})

local present: { [number]: any } = {}
local function newPlayer(id: number, referredBy: number?): any
	local player = { UserId = id, DisplayName = `P{id}`, Parent = nil :: any, coins = 0, count = 0, referred = false }
	function player:GetJoinData()
		return { ReferredByPlayerId = referredBy }
	end
	return player
end

local playersService: any = { PlayerAdded = {} }
function playersService.PlayerAdded:Connect(callback)
	playersService.added = callback
end
function playersService:GetPlayers()
	local list = {}
	for _, player in present do
		table.insert(list, player)
	end
	return list
end
function playersService:GetPlayerByUserId(id: number)
	return present[id]
end
local function join(player: any)
	player.Parent = playersService
	present[player.UserId] = player
end
local function leave(player: any)
	player.Parent = nil
	present[player.UserId] = nil
end

local notices = {}
local data: any = {
	IsReady = function()
		return true
	end,
	IsReferred = function(player)
		return player.referred
	end,
	GetReferrals = function(player)
		return player.count
	end,
	RecordReferral = function(invitee, referrer)
		invitee.referred = true
		referrer.count += 1
	end,
	AddCoins = function(player, amount)
		player.coins += amount
	end,
}
local services = {
	Players = playersService,
	ReplicatedStorage = {
		Referrals = Referrals,
		ReferralNotice = {
			FireClient = function(_, player, text)
				table.insert(notices, { player = player, text = text })
			end,
		},
	},
}
local waiting: { thread } = {}
local ReferralService = load("src/server/ReferralService.luau", {
	game = {
		GetService = function(_, name)
			return services[name]
		end,
	},
	script = { Parent = { PlayerDataService = data } },
	require = function(module)
		return module
	end,
	typeof = typeof,
	task = {
		spawn = function(callback, ...)
			local thread = coroutine.create(callback)
			table.insert(waiting, thread)
			assert(coroutine.resume(thread, ...))
		end,
		wait = function()
			coroutine.yield()
		end,
	},
})
ReferralService.Start()

-- Advances every waiting watcher by one 5-second step.
local function step(times: number)
	for _ = 1, times do
		for _, thread in waiting do
			if coroutine.status(thread) == "suspended" then
				assert(coroutine.resume(thread))
			end
		end
	end
end
local STEPS = Referrals.DWELL // 5

-- The inviter stays: both are paid once, after the dwell time and not before.
local host, friend = newPlayer(1), newPlayer(2, 1)
join(host)
join(friend)
playersService.added(friend)
step(STEPS - 1)
assert(friend.coins == 0 and host.coins == 0, "paid before the dwell time")
step(1)
assert(host.coins == Referrals.REFERRER_GEMS and friend.coins == Referrals.INVITEE_GEMS, "the invite did not pay")
assert(#notices == 2 and notices[1].player == host and notices[2].player == friend, "both players are told")
step(STEPS * 2)
assert(host.coins == Referrals.REFERRER_GEMS, "paid twice")

-- The inviter leaves first, the invited player leaves first, no join data, an invited account, a full inviter: no pay.
local host2, friend2 = newPlayer(3), newPlayer(4, 3)
join(host2)
join(friend2)
playersService.added(friend2)
step(STEPS - 2)
leave(host2)
step(STEPS)
assert(friend2.coins == 0 and host2.coins == 0, "paid after the inviter left")

local host3, friend3 = newPlayer(5), newPlayer(6, 5)
join(host3)
join(friend3)
playersService.added(friend3)
step(STEPS - 2)
leave(friend3)
step(STEPS)
assert(host3.coins == 0, "paid after the invited player left")

local stranger = newPlayer(7)
join(stranger)
playersService.added(stranger)
step(STEPS * 2)
assert(stranger.coins == 0, "paid a player who was not invited")

local host4, friend4, again = newPlayer(8), newPlayer(9, 8), newPlayer(10, 8)
friend4.referred = true
host4.count = 0
join(host4)
join(friend4)
join(again)
host4.count = Referrals.MAX_REWARDED
playersService.added(friend4)
playersService.added(again)
step(STEPS * 2)
assert(
	host4.coins == 0 and friend4.coins == 0 and again.coins == 0,
	"paid an account invited before or an inviter at the limit"
)

print("ReferralService pays an invite once, only while the inviter is there")
