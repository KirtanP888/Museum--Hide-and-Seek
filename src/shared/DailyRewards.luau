--!strict
-- The daily login reward (T168) as plain values, so tests/dailyRewards.luau can run it. A player claims one reward per UTC
-- day from the lobby (DailyRewardService, remote ClaimDaily). Claiming on the day after the last claim moves one step up the
-- seven-day ladder; after a missed day the ladder starts again at day 1; after day 7 it starts again at day 1 as well.
-- Saved with the player's data (PlayerDataService: DailyDay, DailyStreak). Only free things are paid: Gems, a Bronze Crate
-- (whose chest odds are in ChestCatalogue) and one cosmetic that is also sold for Gems.

export type Reward = {
	Text: string,
	Gems: number?, -- pays this many Gems
	ChestId: string?, -- opens this chest for the player (ChestCatalogue)
	ItemId: string?, -- grants this cosmetic (a duplicate pays its Gem value instead, as a chest does)
}

local DailyRewards = {}

-- One entry per day. Ids are saved nowhere, but ChestId and ItemId must exist (tests/dailyRewards.luau checks them).
DailyRewards.Ladder = {
	{ Text = "50 Gems", Gems = 50 },
	{ Text = "75 Gems", Gems = 75 },
	{ Text = "Bronze Crate", ChestId = "Bronze" },
	{ Text = "100 Gems", Gems = 100 },
	{ Text = "150 Gems", Gems = 150 },
	{ Text = "Bronze Crate", ChestId = "Bronze" },
	{ Text = "Marble Dust trail", ItemId = "MarbleDust" },
} :: { Reward }
DailyRewards.CYCLE = #DailyRewards.Ladder

local DAY = 86400

function DailyRewards.DayKey(unixTime: number): string
	return os.date("!%Y-%m-%d", unixTime) :: string
end

-- Rebuilds a saved (day, streak) pair into a safe one: no day means no streak.
function DailyRewards.Sanitize(day: unknown, streak: unknown): (string, number)
	if type(day) ~= "string" or not string.match(day, "^%d%d%d%d%-%d%d%-%d%d$") then
		return "", 0
	end
	local count = if type(streak) == "number" and streak == streak then math.floor(streak) else 0
	return day, math.clamp(count, 1, DailyRewards.CYCLE)
end

-- The ladder step a claim would pay at `now`, or nil when today's reward is already claimed.
function DailyRewards.Next(lastDay: string, streak: number, now: number): number?
	if lastDay >= DailyRewards.DayKey(now) then
		return nil -- claimed today (or, if the clock went back, claimed in the "future")
	elseif lastDay == DailyRewards.DayKey(now - DAY) and streak >= 1 then
		return streak % DailyRewards.CYCLE + 1
	end
	return 1
end

-- What the lobby panel draws: `ready` (a claim is waiting), `step` (the day being claimed, or tomorrow's when already
-- claimed) and `done` (days of the ladder already claimed in this run).
function DailyRewards.View(lastDay: string, streak: number, now: number): { ready: boolean, step: number, done: number }
	local step = DailyRewards.Next(lastDay, streak, now)
	if step then
		return { ready = true, step = step, done = step - 1 }
	end
	return { ready = false, step = streak % DailyRewards.CYCLE + 1, done = streak }
end

return DailyRewards
