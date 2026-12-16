--!strict
-- The museum's outside for the intro shots (T54, T64): a portico on the Entrance Hall's front wall, lit bays along every outer
-- wall, a golden crown round the atrium's lantern, lamp posts, a reflecting pool and warm uplights, so the building reads at
-- night and a wall blast (see IntroCutscene) goes off in light. The shapes are Blender pieces (blender/grand/exterior.py, file
-- "Exterior"). Until that file is uploaded, listed in AssetIds and added to `Build.Kit`, the kit has no Portico and this does
-- nothing, so a rebuild never fails for want of it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Kit = require(script.Parent.Kit)
local MuseumPlan = require(ReplicatedStorage.MuseumPlan)

local Exterior = {}

local FRONT_Z = 150 -- the Entrance Hall's outer wall (MuseumPlan.HalfSize.Y)
local SIDE_X = 186 -- the outer walls east and west
local WALL_HIDE = 0.9 -- how far into the 1 stud wall the portico may start
local BAY = 46 -- the width of the Facade piece
local PORTICO_HALF = 36 -- the front bays stop here, either side of the middle
local LAMP_X = { -90, -60, 60, 90 }
local CROWN_Y = 113 -- the atrium lantern's base (Atrium_Oculus in blender/grand/architecture.py)
local WARM = Color3.fromRGB(255, 190, 110)

local function light(parent: Instance, at: Vector3, range: number, angle: number, brightness: number)
	local lamp = Instance.new("Part")
	lamp.Name = "Uplight"
	lamp.Size = Vector3.one
	lamp.Transparency = 1
	lamp.Anchored = true
	lamp.CanCollide = false
	lamp.CanQuery = false
	lamp.CanTouch = false
	lamp.CastShadow = false
	lamp.CFrame = CFrame.new(at)
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Top
	spot.Range = range
	spot.Angle = angle
	spot.Brightness = brightness
	spot.Color = WARM
	spot.Shadows = false
	spot.Parent = lamp
	lamp.Parent = parent
end

-- The windows, the crown's flames and its ring are lit from within, not by a lamp
local function glow(parts: { BasePart })
	for _, part in parts do
		if part.Name == "Windows" or part.Name == "Glow" then
			part.Material = Enum.Material.Neon
			part.Color = Color3.fromRGB(255, 150, 60)
			part.Transparency = 0
			part.CastShadow = false
		end
	end
end

local function put(model: Instance, piece: string, x: number, z: number, facing: number, y: number?): { BasePart }
	local parts = Kit.put(model, piece, CFrame.new(x, y or 0, z) * CFrame.Angles(0, math.rad(facing), 0), nil)
	glow(parts)
	return parts
end

function Exterior.Build(museum: Instance)
	local kit = ServerStorage:FindFirstChild("MuseumKit")
	if not (kit and kit:FindFirstChild("Portico")) then
		return
	end
	assert(
		MuseumPlan.HalfSize.Y == FRONT_Z and MuseumPlan.HalfSize.X == SIDE_X,
		"Exterior no longer matches the museum's walls"
	)
	local model = Kit.model(museum, "Exterior")
	local lamps = Instance.new("Folder")
	lamps.Name = "Uplights"
	lamps.Parent = model

	for _, part in put(model, "Portico", 0, FRONT_Z, 0) do
		-- The stone block reaches 3 studs into the hall and its slope shows through the back wall (T184): keep every piece
		-- behind the wall's room face, inside the wall's thickness
		local back = part.Position.Z - part.Size.Z / 2
		local limit = FRONT_Z - WALL_HIDE
		if back < limit then
			part.CFrame += Vector3.new(0, 0, limit - back)
		end
	end
	for _, x in { -26, -9, 9, 26 } do -- a wash of light on the columns, as in a floodlit museum
		light(lamps, Vector3.new(x, 1.4, FRONT_Z + 24.5) + MuseumPlan.Origin.Position, 60, 75, 7)
	end

	if kit:FindFirstChild("Facade") then
		local function bay(x: number, z: number, facing: number, outX: number, outZ: number)
			put(model, "Facade", x, z, facing) -- the walls are 52 studs tall: a bay for each storey
			put(model, "Facade", x, z, facing, 26)
			light(lamps, Vector3.new(x + outX * 5, 1.4, z + outZ * 5) + MuseumPlan.Origin.Position, 34, 80, 2.4)
		end
		for _, side in { -1, 1 } do
			for i = 0, 2 do -- the front wall, either side of the portico
				bay(side * (PORTICO_HALF + BAY / 2 + BAY * i), FRONT_Z, 0, 0, 1)
			end
			for i = 0, 3 do -- the back wall
				bay(side * (BAY / 2 + BAY * i), -FRONT_Z, 180, 0, -1)
			end
		end
		for _, side in { -1, 1 } do -- the east and west walls
			for i = -3, 2 do
				bay(side * SIDE_X, BAY / 2 + BAY * i, if side > 0 then 90 else -90, side, 0)
			end
		end
	end

	if kit:FindFirstChild("Crown") then
		put(model, "Crown", 0, 0, 22.5, CROWN_Y)
		light(lamps, Vector3.new(0, CROWN_Y + 4, 0) + MuseumPlan.Origin.Position, 60, 120, 1.5)
	end
	if kit:FindFirstChild("Lamppost") then
		for _, x in LAMP_X do
			put(model, "Lamppost", x, FRONT_Z + 14, 0)
		end
	end

	-- A still pool in the forecourt, to double the floodlit front, as in the night photograph
	local pool = Instance.new("Part")
	pool.Name = "ReflectingPool"
	pool.Size = Vector3.new(56, 0.2, 26)
	pool.CFrame = MuseumPlan.Origin * CFrame.new(0, 0.15, FRONT_Z + 40)
	pool.Anchored = true
	pool.CanCollide = false
	pool.CanQuery = false
	pool.CanTouch = false
	pool.Material = Enum.Material.Glass
	pool.Color = Color3.fromRGB(14, 22, 40)
	pool.Reflectance = 0.55
	pool.Parent = model
end

return Exterior
