-- Run with `lune run tests/challenges`: daily challenges pay once, survive saving, and reset the next day.
local Challenges = require("../src/shared/Challenges")

local day = Challenges.Day(1_800_000_000)
local record = Challenges.Sanitize(nil) -- a player with nothing saved

assert(Challenges.Add(record, day, { Smuggle = 2 }) == 0, "paid before the goal")
record = Challenges.Sanitize(table.clone(record)) -- what a rejoin loads
assert(record.Progress.Smuggle == 2, "progress lost on reload")
assert(Challenges.Add(record, day, { Smuggle = 5 }) == 60, "did not pay at the goal")
assert(Challenges.Add(record, day, { Smuggle = 3 }) == 0, "paid twice")
assert(Challenges.Sanitize(record).Paid.Smuggle, "forgot it had paid")
assert(Challenges.Add(record, day, { Catch = 2, CloseCall = 1 }) == 100, "the other two did not pay")

assert(Challenges.Add(record, day + 1, { Smuggle = 1 }) == 0, "carried progress into the next day")
assert(record.Progress.Smuggle == 1 and not record.Paid.Smuggle, "did not reset")

local broken = Challenges.Sanitize({ Day = "x", Wins = -3, Progress = { Smuggle = 1e9, Nonsense = 2 }, Paid = 5 })
assert(broken.Day == 0 and broken.Wins == 0 and broken.Progress.Smuggle == 3, "bad data not cleaned")
assert(broken.Progress.Nonsense == nil, "kept an unknown challenge")

print("Daily challenges work")
