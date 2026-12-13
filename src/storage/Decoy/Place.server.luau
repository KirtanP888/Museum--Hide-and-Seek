--!strict
-- Two uses. Leaves a copy of the thief to send a guard the wrong way (DecoyService).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DecoyService = require(ServerScriptService.DecoyService)
local ThiefController = require(ReplicatedStorage.ThiefController)

local USES = 2
local COOLDOWN = 3 -- seconds, so a double click doesn't spend both

local tool = script.Parent :: Tool
local lastPlaced = -COOLDOWN
tool:SetAttribute("Uses", USES) -- the thief HUD shows it

tool.Activated:Connect(function()
	local player = Players:GetPlayerFromCharacter(tool.Parent :: Instance)
	local uses = tool:GetAttribute("Uses") :: number
	if not player or uses <= 0 or os.clock() - lastPlaced < COOLDOWN or not DecoyService.Place(player) then
		return
	end
	lastPlaced = os.clock()
	tool:SetAttribute("Uses", uses - 1)
	ThiefController.Tell(player, "Decoy placed. A guard who breaks it is blinded")
	if uses == 1 then
		Debris:AddItem(tool, 3) -- not at once: the message's own timer would go with this script
	end
end)
