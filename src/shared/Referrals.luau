--!strict
-- The rules for rewarding an invite (T167), kept apart from the services so a test can check them. A player who joins
-- through a friend's invite (or by joining the friend from their profile) has Player:GetJoinData().ReferredByPlayerId set.
-- The server pays only when that friend is in the same server and both have stayed DWELL seconds, the invited player has
-- never been paid for before, and the friend has not been paid for MAX_REWARDED invites. Both limits are saved
-- (PlayerDataService: Referrals, Referred), so alt accounts cannot farm it: a friend earns at most
-- MAX_REWARDED * REFERRER_GEMS Gems in all, and an account is "invited" once.

local Referrals = {}

Referrals.REFERRER_GEMS = 100 -- to the player who invited
Referrals.INVITEE_GEMS = 50 -- to the player who joined
Referrals.MAX_REWARDED = 5 -- invites that pay one player in total
Referrals.DWELL = 120 -- seconds both must be in the server together before anything is paid

-- Returns nil when the invite pays, or a short reason when it does not.
function Referrals.Refusal(
	inviteeId: number,
	referrerId: number,
	inviteeReferred: boolean,
	referrerCount: number
): string?
	if inviteeId == referrerId then
		return "self"
	elseif inviteeReferred then
		return "already invited"
	elseif referrerCount >= Referrals.MAX_REWARDED then
		return "limit reached"
	end
	return nil
end

-- What the two players are told.
function Referrals.InviterText(name: string): string
	return `{name} joined from your invite! +{Referrals.REFERRER_GEMS} Gems`
end

function Referrals.InviteeText(name: string): string
	return `Welcome! Playing with {name} earned you +{Referrals.INVITEE_GEMS} Gems`
end

return Referrals
