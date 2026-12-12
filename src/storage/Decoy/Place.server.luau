--!strict
-- One use. Leaves a copy of the thief to send a guard the wrong way (DecoyService).

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local DecoyService = require(ServerScriptService.DecoyService)

local tool = script.Parent :: Tool
local used = false

tool.Activated:Connect(function()
	local player = Players:GetPlayerFromCharacter(tool.Parent :: Instance)
	if not used and player and DecoyService.Place(player) then
		used = true
		tool:Destroy()
	end
end)
