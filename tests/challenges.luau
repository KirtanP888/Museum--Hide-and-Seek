-- Run with `lune run tests/challenges`: the Starter chain and the daily quests count, pay once when claimed, survive saving
-- and reset the next UTC day.
local Challenges = require("../src/shared/Challenges")

local DAY = 1_800_000_000 -- a UTC time (2027-01-15)
local ID = 12345

-- A new player starts the chain at step 1 and can claim nothing.
local record = Challenges.Sanitize(nil)
assert(record.StarterQuestStep == 1 and record.StarterQuestProgress == 0, "bad defaults")
assert(Challenges.Claim(record, DAY, ID, "S1") == nil, "paid before the goal")
assert(Challenges.Claim(record, DAY, ID, "S2") == nil, "claimed a quest that is not up yet")

-- Step 1: 10 seconds of blending, counted in halves; other events do not count.
Challenges.Add(record, DAY, ID, "Steal", 5, "Thief")
assert(record.StarterQuestProgress == 0, "counted the wrong event")
for _ = 1, 19 do
	Challenges.Add(record, DAY, ID, "Blend", 0.5, "Thief")
end
assert(Challenges.Claim(record, DAY, ID, "S1") == nil, "paid at 9.5 seconds")
Challenges.Add(record, DAY, ID, "Blend", 0.5, "Thief")
record = Challenges.Sanitize(table.clone(record)) -- what a rejoin loads
assert(record.StarterQuestProgress == 10, "progress lost on reload")
assert(Challenges.Claim(record, DAY, ID, "S1") == 50, "step 1 did not pay 50")
assert(Challenges.Claim(record, DAY, ID, "S1") == nil, "paid step 1 twice")
assert(record.StarterQuestStep == 2 and record.StarterQuestProgress == 0, "chain did not move on")

-- Step 2 takes a steal OR a catch.
Challenges.Add(record, DAY, ID, "Catch", 1, "Guard")
assert(Challenges.Claim(record, DAY, ID, "S2") == 75, "step 2 did not pay 75 for a catch")
Challenges.Add(record, DAY, ID, "Round", 2, "Thief")
assert(Challenges.Claim(record, DAY, ID, "S3") == 125, "step 3 did not pay 125")
assert(record.StarterQuestStep == Challenges.DONE_STEP, "chain not finished")
assert(Challenges.View(record).starter == nil, "finished chain still shown")
assert(Challenges.Claim(record, DAY, ID, "S3") == nil, "paid step 3 twice")

