--!strict
-- Pays for invites (T167; the rules and amounts are in shared/Referrals). A player who joins through a friend's invite
-- carries the friend's UserId in Player:GetJoinData().ReferredByPlayerId. Once both have been in this server together for
-- Referrals.DWELL seconds, each gets Gems and a notification (remote "ReferralNotice"). Nothing is paid if the inviter
-- leaves first, and the saved counters (PlayerDataService) make every invite pay only once.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataService = require(script.Parent.PlayerDataService)
local Referrals = require(ReplicatedStorage.Referrals)

local STEP = 5 -- seconds between checks
local DATA_WAIT = 60 -- seconds to wait for both saves to load before giving up

local ReferralService = {}

local function pay(invitee: Player, referrer: Player)
	if
		Referrals.Refusal(
			invitee.UserId,
			referrer.UserId,
			PlayerDataService.IsReferred(invitee),
			PlayerDataService.GetReferrals(referrer)
		) ~= nil
	then
		return
	end
	PlayerDataService.RecordReferral(invitee, referrer)
	PlayerDataService.AddCoins(referrer, Referrals.REFERRER_GEMS)
	PlayerDataService.AddCoins(invitee, Referrals.INVITEE_GEMS)
	local notice = ReplicatedStorage.ReferralNotice :: RemoteEvent
	notice:FireClient(referrer, Referrals.InviterText(invitee.DisplayName))
	notice:FireClient(invitee, Referrals.InviteeText(referrer.DisplayName))
end

local function watch(invitee: Player)
	local joinData = invitee:GetJoinData()
	local referrerId = joinData.ReferredByPlayerId
	if typeof(referrerId) ~= "number" or referrerId == invitee.UserId then
		return
	end
	local together = 0
	local waited = 0
	while invitee.Parent == Players do
		task.wait(STEP)
		local referrer = Players:GetPlayerByUserId(referrerId)
		if not referrer then
			return -- the inviter is not here (or left): nothing to pay
		end
		if PlayerDataService.IsReady(invitee) and PlayerDataService.IsReady(referrer) then
			together += STEP
			if together >= Referrals.DWELL then
				pay(invitee, referrer)
				return
			end
		else
			waited += STEP
			if waited >= DATA_WAIT then
				return
			end
		end
	end
end

function ReferralService.Start()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(watch, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
end

return ReferralService
