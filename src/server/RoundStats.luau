--!strict
-- Lightweight per-round stats, and the awards handed out for them when the round ends. RoundManager resets it at the start
-- of every round; ArtifactService and RoundManager add to it. Stats are keyed by player, and players who left are ignored.

local Players = game:GetService("Players")

export type Award = { title: string, name: string, detail: string }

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

local RoundStats = {}

function RoundStats.Reset()
	stats = {}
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

return RoundStats
