--!strict
-- The daily challenges as plain values (no services), so tests/challenges.luau can run them. A player's record is saved
-- with their other data; a day is counted in UTC, and a new one starts every challenge again.

export type Challenge = { Id: string, Text: string, Goal: number, Reward: number }
export type Record = {
	Day: number, -- the UTC day Progress and Paid belong to
	Progress: { [string]: number },
	Paid: { [string]: boolean },
	Wins: number, -- all time, for badges
}

local Challenges = {}

-- Ids are saved, so don't rename them.
Challenges.List = {
	{ Id = "Smuggle", Text = "Smuggle out 3 pieces", Goal = 3, Reward = 60 },
	{ Id = "Catch", Text = "Catch 2 thieves", Goal = 2, Reward = 60 },
	{ Id = "CloseCall", Text = "Survive a close call with a guard", Goal = 1, Reward = 40 },
} :: { Challenge }

function Challenges.Day(unixTime: number): number
	return math.floor(unixTime / 86400)
end

function Challenges.New(): Record
	return { Day = 0, Progress = {}, Paid = {}, Wins = 0 }
end

local function count(value: unknown): number
	return if type(value) == "number" and value == value then math.max(0, math.floor(value)) else 0
end

-- Rebuilds a saved record into a safe shape; players who have none get an empty one.
function Challenges.Sanitize(raw: any): Record
	local record = Challenges.New()
	if type(raw) ~= "table" then
		return record
	end
	record.Day = count(raw.Day)
	record.Wins = count(raw.Wins)
	for _, challenge in Challenges.List do
		if type(raw.Progress) == "table" then
			record.Progress[challenge.Id] = math.min(count(raw.Progress[challenge.Id]), challenge.Goal)
		end
		if type(raw.Paid) == "table" and raw.Paid[challenge.Id] == true then
			record.Paid[challenge.Id] = true
		end
	end
	return record
end

-- Starts the day's challenges afresh if the record is from another day.
function Challenges.Roll(record: Record, day: number)
	if record.Day ~= day then
		record.Day = day
		table.clear(record.Progress)
		table.clear(record.Paid)
	end
end

-- Adds progress (by challenge id) for today and returns the Coins newly earned. Each challenge pays once a day.
function Challenges.Add(record: Record, day: number, gained: { [string]: number }): number
	Challenges.Roll(record, day)
	local reward = 0
	for _, challenge in Challenges.List do
		local progress = math.min((record.Progress[challenge.Id] or 0) + count(gained[challenge.Id]), challenge.Goal)
		record.Progress[challenge.Id] = progress
		if progress >= challenge.Goal and not record.Paid[challenge.Id] then
			record.Paid[challenge.Id] = true
			reward += challenge.Reward
		end
	end
	return reward
end

return Challenges
