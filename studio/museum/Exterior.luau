--!strict
-- The museum's outside for the intro shots (T54, T64): the Portico on the Entrance Hall's front wall and lamp posts along the
-- front. Both are Blender pieces (blender/grand/exterior.py, file "Exterior"). Until that file is uploaded, listed in
-- AssetIds and added to `Build.Kit`, the kit has no Portico and this does nothing, so a rebuild never fails for want of it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Kit = require(script.Parent.Kit)
local MuseumPlan = require(ReplicatedStorage.MuseumPlan)

local Exterior = {}

local FRONT_Z = 150 -- the Entrance Hall's outer wall (MuseumPlan.HalfSize.Y)
local LAMP_X = { -90, -60, 60, 90 }

function Exterior.Build(museum: Instance)
	local kit = ServerStorage:FindFirstChild("MuseumKit")
	if not (kit and kit:FindFirstChild("Portico")) then
		return
	end
	local model = Kit.model(museum, "Exterior")
	Kit.put(model, "Portico", CFrame.new(0, 0, FRONT_Z), nil)
	if kit:FindFirstChild("Lamppost") then
		for _, x in LAMP_X do
			Kit.put(model, "Lamppost", CFrame.new(x, 0, FRONT_Z + 14), nil)
		end
	end
end

assert(MuseumPlan.HalfSize.Y == FRONT_Z, "Exterior.FRONT_Z no longer matches the museum's front wall")

return Exterior
