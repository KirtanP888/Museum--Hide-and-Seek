-- Run with `lune run tests/referrals`: an invite pays once per invited account and at most MAX_REWARDED times per inviter.
local Referrals = require("../src/shared/Referrals")

assert(Referrals.Refusal(2, 1, false, 0) == nil, "a first invite did not pay")
assert(Referrals.Refusal(2, 1, false, Referrals.MAX_REWARDED - 1) == nil, "the last invite under the limit did not pay")
assert(Referrals.Refusal(2, 1, false, Referrals.MAX_REWARDED) == "limit reached", "paid past the limit")
assert(Referrals.Refusal(2, 1, true, 0) == "already invited", "paid an account invited before")
assert(Referrals.Refusal(1, 1, false, 0) == "self", "paid an account for inviting itself")

local total = 0
local invited = {}
local count = 0
for invitee = 2, 40 do -- 39 alt accounts all invited by account 1
	if Referrals.Refusal(invitee, 1, invited[invitee] == true, count) == nil then
		invited[invitee] = true
		count += 1
		total += Referrals.REFERRER_GEMS
	end
end
assert(
	count == Referrals.MAX_REWARDED and total == Referrals.MAX_REWARDED * Referrals.REFERRER_GEMS,
	"alts farmed the reward"
)
assert(
	Referrals.InviterText("Sam"):find("100") and Referrals.InviteeText("Sam"):find("50"),
	"notice text lost the amounts"
)
print("Invites pay once per account and stop at the limit")
