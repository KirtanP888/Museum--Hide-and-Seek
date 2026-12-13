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

print("Quests work")
