--!strict
-- Quests as plain values (no services), so tests/challenges.luau can run them: a one-time Starter chain of three, three
-- Daily quests (one Thief, one Guard, one Any-role) that start again every UTC day (os.date("!%Y-%m-%d")), and seven Weekly
-- quests (T175) that start again every Monday 00:00 UTC. Progress is counted by game events (see EVENTS below); nothing is
-- paid until the player claims it (ChallengeService, remote ClaimQuest). A player's record is saved with their other data.
-- Starter and Daily payouts are flat Gems; a Weekly one may also be a chest or a cosmetic. The 2x Gems pass does not double them.

export type Quest = {
	Id: string,
	Text: string,
	Events: { string }, -- any of these game events adds to the quest
	Goal: number,
	Reward: number,
	Role: string?, -- "Thief" or "Guard": only events from that role count (nil: either)
}
export type Reward = {
	Text: string,
	Gems: number?, -- pays this many Gems
	ChestId: string?, -- opens this chest for the player (ChestCatalogue)
	ItemId: string?, -- grants this cosmetic (a duplicate pays its Gem value instead, as a chest does)
}
export type WeeklyQuest = {
	Id: string,
	Text: string,
	Events: { string },
	Goal: number,
	Reward: Reward,
	Role: string?,
}
export type DailyEntry = { Id: string, Progress: number }
export type Record = {
	Wins: number, -- all time, for badges
	StarterQuestStep: number, -- 1 to 3 is the quest in progress, 4 is all done
	StarterQuestProgress: number,
	DailyQuestDay: string, -- the UTC date DailyQuests belong to ("" before the first)
	DailyQuests: { DailyEntry }, -- one Thief, one Guard, one Any quest
	ClaimedDailyQuests: { [string]: boolean },
	WeeklyQuestWeek: string, -- the Monday (UTC date) the weekly fields belong to ("" before the first)
	WeeklyProgress: { [string]: number }, -- by weekly quest id
	ClaimedWeeklyQuests: { [string]: boolean },
	WeeklyDays: { string }, -- the UTC days this week with a finished round (the "PlayDay" event), at most 7
}

-- Game events a quest can count: "Blend" (seconds blended near an exhibit), "Steal" (artifacts smuggled out), "Catch",
-- "CloseCall" (a thief survived beside a guard), "Round" (finished a full round), "Win" (finished on the winning side) and
-- "PlayDay" (the first finished round of a UTC day, made from "Round" by Add; weekly quests only).
local Challenges = {}

-- Ids are saved, so don't rename them.
Challenges.Starter = {
	{ Id = "S1", Text = "Blend in near an exhibit for 10 seconds", Events = { "Blend" }, Goal = 10, Reward = 50 },
	{ Id = "S2", Text = "Steal 1 artifact or catch 1 thief", Events = { "Steal", "Catch" }, Goal = 1, Reward = 75 },
	{ Id = "S3", Text = "Finish 2 full rounds", Events = { "Round" }, Goal = 2, Reward = 125 },
} :: { Quest }

Challenges.DONE_STEP = #Challenges.Starter + 1

Challenges.Pools = {
	Thief = {
		{ Id = "T_Smuggle", Text = "Smuggle out 2 artifacts", Events = { "Steal" }, Goal = 2, Reward = 60 },
		{
			Id = "T_Blend",
			Text = "Blend in near exhibits for 60 seconds",
			Events = { "Blend" },
			Goal = 60,
			Reward = 50,
		},
		{ Id = "T_Close", Text = "Survive a close call with a guard", Events = { "CloseCall" }, Goal = 1, Reward = 40 },
	},
	Guard = {
		{ Id = "G_Catch", Text = "Catch 2 thieves", Events = { "Catch" }, Goal = 2, Reward = 60 },
		{ Id = "G_Win", Text = "Win a round as a guard", Events = { "Win" }, Goal = 1, Reward = 60, Role = "Guard" },
		{
			Id = "G_Play",
			Text = "Finish 2 rounds as a guard",
			Events = { "Round" },
			Goal = 2,
			Reward = 40,
			Role = "Guard",
		},
	},
	Any = {
		{ Id = "A_Play", Text = "Finish 2 rounds", Events = { "Round" }, Goal = 2, Reward = 40 },
		{ Id = "A_Win", Text = "Win a round", Events = { "Win" }, Goal = 1, Reward = 60 },
		{ Id = "A_Action", Text = "Steal or catch 3 times", Events = { "Steal", "Catch" }, Goal = 3, Reward = 50 },
	},
} :: { [string]: { Quest } }
Challenges.POOL_ORDER = { "Thief", "Guard", "Any" }

