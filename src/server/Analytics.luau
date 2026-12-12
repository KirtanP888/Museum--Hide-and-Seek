--!strict
-- Every AnalyticsService event the game sends (the list and fields are in docs/tasks/T35.md). Rounds and catches are only
-- sent for rounds with a human guard. Events are recorded only from the published game, never from Studio. Nothing here
-- can stop a round: every call is wrapped.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MuseumPlan = require(ReplicatedStorage.MuseumPlan)

local CURRENCY = "Coins"

export type Round = {
	Ending: string, -- "Quota", "AllCaught", "TimeUp" or "GuardsLeft"
	ThievesWon: boolean,
	Seconds: number,
	Players: number,
	Guards: number,
	Map: string,
	Breach: string,
	Money: number,
	Quota: number,
}

local Analytics = {}

local function send(callback: () -> ())
	local ok, reason = pcall(callback)
	if not ok then
		warn(`Analytics: {reason}`)
	end
end

local function fields(first: string?, second: string?, third: string?): { [string]: string }
	local made = {}
	made[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = first
	made[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = second
	made[Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = third
	return made
end

-- A round belongs to nobody, but every event needs a player: any one still here will do, so it is counted once.
function Analytics.Round(round: Round)
	local player = Players:GetPlayers()[1]
	if not player then
		return
	end
	send(function()
		AnalyticsService:LogCustomEvent(
			player,
			"RoundEnded",
			math.floor(round.Seconds),
			fields(
				`Winner - {if round.ThievesWon then "Thieves" else "Guards"}`,
				`Ending - {round.Ending}`,
				`Map - {round.Map}`
			)
		)
		AnalyticsService:LogCustomEvent(
			player,
			"RoundSize",
			round.Players,
			fields(`Guards - {round.Guards}`, `Breach - {round.Breach}`)
		)
		-- the value is the percent of the quota that got out
		AnalyticsService:LogCustomEvent(
			player,
			"RoundMoney",
			if round.Quota > 0 then math.floor(round.Money / round.Quota * 100) else 0,
			fields(`Players - {round.Players}`, `Map - {round.Map}`)
		)
	end)
end

local function roomAt(position: Vector3): string
	local at = MuseumPlan.Origin:PointToObjectSpace(position)
	local storey = if at.Y >= MuseumPlan.Storey then 1 else 0
	local tall = nil
	for _, room in MuseumPlan.Rooms do
		if at.X >= room.X0 and at.X <= room.X1 and at.Z >= room.Z0 and at.Z <= room.Z1 then
			if room.Storey == storey then
				return room.Id
			elseif room.Tall then
				tall = room.Id
			end
		end
	end
	return tall or "Elsewhere"
end

-- `seconds` since the museum opened; `blend` is the thief's "BlendMode" when caught, nil if they were not blended.
function Analytics.Catch(thief: Player, position: Vector3, blend: string?, seconds: number)
	send(function()
		AnalyticsService:LogCustomEvent(
			thief,
			"ThiefCaught",
			math.floor(seconds),
			fields(`Room - {roomAt(position)}`, `Blend - {blend or "None"}`)
		)
	end)
end

-- Coins gained (`amount` > 0) or spent (`amount` < 0). `balance` is what the player has afterwards.
function Analytics.Coins(
	player: Player,
	amount: number,
	balance: number,
	kind: Enum.AnalyticsEconomyTransactionType,
	sku: string
)
	if amount == 0 then
		return
	end
	send(function()
		AnalyticsService:LogEconomyEvent(
			player,
			if amount > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
			CURRENCY,
			math.abs(amount),
			balance,
			kind.Name,
			sku
		)
	end)
end

return Analytics
