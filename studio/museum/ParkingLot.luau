--!strict
-- The car park in front of the museum, past the forecourt pool: tall street lights over an asphalt lot and a few parked cars
-- with their headlights on, so the ground in front of the building is not a dark void (T67). Plain parts, no Blender
-- piece: 14 street lights (one SpotLight each) and 8 cars (one SpotLight each for both headlights). World coordinates; the
-- baseplate's top is at y = 0 and the museum's front wall is at z = 150.

local ParkingLot = {}

local LOT_Z0, LOT_Z1 = 262, 346 -- the lot's near and far edges
local LOT_HALF = 150 -- half its width
local STALL = 14 -- studs between car centres
local POOL_WHITE = Color3.fromRGB(255, 236, 200)
local CARS = {
	Color3.fromRGB(150, 30, 30),
	Color3.fromRGB(30, 60, 120),
	Color3.fromRGB(200, 200, 205),
	Color3.fromRGB(35, 35, 40),
	Color3.fromRGB(40, 100, 70),
	Color3.fromRGB(210, 170, 40),
}

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function spot(
	parent: BasePart,
	face: Enum.NormalId,
	range: number,
	angle: number,
	brightness: number,
	color: Color3
)
	local light = Instance.new("SpotLight")
	light.Face = face
	light.Range = range
	light.Angle = angle
	light.Brightness = brightness
	light.Color = color
	light.Shadows = false
	light.Parent = parent
end

local function streetLight(parent: Instance, x: number, z: number, arm: number)
	local height = 24
	part(
		parent,
		"Pole",
		Vector3.new(0.9, height, 0.9),
		CFrame.new(x, height / 2, z),
		Color3.fromRGB(40, 42, 48),
		Enum.Material.Metal
	)
	part(
		parent,
		"Foot",
		Vector3.new(2.2, 1.4, 2.2),
		CFrame.new(x, 0.7, z),
		Color3.fromRGB(60, 62, 68),
		Enum.Material.Concrete
	)
	part(
		parent,
		"Arm",
		Vector3.new(arm, 0.6, 0.6),
		CFrame.new(x + arm / 2 * 0.9, height, z),
		Color3.fromRGB(40, 42, 48),
		Enum.Material.Metal
	)
	local head = part(
		parent,
		"Lamp",
		Vector3.new(3.2, 0.7, 1.8),
		CFrame.new(x + arm * 0.9, height - 0.3, z),
		POOL_WHITE,
		Enum.Material.Neon
	)
	spot(head, Enum.NormalId.Bottom, 62, 110, 3.2, Color3.fromRGB(255, 226, 180))
end

-- A parked car whose front faces -Z (towards the museum).
local function car(parent: Instance, x: number, z: number, color: Color3, lit: boolean)
	local model = Instance.new("Model")
	model.Name = "ParkedCar"
	local at = CFrame.new(x, 0, z)
	part(model, "Body", Vector3.new(6.6, 2.2, 14), at * CFrame.new(0, 2.0, 0), color)
	part(
		model,
		"Cabin",
		Vector3.new(5.8, 1.8, 7),
		at * CFrame.new(0, 4.0, 1.2),
		Color3.fromRGB(24, 30, 40),
		Enum.Material.Glass
	)
	part(model, "Roof", Vector3.new(6.0, 0.3, 6.2), at * CFrame.new(0, 5.0, 1.2), color)
	for _, sx in { -1, 1 } do
		for _, sz in { -4.4, 4.4 } do
			local wheel = part(
				model,
				"Wheel",
				Vector3.new(1.4, 2.4, 2.4),
				at * CFrame.new(sx * 3.2, 1.2, sz),
				Color3.fromRGB(20, 20, 22)
			)
			wheel.Shape = Enum.PartType.Cylinder
		end
		local headlamp = part(
			model,
			"Headlight",
			Vector3.new(1.6, 0.8, 0.3),
			at * CFrame.new(sx * 2.3, 2.4, -7.05),
			if lit then POOL_WHITE else Color3.fromRGB(150, 150, 150),
			if lit then Enum.Material.Neon else Enum.Material.Glass
		)
		part(
			model,
			"TailLight",
			Vector3.new(1.4, 0.6, 0.3),
			at * CFrame.new(sx * 2.4, 2.6, 7.05),
			Color3.fromRGB(150, 20, 20)
		)
		if lit and sx == 1 then
			headlamp.Name = "HeadlightBeam"
			spot(headlamp, Enum.NormalId.Front, 46, 70, 2.4, Color3.fromRGB(255, 240, 210))
		end
	end
	model.Parent = parent
end

function ParkingLot.Build(museum: Instance)
	local old = museum:FindFirstChild("ParkingLot")
	if old then
		old:Destroy()
	end
	local lot = Instance.new("Model")
	lot.Name = "ParkingLot"
	part(
		lot,
		"Asphalt",
		Vector3.new(LOT_HALF * 2, 0.3, LOT_Z1 - LOT_Z0),
		CFrame.new(0, 0.15, (LOT_Z0 + LOT_Z1) / 2),
		Color3.fromRGB(34, 36, 40),
		Enum.Material.Asphalt
	)
	-- Stall lines: two rows facing the museum, an aisle between them
	for _, row in { LOT_Z0 + 12, LOT_Z1 - 12 } do
		for i = -10, 10 do
			part(
				lot,
				"Line",
				Vector3.new(0.4, 0.05, 15),
				CFrame.new(i * STALL - STALL / 2, 0.33, row),
				Color3.fromRGB(215, 215, 205)
			)
		end
	end
	-- Street lights: along the near and far edges, and down the aisle
	for i = -3, 3 do
		streetLight(lot, i * 44, LOT_Z0 - 3, 0)
		streetLight(lot, i * 44 + 22, LOT_Z1 + 3, 0)
	end
	-- Parked cars, most with their headlights on
	local rng = Random.new(67)
	local row = 0
	for _, z in { LOT_Z0 + 12, LOT_Z1 - 12 } do
		for i = -9, 9 do
			if rng:NextNumber() < 0.36 then
				car(lot, i * STALL, z, CARS[rng:NextInteger(1, #CARS)], rng:NextNumber() < 0.7)
			end
		end
		row += 1
	end
	lot.Parent = museum
end

return ParkingLot
