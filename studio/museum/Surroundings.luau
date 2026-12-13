--!strict
-- A low-detail night city round the museum (T65), so the helicopter's flight and the exterior shots are not over empty
-- space. The shapes are Blender pieces (blender/grand/city.py, file "City"): towers and blocks with lit windows, trees and
-- bamboo for the gardens. Until that file is uploaded, listed in AssetIds and added to `Build.Kit`, the kit has no TowerA
-- and this does nothing. No lights: the windows are Neon, and every part is for looking at (no collision, no shadow).

local ServerStorage = game:GetService("ServerStorage")

local Kit = require(script.Parent.Kit)

local Surroundings = {}

local CELL = 130 -- studs between buildings
local REACH = 7 -- cells either way from the museum: the baseplate reaches 1,024 studs
local HOLE_X, HOLE_Z = 330, 300 -- nothing taller than a tree inside this: the museum and its gardens
local LOBBY_X, LOBBY_Z0, LOBBY_Z1 = 220, 400, 800 -- the lobby, which is at z = 600
local GROUND = -1 -- Kit.put adds the museum's 1-stud lift; the baseplate's top is at 0
local WINDOWS = { Color3.fromRGB(255, 190, 100), Color3.fromRGB(255, 214, 150), Color3.fromRGB(190, 220, 255) }

local function place(model: Instance, piece: string, x: number, z: number, facing: number, colour: Color3?)
	for _, part in Kit.put(model, piece, CFrame.new(x, GROUND, z) * CFrame.Angles(0, math.rad(facing), 0), nil) do
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		if part.Name == "Windows" then
			part.Material = Enum.Material.Neon
			part.Color = colour or WINDOWS[1]
			part.Transparency = 0
		end
	end
end

function Surroundings.Build(museum: Instance)
	local kit = ServerStorage:FindFirstChild("MuseumKit")
	if not (kit and kit:FindFirstChild("TowerA")) then
		return
	end
	local model = Kit.model(museum, "Surroundings")
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local rng = Random.new(65)
	local near = { "BlockA", "BlockB" }
	local far = { "TowerA", "TowerB", "BlockB", "TowerB" }
	local count = 0
	for i = -REACH, REACH do
		for j = -REACH, REACH do
			local x = i * CELL + rng:NextInteger(-22, 22)
			local z = j * CELL + rng:NextInteger(-22, 22)
			local inHole = math.abs(x) < HOLE_X and math.abs(z) < HOLE_Z
			local inLobby = math.abs(x) < LOBBY_X and z > LOBBY_Z0 and z < LOBBY_Z1
			if not inHole and not inLobby and rng:NextNumber() < 0.78 then
				local distance = math.max(math.abs(x), math.abs(z))
				local list = if distance > 620 then far else near
				place(
					model,
					list[rng:NextInteger(1, #list)],
					x,
					z,
					rng:NextInteger(0, 3) * 90,
					WINDOWS[rng:NextInteger(1, #WINDOWS)]
				)
				count += 1
			end
		end
	end
	-- The gardens round the forecourt pool, as in the night photograph
	if kit:FindFirstChild("Bamboo") then
		for _, side in { -1, 1 } do
			for k = 0, 3 do
				place(model, "Bamboo", side * 44, 176 + k * 9, rng:NextInteger(0, 359))
				place(model, "Tree", side * (70 + k * 22), 215 + rng:NextInteger(0, 30), rng:NextInteger(0, 359))
			end
		end
	end
	model:SetAttribute("Buildings", count)
end

return Surroundings
