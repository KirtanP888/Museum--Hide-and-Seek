--!strict
-- Daily challenges (rules in Challenges) and badges. RoundManager calls RecordRound after a round with a human opponent.
-- Publishes the player attribute "Challenges": JSON list of { text, progress, goal, reward, done } for the lobby shop.

local BadgeService = game:GetService("BadgeService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Analytics = require(ServerScriptService.Analytics)
local Challenges = require(ReplicatedStorage.Challenges)
local PlayerDataService = require(ServerScriptService.PlayerDataService)
local RoundStats = require(ServerScriptService.RoundStats)

-- Paste the ids of badges made on the Creator Hub. A 0 is skipped.
local BADGE_IDS = {
	FirstWin = 0, -- won a round, as either role
	FirstHeist = 0, -- won as a thief
	FirstCatch = 0, -- caught a thief
	TenWins = 0,
}

local CLOSE_CALL_SECONDS = 2 -- beside a guard, and still free at the end
local DAY_CHECK = 60 -- seconds between looks for a new day

local ChallengeService = {}

local function publish(player: Player)
	local record = PlayerDataService.GetRecord(player)
	if not record then
		return
	end
	Challenges.Roll(record, Challenges.Day(os.time()))
	local rows = {}
	for _, challenge in Challenges.List do
		table.insert(rows, {
			text = challenge.Text,
			progress = record.Progress[challenge.Id] or 0,
			goal = challenge.Goal,
			reward = challenge.Reward,
			done = record.Paid[challenge.Id] == true,
		})
	end
	player:SetAttribute("Challenges", HttpService:JSONEncode(rows))
end

local function award(player: Player, name: string)
	local id = (BADGE_IDS :: any)[name]
	if id == 0 then
		return
	end
	task.spawn(function()
		local ok, reason = pcall(BadgeService.AwardBadgeAsync, BadgeService, player.UserId, id)
		if not ok then
			warn(`ChallengeService: badge {name} was not awarded: {reason}`)
		end
	end)
end

-- Counts the round that just ended. Must run while everyone still has their round team.
function ChallengeService.RecordRound(thievesWon: boolean)
	for _, player in Players:GetPlayers() do
		local team = player.Team and player.Team.Name
		local isGuard = team == "Guards"
		local isThief = team == "Thieves" or player:GetAttribute("Spectating") == true
		local record = PlayerDataService.GetRecord(player)
		if not (record and (isGuard or isThief)) then
			continue
		end
		local survivedClose = team == "Thieves" and RoundStats.Get(player, "ClosestCallSeconds") >= CLOSE_CALL_SECONDS
		local reward = Challenges.Add(record, Challenges.Day(os.time()), {
			Smuggle = RoundStats.Get(player, "ArtifactsExtracted"),
			Catch = RoundStats.Get(player, "ThievesCaught"),
			CloseCall = if survivedClose then 1 else 0,
		})

		local won = if isGuard then not thievesWon else thievesWon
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

		PlayerDataService.AddCoins(player, reward)
		local balance = PlayerDataService.GetCoins(player)
		Analytics.Coins(player, reward, balance, Enum.AnalyticsEconomyTransactionType.TimedReward, "Daily")
		PlayerDataService.Touch(player)
		publish(player)
	end
end

function ChallengeService.Start()
	local function add(player: Player)
		player:GetAttributeChangedSignal("DataReady"):Connect(function()
			publish(player)
		end)
		publish(player)
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		add(player)
	end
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
