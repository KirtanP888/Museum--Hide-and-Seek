--!strict
-- The daily login reward (T168; rules and the ladder are in shared/DailyRewards). The player claims with the RemoteFunction
-- "ClaimDaily" () -> (ok: boolean, message: string), only from the lobby, once per UTC day. The claim is saved before anything
-- is paid, so a failed save pays nothing and a rejoin on the same day finds it already claimed. A chest day also fires
-- "ChestResult" so the shop plays the chest opening. Publishes the player attribute "DailyReward" (JSON from
-- DailyRewards.View: {ready, step, done}) for the lobby panel.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Analytics = require(script.Parent.Analytics)
local ChestCatalogue = require(ReplicatedStorage.ChestCatalogue)
local ChestService = require(script.Parent.ChestService)
local CosmeticCatalogue = require(ReplicatedStorage.CosmeticCatalogue)
local DailyRewards = require(ReplicatedStorage.DailyRewards)
local PlayerDataService = require(script.Parent.PlayerDataService)

local DAY_CHECK = 60 -- seconds between looks for a new day

local DailyRewardService = {}

local claiming: { [Player]: boolean } = {} -- a claim is being saved: a second one waits for it

local function publish(player: Player)
	local day, streak = PlayerDataService.GetDaily(player)
	if day then
		player:SetAttribute("DailyReward", HttpService:JSONEncode(DailyRewards.View(day, streak, os.time())))
	end
end

local function gems(player: Player, amount: number)
	PlayerDataService.AddCoins(player, amount)
	Analytics.Coins(
		player,
		amount,
		PlayerDataService.GetCoins(player),
		Enum.AnalyticsEconomyTransactionType.TimedReward,
		"DailyReward"
	)
end

-- Pays the reward and returns what to tell the player.
local function pay(player: Player, reward: DailyRewards.Reward): string
	if reward.Gems then
		gems(player, reward.Gems)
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

local function claim(player: Player): (boolean, string)
	local day, streak = PlayerDataService.GetDaily(player)
	if not day then
		return false, "Your saved data is not loaded"
	elseif player.Team ~= nil or player:GetAttribute("Spectating") == true then
		return false, "Claim your reward in the lobby"
	elseif claiming[player] then
		return false, "One moment"
	end
	local now = os.time()
	local step = DailyRewards.Next(day, streak, now)
	if not step then
		publish(player)
		return false, "Come back tomorrow for the next reward"
	end
	claiming[player] = true
	PlayerDataService.SetDaily(player, DailyRewards.DayKey(now), step)
	if not PlayerDataService.Save(player) then
		PlayerDataService.SetDaily(player, day, streak) -- nothing was saved, so nothing is paid
		claiming[player] = nil
		publish(player)
		return false, "Could not save, so nothing was claimed. Try again"
	end
	local text = pay(player, DailyRewards.Ladder[step])
	claiming[player] = nil
	publish(player)
	task.spawn(PlayerDataService.Save, player) -- the payment is worth saving now, not in three minutes
	return true, `Day {step}: {text}`
end

function DailyRewardService.Start()
	(ReplicatedStorage:WaitForChild("DailyClaim") :: RemoteFunction).OnServerInvoke = claim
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
	Players.PlayerRemoving:Connect(function(player)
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

return DailyRewardService
