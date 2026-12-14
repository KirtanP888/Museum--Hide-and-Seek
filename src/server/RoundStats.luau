--!strict
-- Lightweight per-round stats, the awards handed out for them, and the summary card's contents when the round ends.
-- RoundManager resets it at the start of every round; ArtifactService and RoundManager add to it. Stats are keyed by player.
-- Awards skip players who left; the summary keeps everyone who started the round, by the name they had then.

local Players = game:GetService("Players")

export type Award = { title: string, name: string, detail: string }
export type Summary = {
	thievesWon: boolean,
	winner: string?, -- "Thieves" | "Guards", nil in a draw (RoundRules.Outcome)
	draw: boolean,
	early: boolean, -- the other side left, so nobody really won by play
	reason: string,
	seconds: number, -- from the moment the museum opened to the end of the round
	thieves: { { userId: number, name: string, artifacts: number, caughtAt: number?, caughtBy: string? } },
	guards: { { userId: number?, name: string, catches: number } }, -- no userId for the practice guard
	awards: { Award },
}

local MAX_AWARDS = 3

local ORDER = {
	{
		stat = "ClosestCallSeconds",
		title = "Nerves of Steel",
		minimum = 1,
		detail = function(value: number)
			return `{math.floor(value)}s blended in beside a guard`
		end,
	},
	{
		stat = "ArtifactsExtracted",
		title = "Top Smuggler",
		minimum = 1,
		detail = function(value: number)
			return `{value} {if value == 1 then "artifact" else "artifacts"} smuggled out`
		end,
	},
	{
		stat = "ThievesCaught",
		title = "Sharpest Eye",
		minimum = 1,
		detail = function(value: number)
			return `{value} {if value == 1 then "thief" else "thieves"} caught`
		end,
	},
}

local stats: { [string]: { [Player]: number } } = {}
local startedAt = 0
local thieves: { { player: Player, name: string } } = {}
local guards: { { player: Player, name: string } } = {}
local caught: { [Player]: { at: number, by: string? } } = {}
local lastCatch: { thief: string, by: string?, position: Vector3 }? = nil

local RoundStats = {}

function RoundStats.Reset()
	stats = {}
	thieves, guards, caught = {}, {}, {}
	startedAt = 0
	lastCatch = nil
end

-- Called when the museum opens, with the roles everyone has.
function RoundStats.Begin(thiefPlayers: { Player }, guardPlayers: { Player })
	startedAt = workspace:GetServerTimeNow()
	for _, player in thiefPlayers do
		table.insert(thieves, { player = player, name = player.DisplayName })
	end
	for _, player in guardPlayers do
		table.insert(guards, { player = player, name = player.DisplayName })
	end
end

function RoundStats.Caught(thief: Player, guard: Player?, position: Vector3?)
	if not caught[thief] then
		local by = if guard then guard.DisplayName else nil
		caught[thief] = { at = workspace:GetServerTimeNow() - startedAt, by = by }
		if position then
			lastCatch = { thief = thief.DisplayName, by = by, position = position }
		end
	end
end

-- Where the most recent thief was caught, for the replay at the end of the round; nil when no one was caught.
function RoundStats.LastCatch(): { thief: string, by: string?, position: Vector3 }?
	return lastCatch
end

function RoundStats.Add(player: Player, stat: string, amount: number)
	local column = stats[stat]
	if not column then
		column = {}
		stats[stat] = column
	end
	column[player] = (column[player] or 0) + amount
end

function RoundStats.Get(player: Player, stat: string): number
	local column = stats[stat]
	return if column then column[player] or 0 else 0
end

-- The best player of each stat that anyone scored in, up to three awards.
function RoundStats.GetAwards(): { Award }
	local awards = {}
	for _, entry in ORDER do
		local best: Player?, bestValue = nil, entry.minimum - 1
		for player, value in stats[entry.stat] or {} do
			if player.Parent == Players and value > bestValue then
				best, bestValue = player, value
			end
		end
		if best and #awards < MAX_AWARDS then
			table.insert(awards, { title = entry.title, name = best.DisplayName, detail = entry.detail(bestValue) })
		end
	end
	return awards
end

function RoundStats.CaughtCount(): number
	local count = 0
	for _ in caught do
		count += 1
	end
	return count
end

function RoundStats.GetSummary(
	thievesWon: boolean,
	reason: string,
	outcome: { winner: string?, draw: boolean, early: boolean }
): Summary
	local thiefRows = {}
	for _, entry in thieves do
		local catch = caught[entry.player]
		table.insert(thiefRows, {
			userId = entry.player.UserId,
			name = entry.name,
			artifacts = RoundStats.Get(entry.player, "ArtifactsExtracted"),
			caughtAt = if catch then catch.at else nil,
			caughtBy = if catch then catch.by else nil,
		})
	end
	local guardRows = {}
	for _, entry in guards do
		table.insert(
			guardRows,
			{ userId = entry.player.UserId, name = entry.name, catches = RoundStats.Get(entry.player, "ThievesCaught") }
		)
	end
	return {
		thievesWon = thievesWon,
		winner = outcome.winner,
		draw = outcome.draw,
		early = outcome.early,
		reason = reason,
		seconds = math.max(0, workspace:GetServerTimeNow() - startedAt),
		thieves = thiefRows,
		guards = guardRows,
		awards = RoundStats.GetAwards(),
	}
end

return RoundStats
