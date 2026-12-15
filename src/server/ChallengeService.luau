--!strict
-- Quests (rules in Challenges): a one-time Starter chain, three daily quests (Thief, Guard, Any) and seven weekly ones that
-- pay Gems, a chest or a cosmetic (T175; a weekly claim is saved before it pays). RoundManager reports
-- what happens (Count for live events such as blending, RecordRound after a round with a human opponent); the player
-- claims a finished quest with the RemoteFunction "ClaimQuest" (id: string) -> (ok: boolean, message: string). The server
-- checks everything again: a quest pays once, only when finished, and only from the lobby. Gems are flat, so the
-- 2x Gems pass does not double them. Also awards badges.
-- Publishes the player attribute "Quests" (JSON from Challenges.View) for the lobby panel.

local BadgeService = game:GetService("BadgeService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Analytics = require(ServerScriptService.Analytics)
local ChestCatalogue = require(ReplicatedStorage.ChestCatalogue)
local ChestService = require(ServerScriptService.ChestService)
local Challenges = require(ReplicatedStorage.Challenges)
local CosmeticCatalogue = require(ReplicatedStorage.CosmeticCatalogue)
local Keys = require(ReplicatedStorage.Keys)
local PlayerDataService = require(ServerScriptService.PlayerDataService)
local RoundStats = require(ServerScriptService.RoundStats)

-- Enabled badges for Night at the Museum. Skip local test players.
local BADGE_IDS = {
	FirstWin = 1869648991145871, -- won a round, as either role
	FirstHeist = 2206975323588446, -- won as a thief
	FirstCatch = 2083468617792624, -- caught a thief
	TenWins = 1906624266672853,
}

local CLOSE_CALL_SECONDS = 2 -- beside a guard, and still free at the end
local DAY_CHECK = 60 -- seconds between looks for a new day
local PUBLISH_GAP = 2 -- seconds between live updates for one player

local ChallengeService = {}

local lastPublished: { [Player]: number } = {}
local claiming: { [Player]: boolean } = {} -- a weekly claim is being saved: a second one waits for it

local function publish(player: Player)
	local record = PlayerDataService.GetRecord(player)
	if not record then
		return
	end
	Challenges.Roll(record, os.time(), player.UserId)
	Challenges.RollWeek(record, os.time())
	lastPublished[player] = os.clock()
	player:SetAttribute(Keys.Quest.Attribute, HttpService:JSONEncode(Challenges.View(record, os.time())))
end

local function award(player: Player, name: string)
	local id = (BADGE_IDS :: any)[name]
	if id == 0 or player.UserId <= 0 then
		return
	end
	task.spawn(function()
		local ok, reason = pcall(BadgeService.AwardBadgeAsync, BadgeService, player.UserId, id)
		if not ok then
			warn(`ChallengeService: badge {name} was not awarded: {reason}`)
		end
	end)
end

-- Adds a game event to a player's quests ("Blend" seconds, for one) without waiting for a round to end.
function ChallengeService.Count(player: Player, event: string, amount: number, role: string)
	local record = PlayerDataService.GetRecord(player)
	if not record then
		return
	end
	Challenges.Add(record, os.time(), player.UserId, event, amount, role)
	PlayerDataService.Touch(player)
	if os.clock() - (lastPublished[player] or 0) >= PUBLISH_GAP then
		publish(player)
	end
end

-- Counts the round that just ended. Must run while everyone still has their round team. A round the other side walked
-- out of (`early`) counts neither as played nor as won.
function ChallengeService.RecordRound(thievesWon: boolean, early: boolean)
	for _, player in Players:GetPlayers() do
		local team = player.Team and player.Team.Name
		local isGuard = team == "Guards"
		local isThief = team == "Thieves" or player:GetAttribute("Spectating") == true
		local record = PlayerDataService.GetRecord(player)
		if not (record and (isGuard or isThief)) then
			continue
		end
		local role = if isGuard then "Guard" else "Thief"
		local won = if isGuard then not thievesWon else thievesWon
		local survivedClose = team == "Thieves" and RoundStats.Get(player, "ClosestCallSeconds") >= CLOSE_CALL_SECONDS
		local now, userId = os.time(), player.UserId
		Challenges.Add(record, now, userId, "Steal", RoundStats.Get(player, "ArtifactsExtracted"), role)
		Challenges.Add(record, now, userId, "Catch", RoundStats.Get(player, "ThievesCaught"), role)
		if survivedClose then
			Challenges.Add(record, now, userId, "CloseCall", 1, role)
		end
		if not early then
			Challenges.Add(record, now, userId, "Round", 1, role)
			if won then
				Challenges.Add(record, now, userId, "Win", 1, role)
			end
		end

		if won then
			record.Wins += 1
			award(player, "FirstWin")
			if isThief then
				award(player, "FirstHeist")
			end
		end
		if record.Wins >= 10 then
			award(player, "TenWins")
		end
		if RoundStats.Get(player, "ThievesCaught") > 0 then
			award(player, "FirstCatch")
		end

		PlayerDataService.Touch(player)
		publish(player)
	end
end

-- Pays a weekly reward and returns what to tell the player.
local function payWeekly(player: Player, reward: Challenges.Reward): string
	if reward.Gems then
		PlayerDataService.AddCoins(player, reward.Gems)
		Analytics.Coins(
			player,
			reward.Gems,
			PlayerDataService.GetCoins(player),
			Enum.AnalyticsEconomyTransactionType.TimedReward,
			"WeeklyQuest"
		)
	elseif reward.ChestId then
		local chest = ChestCatalogue.Get(reward.ChestId)
		if chest then
			ReplicatedStorage.ChestResult:FireClient(player, chest.Id, ChestService.Open(player, chest))
		end
	elseif reward.ItemId then
		local item = CosmeticCatalogue.Get(reward.ItemId)
		if item then
			local result = ChestService.Award(player, item)
			if result.Duplicate then
				return `{reward.Text} (you own it: +{result.Gems} Gems instead)`
			end
		end
	end
	return reward.Text
end

-- A weekly claim is saved before it pays, so a failed save pays nothing and a rejoin finds it claimed.
local function claimWeekly(player: Player, record: Challenges.Record, id: string): (boolean, string)
	if claiming[player] then
		return false, "One moment"
	end
	local reward, reply = Challenges.ClaimWeekly(record, os.time(), id)
	if not reward then
		publish(player) -- the panel may be out of date
		return false, reply
	end
	claiming[player] = true
	PlayerDataService.Touch(player)
	if not PlayerDataService.Save(player) then
		Challenges.UnclaimWeekly(record, id)
		claiming[player] = nil
		publish(player)
		return false, "Could not save, so nothing was claimed. Try again"
	end
	local text = payWeekly(player, reward)
	claiming[player] = nil
	PlayerDataService.Touch(player)
	publish(player)
	task.spawn(PlayerDataService.Save, player)
	return true, `Weekly quest: {text}`
end

-- The ClaimQuest remote. The client only names a quest; whether it can be paid is decided here.
local function claim(player: Player, id: unknown): (boolean, string)
	local record = PlayerDataService.GetRecord(player)
	if not record then
		return false, "Your saved data is not loaded"
	end
	if player.Team ~= nil or player:GetAttribute("Spectating") == true then
		return false, "Claim quests in the lobby"
	end
	if type(id) == "string" and Challenges.GetWeekly(id) then
		return claimWeekly(player, record, id)
	end
	local reward, reply = Challenges.Claim(record, os.time(), player.UserId, id)
	if not reward then
		publish(player) -- the panel may be out of date
		return false, reply
	end
	PlayerDataService.AddCoins(player, reward)
	Analytics.Coins(
		player,
		reward,
		PlayerDataService.GetCoins(player),
		Enum.AnalyticsEconomyTransactionType.TimedReward,
		"Quest"
	)
	PlayerDataService.Touch(player)
	publish(player)
	task.spawn(PlayerDataService.Save, player) -- a claim is worth saving now, not in three minutes
	return true, reply
end

function ChallengeService.Start()
	local remote = ReplicatedStorage:WaitForChild(Keys.Quest.Remote) :: RemoteFunction
	remote.OnServerInvoke = claim

	local function add(player: Player)
		player:GetAttributeChangedSignal("DataReady"):Connect(function()
			publish(player)
		end)
		player:GetPropertyChangedSignal("Team"):Connect(function()
			if player.Team == nil then
				publish(player) -- back in the lobby: show what the round added
			end
		end)
		publish(player)
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		add(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastPublished[player] = nil
		claiming[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(DAY_CHECK)
			for _, player in Players:GetPlayers() do
				publish(player)
			end
		end
	end)
end

return ChallengeService