-- Every player has all of these each week (ids are saved, so don't rename them). Gems are worth more than a daily quest's
-- 40 to 60; the Bronze Crate costs 300 and the Silver 700 in the shop. Records the choice for T175 in docs/tasks/T175.md.
Challenges.Weekly = {
	{
		Id = "W_Rounds",
		Text = "Finish 15 rounds",
		Events = { "Round" },
		Goal = 15,
		Reward = { Text = "250 Gems", Gems = 250 },
	},
	{ Id = "W_Wins", Text = "Win 8 rounds", Events = { "Win" }, Goal = 8, Reward = { Text = "400 Gems", Gems = 400 } },
	{
		Id = "W_Steal",
		Text = "Smuggle out 15 artifacts as a thief",
		Events = { "Steal" },
		Goal = 15,
		Reward = { Text = "350 Gems", Gems = 350 },
		Role = "Thief",
	},
	{
		Id = "W_Catch",
		Text = "Catch 12 thieves as a guard",
		Events = { "Catch" },
		Goal = 12,
		Reward = { Text = "350 Gems", Gems = 350 },
		Role = "Guard",
	},
	{
		Id = "W_Blend",
		Text = "Blend in near exhibits for 10 minutes",
		Events = { "Blend" },
		Goal = 600,
		Reward = { Text = "Bronze Crate", ChestId = "Bronze" },
	},
	{
		Id = "W_Days",
		Text = "Play a round on 5 different days",
		Events = { "PlayDay" },
		Goal = 5,
		Reward = { Text = "Silver Crate", ChestId = "Silver" },
	},
	{
		Id = "W_Marathon",
		Text = "Finish 30 rounds",
		Events = { "Round" },
		Goal = 30,
		Reward = { Text = "Night Cap hat", ItemId = "NightCap" },
	},
} :: { WeeklyQuest }

local byId: { [string]: Quest } = {}
for _, quest in Challenges.Starter do
	byId[quest.Id] = quest
end
for _, pool in Challenges.Pools do
	for _, quest in pool do
		byId[quest.Id] = quest
	end
end

local weeklyById: { [string]: WeeklyQuest } = {}
for _, quest in Challenges.Weekly do
	weeklyById[quest.Id] = quest
end

function Challenges.Get(id: string): Quest?
	return byId[id]
end

function Challenges.GetWeekly(id: string): WeeklyQuest?
	return weeklyById[id]
end

function Challenges.DayKey(unixTime: number): string
	return os.date("!%Y-%m-%d", unixTime) :: string
end

local DAY_SECONDS = 86400

-- The Monday (UTC date) of the week `unixTime` is in. 1970-01-01 was a Thursday, so day 0 is 3 days after a Monday.
function Challenges.WeekKey(unixTime: number): string
	local day = math.floor(unixTime / DAY_SECONDS)
	return Challenges.DayKey((day - (day + 3) % 7) * DAY_SECONDS)
end

function Challenges.New(): Record
	return {
		Wins = 0,
		StarterQuestStep = 1,
		StarterQuestProgress = 0,
		DailyQuestDay = "",
		DailyQuests = {},
		ClaimedDailyQuests = {},
		WeeklyQuestWeek = "",
		WeeklyProgress = {},
		ClaimedWeeklyQuests = {},
		WeeklyDays = {},
	}
end

local function count(value: unknown): number
	return if type(value) == "number" and value == value then math.max(0, value) else 0
end

-- Rebuilds a saved record into a safe shape; players who have none (or an older shape) get the defaults.
function Challenges.Sanitize(raw: any): Record
	local record = Challenges.New()
	if type(raw) ~= "table" then
		return record
	end
	record.Wins = math.floor(count(raw.Wins))
	local step = math.floor(count(raw.StarterQuestStep))
	record.StarterQuestStep = math.clamp(step, 1, Challenges.DONE_STEP)
	local quest = Challenges.Starter[record.StarterQuestStep]
	record.StarterQuestProgress = if quest then math.min(count(raw.StarterQuestProgress), quest.Goal) else 0
	if type(raw.DailyQuestDay) == "string" and type(raw.DailyQuests) == "table" then
		local seen = {}
		for _, entry in raw.DailyQuests do
			local daily = if type(entry) == "table" and type(entry.Id) == "string" then byId[entry.Id] else nil
			if daily and not seen[daily.Id] and #record.DailyQuests < #Challenges.POOL_ORDER then
				seen[daily.Id] = true
				table.insert(
					record.DailyQuests,
					{ Id = daily.Id, Progress = math.min(count(entry.Progress), daily.Goal) }
				)
			end
		end
		if #record.DailyQuests == #Challenges.POOL_ORDER then
			record.DailyQuestDay = raw.DailyQuestDay
			if type(raw.ClaimedDailyQuests) == "table" then
				for _, entry in record.DailyQuests do
					if raw.ClaimedDailyQuests[entry.Id] == true then
						record.ClaimedDailyQuests[entry.Id] = true
					end
				end
			end
		else
			table.clear(record.DailyQuests) -- not a full set: let Roll draw a fresh one
		end
	end
	if type(raw.WeeklyQuestWeek) == "string" and string.match(raw.WeeklyQuestWeek, "^%d%d%d%d%-%d%d%-%d%d$") then
		record.WeeklyQuestWeek = raw.WeeklyQuestWeek
		for _, weeklyQuest in Challenges.Weekly do
			local progress = if type(raw.WeeklyProgress) == "table"
				then count(raw.WeeklyProgress[weeklyQuest.Id])
				else 0
			if progress > 0 then
				record.WeeklyProgress[weeklyQuest.Id] = math.min(math.floor(progress), weeklyQuest.Goal)
			end
			if type(raw.ClaimedWeeklyQuests) == "table" and raw.ClaimedWeeklyQuests[weeklyQuest.Id] == true then
				record.ClaimedWeeklyQuests[weeklyQuest.Id] = true
			end
		end
		if type(raw.WeeklyDays) == "table" then
			for _, day in raw.WeeklyDays do
				if
					#record.WeeklyDays < 7
					and type(day) == "string"
					and string.match(day, "^%d%d%d%d%-%d%d%-%d%d$")
					and not table.find(record.WeeklyDays, day)
				then
					table.insert(record.WeeklyDays, day)
				end
			end
		end
	end
	return record
end

-- Draws today's three daily quests if the record is from another day. The same player and day always draw the same quests.
function Challenges.Roll(record: Record, unixTime: number, userId: number)
	local key = Challenges.DayKey(unixTime)
	if record.DailyQuestDay == key and #record.DailyQuests == #Challenges.POOL_ORDER then
		return
	end
	local day = math.floor(unixTime / 86400)
	record.DailyQuestDay = key
	record.DailyQuests = {}
	record.ClaimedDailyQuests = {}
	for i, name in Challenges.POOL_ORDER do
		local pool = Challenges.Pools[name]
		local quest = pool[(day + userId + i * 7) % #pool + 1]
		table.insert(record.DailyQuests, { Id = quest.Id, Progress = 0 })
	end
end

local function counts(quest: { Events: { string }, Role: string? }, event: string, role: string?): boolean
	return table.find(quest.Events, event) ~= nil and (quest.Role == nil or quest.Role == role)
end

-- Starts a new week's quests when the record is from another week (Monday 00:00 UTC).
function Challenges.RollWeek(record: Record, unixTime: number)
	local key = Challenges.WeekKey(unixTime)
	if record.WeeklyQuestWeek == key then
		return
	end
	record.WeeklyQuestWeek = key
	record.WeeklyProgress = {}
	record.ClaimedWeeklyQuests = {}
	record.WeeklyDays = {}
end

-- The first finished round of a UTC day also counts as a "PlayDay".
local function addWeekly(record: Record, unixTime: number, event: string, amount: number, role: string?)
	if event == "Round" and amount > 0 then
		local day = Challenges.DayKey(unixTime)
		if not table.find(record.WeeklyDays, day) then
			table.insert(record.WeeklyDays, day)
			addWeekly(record, unixTime, "PlayDay", 1, role)
		end
	end
	for _, quest in Challenges.Weekly do
		if counts(quest, event, role) then
			record.WeeklyProgress[quest.Id] = math.min((record.WeeklyProgress[quest.Id] or 0) + amount, quest.Goal)
		end
	end
end

-- Adds an event to the Starter quest in progress, to today's daily quests and to this week's. Nothing is paid here: see Claim.
function Challenges.Add(record: Record, unixTime: number, userId: number, event: string, amount: number, role: string?)
	Challenges.Roll(record, unixTime, userId)
	Challenges.RollWeek(record, unixTime)
	amount = count(amount)
	addWeekly(record, unixTime, event, amount, role)
	local starter = Challenges.Starter[record.StarterQuestStep]
	if starter and counts(starter, event, role) then
		record.StarterQuestProgress = math.min(record.StarterQuestProgress + amount, starter.Goal)
	end
	for _, entry in record.DailyQuests do
		local quest = byId[entry.Id]
		if quest and counts(quest, event, role) then
			entry.Progress = math.min(entry.Progress + amount, quest.Goal)
		end
	end
end

-- Pays one finished quest once. Returns the Gems to grant, or nil and why not. `id` is the Starter quest in progress or
-- one of today's daily quests; nothing else can be claimed, so a forged id or a repeat claim gets nothing.
function Challenges.Claim(record: Record, unixTime: number, userId: number, id: unknown): (number?, string)
	Challenges.Roll(record, unixTime, userId)
	local quest = if type(id) == "string" then byId[id] else nil
	if not quest then
		return nil, "That quest does not exist"
	end
	if quest == Challenges.Starter[record.StarterQuestStep] then
		if record.StarterQuestProgress < quest.Goal then
			return nil, "Not finished yet"
		end
		record.StarterQuestStep += 1
		record.StarterQuestProgress = 0
		return quest.Reward, `+{quest.Reward} Gems!`
	end
	for _, entry in record.DailyQuests do
		if entry.Id == quest.Id then
			if record.ClaimedDailyQuests[quest.Id] then
				return nil, "Already claimed today"
			elseif entry.Progress < quest.Goal then
				return nil, "Not finished yet"
			end
			record.ClaimedDailyQuests[quest.Id] = true
			return quest.Reward, `+{quest.Reward} Gems!`
		end
	end
	return nil, "That quest is not available"
end

-- Pays one finished weekly quest once. Returns its reward (Gems, a chest or a cosmetic: ChallengeService pays it) or nil and why
-- not. The claim is marked at once; if the save then fails, ChallengeService calls UnclaimWeekly.
function Challenges.ClaimWeekly(record: Record, unixTime: number, id: unknown): (Reward?, string)
	Challenges.RollWeek(record, unixTime)
	local quest = if type(id) == "string" then weeklyById[id] else nil
	if not quest then
		return nil, "That quest does not exist"
	elseif record.ClaimedWeeklyQuests[quest.Id] then
		return nil, "Already claimed this week"
	elseif (record.WeeklyProgress[quest.Id] or 0) < quest.Goal then
		return nil, "Not finished yet"
	end
	record.ClaimedWeeklyQuests[quest.Id] = true
	return quest.Reward, `Weekly quest: {quest.Reward.Text}`
end

function Challenges.UnclaimWeekly(record: Record, id: string)
	record.ClaimedWeeklyQuests[id] = nil
end

-- When the week `unixTime` is in ends (the next Monday 00:00 UTC), in Unix seconds.
function Challenges.WeekEnds(unixTime: number): number
	local day = math.floor(unixTime / DAY_SECONDS)
	return (day - (day + 3) % 7 + 7) * DAY_SECONDS
end

export type Row = {
	id: string,
	text: string,
	progress: number,
	goal: number,
	reward: number, -- Gems (0 for a chest or a cosmetic)
	rewardText: string?, -- weekly quests: what the reward is
	ready: boolean,
	claimed: boolean,
}

local function row(quest: Quest, progress: number, claimed: boolean): Row
	progress = math.min(math.floor(progress), quest.Goal)
	return {
		id = quest.Id,
		text = quest.Text,
		progress = progress,
		goal = quest.Goal,
		reward = quest.Reward,
		ready = not claimed and progress >= quest.Goal,
		claimed = claimed,
	}
end

-- What the lobby panel draws: the Starter quest in progress (nil once all three are claimed), today's dailies, this week's
-- quests (with `weekEnds`, when they reset; only when `unixTime` is given) and how many are ready to claim.
function Challenges.View(
	record: Record,
	unixTime: number?
): {
	starter: Row?,
	step: number,
	daily: { Row },
	weekly: { Row },
	weekEnds: number?,
	ready: number,
}
	local view = {
		starter = nil :: Row?,
		step = record.StarterQuestStep,
		daily = {} :: { Row },
		weekly = {} :: { Row },
		weekEnds = if unixTime then Challenges.WeekEnds(unixTime) else nil,
		ready = 0,
	}
	for _, quest in Challenges.Weekly do
		local entry = row({
			Id = quest.Id,
			Text = quest.Text,
			Events = quest.Events,
			Goal = quest.Goal,
			Reward = quest.Reward.Gems or 0,
		}, record.WeeklyProgress[quest.Id] or 0, record.ClaimedWeeklyQuests[quest.Id] == true)
		entry.rewardText = quest.Reward.Text
		table.insert(view.weekly, entry)
		if entry.ready then
			view.ready += 1
		end
	end
	local starter = Challenges.Starter[record.StarterQuestStep]
	if starter then
		view.starter = row(starter, record.StarterQuestProgress, false)
	end
	for _, entry in record.DailyQuests do
		local quest = byId[entry.Id]
		if quest then
			table.insert(view.daily, row(quest, entry.Progress, record.ClaimedDailyQuests[entry.Id] == true))
		end
	end
	if view.starter and view.starter.ready then
		view.ready += 1
	end
	for _, quest in view.daily do
		if quest.ready then
			view.ready += 1
		end
	end
	return view
end

return Challenges