-- Every player gets one Thief, one Guard and one Any quest a day, the same ones all day.
local daily = record.DailyQuests
assert(#daily == 3, "not three dailies")
for i, name in Challenges.POOL_ORDER do
	local found = false
	for _, quest in Challenges.Pools[name] do
		found = found or quest.Id == daily[i].Id
	end
	assert(found, `daily {i} is not from the {name} pool`)
end
local again = Challenges.Sanitize(nil)
Challenges.Roll(again, DAY + 3600, ID)
assert(
	again.DailyQuests[1].Id == daily[1].Id and again.DailyQuests[3].Id == daily[3].Id,
	"dailies changed within a day"
)
assert(Challenges.DayKey(DAY) == "2027-01-15", "day key is not the UTC date")

-- Dailies: progress, claim once, role filter, reset on the next day.
local quests = Challenges.Sanitize({
	StarterQuestStep = 4,
	DailyQuestDay = Challenges.DayKey(DAY),
	DailyQuests = { { Id = "T_Smuggle", Progress = 0 }, { Id = "G_Win", Progress = 0 }, { Id = "A_Win", Progress = 0 } },
})
Challenges.Add(quests, DAY, ID, "Win", 1, "Thief") -- A_Win counts, G_Win is guards only
assert(quests.DailyQuests[2].Progress == 0, "a thief win counted for the guard quest")
assert(Challenges.Claim(quests, DAY, ID, "G_Win") == nil, "paid an unfinished daily")
assert(Challenges.Claim(quests, DAY, ID, "A_Win") == 60, "daily did not pay")
assert(Challenges.Claim(quests, DAY, ID, "A_Win") == nil, "paid a daily twice")
assert(Challenges.Claim(quests, DAY, ID, "A_Play") == nil, "claimed a quest that is not today's")
assert(Challenges.Claim(quests, DAY, ID, 7) == nil and Challenges.Claim(quests, DAY, ID, nil) == nil, "bad id paid")
assert(Challenges.View(quests).ready == 0, "badge count wrong after claiming")
Challenges.Add(quests, DAY, ID, "Steal", 9, "Thief")
assert(Challenges.View(quests).ready == 1 and quests.DailyQuests[1].Progress == 2, "progress is not capped at the goal")

Challenges.Add(quests, DAY + 86400, ID, "Round", 1, "Guard")
assert(quests.DailyQuestDay == Challenges.DayKey(DAY + 86400), "did not roll to the next day")
assert(next(quests.ClaimedDailyQuests) == nil, "claims carried into the next day")

local broken = Challenges.Sanitize({
	StarterQuestStep = 99,
	StarterQuestProgress = -4,
	Wins = -3,
	DailyQuestDay = "x",
	DailyQuests = { { Id = "Nonsense", Progress = 1 } },
	ClaimedDailyQuests = 5,
})
assert(broken.StarterQuestStep == Challenges.DONE_STEP and broken.Wins == 0, "bad data not cleaned")
assert(#broken.DailyQuests == 0 and broken.DailyQuestDay == "", "kept an unknown daily quest")
assert(Challenges.Sanitize({ Day = 5, Progress = {}, Paid = {} }).StarterQuestStep == 1, "old saves not defaulted")

-- Weekly quests (T175): seven, saved per week (Monday 00:00 UTC), claimed once, reset on the next Monday.
local MON = 1797336000 - 86400 -- 2026-12-14 12:00 UTC, a Monday
assert(#Challenges.Weekly == 7, "not seven weekly quests")
assert(Challenges.WeekKey(MON) == "2026-12-14", "week key is not the Monday")
assert(Challenges.WeekKey(MON + 6 * 86400 + 3600 * 11) == "2026-12-14", "Sunday is not in the same week")
assert(Challenges.WeekKey(MON + 6 * 86400 + 3600 * 12) == "2026-12-21", "a new week did not start on Monday")
assert(Challenges.WeekEnds(MON) == MON + 86400 * 7 - 3600 * 12, "week end is not the next Monday 00:00")
local week = Challenges.Sanitize(nil)
week.StarterQuestStep = Challenges.DONE_STEP
assert(Challenges.ClaimWeekly(week, MON, "W_Rounds") == nil, "paid a weekly quest before the goal")
assert(
	Challenges.ClaimWeekly(week, MON, "Nonsense") == nil and Challenges.ClaimWeekly(week, MON, 4) == nil,
	"bad id paid"
)
assert(Challenges.ClaimWeekly(week, MON, "A_Win") == nil, "a daily id was claimed as a weekly")
for i = 0, 14 do
	Challenges.Add(week, MON + i * 600, ID, "Round", 1, if i % 2 == 0 then "Guard" else "Thief")
end
assert(week.WeeklyProgress.W_Rounds == 15 and week.WeeklyProgress.W_Marathon == 15, "rounds did not count")
assert(week.WeeklyProgress.W_Days == 1 and #week.WeeklyDays == 1, "several rounds on one day counted as several days")
local reward = Challenges.ClaimWeekly(week, MON, "W_Rounds")
assert(reward and reward.Gems == 250, "the weekly quest did not pay 250")
assert(Challenges.ClaimWeekly(week, MON, "W_Rounds") == nil, "paid a weekly quest twice")
Challenges.UnclaimWeekly(week, "W_Rounds") -- a failed save gives the claim back
assert(Challenges.ClaimWeekly(week, MON, "W_Rounds") ~= nil, "could not claim again after a failed save")
week = Challenges.Sanitize(table.clone(week)) -- what a rejoin loads
assert(week.ClaimedWeeklyQuests.W_Rounds and week.WeeklyProgress.W_Rounds == 15, "weekly state lost on reload")
assert(Challenges.ClaimWeekly(week, MON + 3600, "W_Rounds") == nil, "the claim was lost on reload")

-- Role filters, the blend seconds, and five different days.
Challenges.Add(week, MON, ID, "Steal", 4, "Guard")
Challenges.Add(week, MON, ID, "Catch", 4, "Thief")
assert(week.WeeklyProgress.W_Steal == nil and week.WeeklyProgress.W_Catch == nil, "the wrong role counted")
Challenges.Add(week, MON, ID, "Steal", 4, "Thief")
Challenges.Add(week, MON, ID, "Catch", 4, "Guard")
Challenges.Add(week, MON, ID, "Win", 1, "Thief")
assert(
	week.WeeklyProgress.W_Steal == 4 and week.WeeklyProgress.W_Catch == 4 and week.WeeklyProgress.W_Wins == 1,
	"events did not count"
)
Challenges.Add(week, MON, ID, "Blend", 700, "Thief")
assert(week.WeeklyProgress.W_Blend == 600, "blend is not capped at the goal")
for d = 1, 4 do
	Challenges.Add(week, MON + d * 86400, ID, "Round", 1, "Thief")
end
assert(week.WeeklyProgress.W_Days == 5 and #week.WeeklyDays == 5, "five days did not count")
local silver = Challenges.ClaimWeekly(week, MON + 4 * 86400, "W_Days")
assert(silver and silver.ChestId == "Silver", "the five-day quest is not a Silver Crate")
local viewed = Challenges.View(week, MON + 4 * 86400)
assert(#viewed.weekly == 7 and viewed.weekEnds == Challenges.WeekEnds(MON), "weekly view is wrong")
local ready = 0
for _, entry in viewed.weekly do
	ready += if entry.ready then 1 else 0
end
assert(viewed.ready == 1 and ready == 1, "ready count is wrong") -- only the blend quest is finished and unclaimed

-- The next Monday starts again with nothing.
Challenges.Add(week, MON + 7 * 86400, ID, "Round", 1, "Guard")
assert(week.WeeklyQuestWeek == "2026-12-21" and next(week.ClaimedWeeklyQuests) == nil, "the week did not reset")
assert(week.WeeklyProgress.W_Rounds == 1 and #week.WeeklyDays == 1, "last week's progress carried over")
assert(Challenges.ClaimWeekly(week, MON + 7 * 86400, "W_Days") == nil, "claimed last week's quest in the new week")

local mangled = Challenges.Sanitize({
	WeeklyQuestWeek = "2026-12-14",
	WeeklyProgress = { W_Rounds = 9999, W_Fake = 3, W_Wins = -2 },
	ClaimedWeeklyQuests = { W_Rounds = true, W_Fake = true, W_Wins = "yes" },
	WeeklyDays = { "2026-12-14", "2026-12-14", "junk", 5 },
})
assert(mangled.WeeklyProgress.W_Rounds == 15 and mangled.WeeklyProgress.W_Fake == nil, "weekly progress not cleaned")
assert(
	mangled.ClaimedWeeklyQuests.W_Rounds
		and not mangled.ClaimedWeeklyQuests.W_Fake
		and not mangled.ClaimedWeeklyQuests.W_Wins,
	"weekly claims not cleaned"
)
assert(#mangled.WeeklyDays == 1, "weekly days not cleaned")
assert(Challenges.Sanitize({ WeeklyQuestWeek = "later" }).WeeklyQuestWeek == "", "a bad week key was kept")

print("Quests work")
