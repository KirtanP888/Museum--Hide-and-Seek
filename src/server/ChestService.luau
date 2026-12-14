--!strict
-- Rolls a chest on the server and hands out what it gave. Paying for it, and every check, is MonetizationService's job.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ChestCatalogue = require(ReplicatedStorage.ChestCatalogue)
local CosmeticCatalogue = require(ReplicatedStorage.CosmeticCatalogue)
local PlayerDataService = require(ServerScriptService.PlayerDataService)

export type Result = { ItemId: string, Duplicate: boolean, Gems: number }

local ChestService = {}

local random = Random.new()

-- Gives the item, or its duplicate value in Gems to a player who already owns it.
function ChestService.Award(player: Player, item: CosmeticCatalogue.Item): Result
	if PlayerDataService.Owns(player, item.Id) then
		local gems = CosmeticCatalogue.DuplicateValue(item)
		PlayerDataService.AddCoins(player, gems)
		return { ItemId = item.Id, Duplicate = true, Gems = gems }
	end
	PlayerDataService.Grant(player, item.Id)
	return { ItemId = item.Id, Duplicate = false, Gems = 0 }
end

function ChestService.Open(player: Player, chest: ChestCatalogue.Chest): Result
	local item = ChestCatalogue.Roll(chest, os.time(), random:NextNumber(), random:NextNumber())
	return ChestService.Award(player, item)
end

return ChestService
