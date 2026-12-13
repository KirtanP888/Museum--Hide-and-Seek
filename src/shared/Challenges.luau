--!strict
-- Quests as plain values (no services), so tests/challenges.luau can run them: a one-time Starter chain of three, and three
-- Daily quests (one Thief, one Guard, one Any-role) that start again every UTC day (os.date("!%Y-%m-%d")). Progress is
-- counted by game events (see EVENTS below); nothing is paid until the player claims it (ChallengeService, remote ClaimQuest).
-- A player's record is saved with their other data. Quest payouts are flat Tokens: the 2x Tokens pass does not double them.

export type Quest = {
	Id: string,
	Text: string,
	Events: { string }, -- any of these game events adds to the quest
	Goal: number,
	Reward: number,
	Role: string?, -- "Thief" or "Guard": only events from that role count (nil: either)
}
export type DailyEntry = { Id: string, Progress: number }
export type Record = {
	Wins: number, -- all time, for badges
	StarterQuestStep: number, -- 1 to 3 is the quest in progress, 4 is all done
	StarterQuestProgress: number,
	DailyQuestDay: string, -- the UTC date DailyQuests belong to ("" before the first)
	DailyQuests: { DailyEntry }, -- one Thief, one Guard, one Any quest
	ClaimedDailyQuests: { [string]: boolean },
}

-- Game events a quest can count: "Blend" (seconds blended near an exhibit), "Steal" (artifacts smuggled out), "Catch",
-- "CloseCall" (a thief survived beside a guard), "Round" (finished a full round) and "Win" (finished on the winning side).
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

local byId: { [string]: Quest } = {}
for _, quest in Challenges.Starter do
	byId[quest.Id] = quest
end
for _, pool in Challenges.Pools do
	for _, quest in pool do
		byId[quest.Id] = quest
	end
end

function Challenges.Get(id: string): Quest?
	return byId[id]
end

function Challenges.DayKey(unixTime: number): string
	return os.date("!%Y-%m-%d", unixTime) :: string
end

function Challenges.New(): Record
	return {
		Wins = 0,
		StarterQuestStep = 1,
		StarterQuestProgress = 0,
		DailyQuestDay = "",
		DailyQuests = {},
		ClaimedDailyQuests = {},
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

local function counts(quest: Quest, event: string, role: string?): boolean
	return table.find(quest.Events, event) ~= nil and (quest.Role == nil or quest.Role == role)
end

-- Adds an event to the Starter quest in progress and to today's daily quests. Nothing is paid here: see Claim.
function Challenges.Add(record: Record, unixTime: number, userId: number, event: string, amount: number, role: string?)
	Challenges.Roll(record, unixTime, userId)
	amount = count(amount)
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

-- Pays one finished quest once. Returns the Tokens to grant, or nil and why not. `id` is the Starter quest in progress or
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
		return quest.Reward, `+{quest.Reward} Tokens!`
	end
	for _, entry in record.DailyQuests do
		if entry.Id == quest.Id then
			if record.ClaimedDailyQuests[quest.Id] then
				return nil, "Already claimed today"
			elseif entry.Progress < quest.Goal then
				return nil, "Not finished yet"
			end
			record.ClaimedDailyQuests[quest.Id] = true
			return quest.Reward, `+{quest.Reward} Tokens!`
		end
	end
	return nil, "That quest is not available"
end

export type Row = {
	id: string,
	text: string,
	progress: number,
	goal: number,
	reward: number,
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

-- What the lobby panel draws: the Starter quest in progress (nil once all three are claimed), today's dailies, and how
-- many are ready to claim.
function Challenges.View(record: Record): { starter: Row?, step: number, daily: { Row }, ready: number }
	local view = { starter = nil :: Row?, step = record.StarterQuestStep, daily = {} :: { Row }, ready = 0 }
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
