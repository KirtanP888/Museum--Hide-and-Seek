--!strict
-- Puts a sensor on the floor in front of the guard (MotionSensors holds the rules: how many, what they do).

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local MotionSensors = require(ServerScriptService.MotionSensors)

local PLACE_DISTANCE = 4 -- studs in front of the guard
local PLACE_COOLDOWN = 1

local tool = script.Parent :: Tool
local lastPlaced = -PLACE_COOLDOWN

tool.Activated:Connect(function()
	local character = tool.Parent :: Model
	local guard = Players:GetPlayerFromCharacter(character)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (guard and root) or os.clock() - lastPlaced < PLACE_COOLDOWN then
		return
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	local from = root.Position + root.CFrame.LookVector * PLACE_DISTANCE
	local floor = workspace:Raycast(from, -Vector3.yAxis * 6, params)
	if floor then
		lastPlaced = os.clock()
		MotionSensors.Place(guard, floor.Position)
	end
end)
