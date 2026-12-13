--!strict
-- The thieves' helicopter and the figures that ride in it, for the intro cutscene. Everything is built from anchored parts
-- on the client that plays the scene, touches nothing and casts no shadow; destroy a `Model` to remove it.
-- The helicopter's forward is -Z, its side doors are open, and the origin is the middle of the cabin.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeliModel = {}

export type Heli = {
	Model: Model,
	-- How far a rider sits out from `HeliModel.Seats`: the modelled helicopter's hull is wider than the drawn one's.
	SeatOut: number,
	Body: BasePart, -- a part at the origin, for sounds
	-- Puts the aircraft at `at` and turns the rotors and lights for the time `t`.
	Place: (at: CFrame, t: number) -> (),
	-- Points the searchlight from the nose at `target`, or puts it out. Call after Place.
	Aim: (target: Vector3?) -> (),
}

export type Figure = {
	Model: Model,
	-- `root` is the middle of the torso; the angles are in degrees and positive swings the limb forwards. `stride` swings
	-- the legs the opposite way to each other, and the arms against them, as in a walk or a run.
	Pose: (root: CFrame, hip: number, knee: number, arm: number, stride: number?) -> (),
}

-- Where the figures sit in the cabin: the first four in the two doors, with their legs hanging out.
HeliModel.Seats = {
	CFrame.new(3.1, -1.1, -0.9) * CFrame.Angles(0, math.rad(-90), 0),
	CFrame.new(-3.1, -1.1, -0.9) * CFrame.Angles(0, math.rad(90), 0),
	CFrame.new(3.1, -1.1, 1.3) * CFrame.Angles(0, math.rad(-90), 0),
	CFrame.new(-3.1, -1.1, 1.3) * CFrame.Angles(0, math.rad(90), 0),
	CFrame.new(-0.9, -1.1, 0.4) * CFrame.Angles(0, math.rad(90), 0),
	CFrame.new(0.9, -1.1, 0.4) * CFrame.Angles(0, math.rad(-90), 0),
}

local LEG = 1.1 -- each half of a figure's leg

local PAINT = Color3.fromRGB(62, 74, 100)
local DARK = Color3.fromRGB(28, 32, 42)
local BLADE = Color3.fromRGB(16, 17, 20)
local BEAM = Color3.fromRGB(255, 238, 190)

local function part(model: Model, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): Part
	local made = Instance.new("Part")
	made.Size = size
	made.CFrame = cframe
	made.Color = color
	made.Material = material or Enum.Material.Metal
	made.Anchored = true
	made.CanCollide = false
	made.CanQuery = false
	made.CanTouch = false
	made.CastShadow = false
	made.Parent = model
	return made
end

-- A rounded shape filling `size`.
local function ellipsoid(model: Model, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): Part
	local made = part(model, size, cframe, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = made
	return made
end

-- A round bar running front to back.
local function tube(model: Model, length: number, width: number, at: Vector3, color: Color3): Part
	local made =
		part(model, Vector3.new(length, width, width), CFrame.new(at) * CFrame.Angles(0, math.rad(90), 0), color)
	made.Shape = Enum.PartType.Cylinder
	return made
end

local function glow(on: BasePart, color: Color3, range: number, brightness: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = on
end

-- A lamp that still shows as a dot when the helicopter is a long way off.
local function lamp(model: Model, at: Vector3, color: Color3): (Part, BillboardGui)
	local bulb = part(model, Vector3.one * 0.7, CFrame.new(at), color, Enum.Material.Neon)
	bulb.Shape = Enum.PartType.Ball
	local flare = Instance.new("BillboardGui")
	flare.Size = UDim2.fromOffset(7, 7)
	flare.LightInfluence = 0
	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromScale(1, 1)
	dot.BackgroundColor3 = color
	dot.BorderSizePixel = 0
	Instance.new("UICorner", dot).CornerRadius = UDim.new(0.5, 0)
	dot.Parent = flare
	flare.Parent = bulb
	return bulb, flare
end

function HeliModel.Create(): Heli
	local model = Instance.new("Model")
	model.Name = "IntroHelicopter"

	local body = part(model, Vector3.one, CFrame.identity, DARK)
	body.Transparency = 1

	-- Hull and rotors: the modelled helicopter (Build.HeliAsset, from Blender) when the place has it, else drawn from parts.
	local asset = ReplicatedStorage:FindFirstChild("HeliAsset")
	local hub = CFrame.new(0, 6.3, 1)
	local tailHub = CFrame.new(0.95, 1.6, 23)
	local blades: { BasePart } = {}
	local tailBlades: { BasePart } = {}
	local spinners: { { Part: BasePart, Rest: CFrame, Hub: CFrame, Axis: Vector3, Speed: number } } = {}
	if asset then
		for _, original in asset:GetChildren() do
			local copy = original:Clone() :: BasePart
			copy.Parent = model
			local hubPoint = copy:GetAttribute("SpinHub")
			if typeof(hubPoint) == "Vector3" then
				table.insert(spinners, {
					Part = copy,
					Rest = copy.CFrame,
					Hub = CFrame.new(hubPoint),
					Axis = copy:GetAttribute("SpinAxis") :: Vector3,
					Speed = math.rad(copy:GetAttribute("SpinSpeed") :: number) * 0.6,
				})
			end
		end
	else
		-- The cabin: a floor and a roof with the doors open between them, rounded off front and back.
		part(model, Vector3.new(7.2, 0.6, 8), CFrame.new(0, -2.9, 0.2), DARK)
		part(model, Vector3.new(7.2, 0.6, 8.4), CFrame.new(0, 2.9, 0.2), PAINT)
		ellipsoid(model, Vector3.new(6.2, 3.2, 11), CFrame.new(0, 3.5, 1), PAINT)
		-- The belly glows a little: from the atrium floor it is all there is to see, and no light reaches it that far off.
		ellipsoid(
			model,
			Vector3.new(7.4, 3, 12),
			CFrame.new(0, -2.9, -0.4),
			Color3.fromRGB(46, 56, 84),
			Enum.Material.Neon
		)
		part(model, Vector3.new(7.2, 5.6, 2.6), CFrame.new(0, 0, 3.6), PAINT)
		ellipsoid(model, Vector3.new(6.8, 6, 7), CFrame.new(0, 0.1, 5), PAINT)
		ellipsoid(model, Vector3.new(7.2, 6.2, 7), CFrame.new(0, -0.1, -4.9), PAINT)
		local cockpit = ellipsoid(
			model,
			Vector3.new(6.2, 3.6, 4.8),
			CFrame.new(0, 0.8, -6.4),
			Color3.fromRGB(96, 160, 200),
			Enum.Material.Neon
		)
		cockpit.Transparency = 0.35
		for _, side in { -1, 1 } do
			part(model, Vector3.new(0.4, 5.2, 0.5), CFrame.new(side * 3.45, 0, -2.3), DARK)
			part(model, Vector3.new(0.2, 4.8, 3.2), CFrame.new(side * 3.8, 0, 4), DARK) -- the door, slid back
			part(model, Vector3.new(0.1, 0.35, 6), CFrame.new(side * 3.65, -2.2, 1), Color3.fromRGB(190, 60, 50))
			tube(model, 11, 0.5, Vector3.new(side * 3.4, -5.4, -0.4), DARK) -- skid
			for _, z in { -2.8, 2.4 } do
				part(model, Vector3.new(0.35, 2.2, 0.35), CFrame.new(side * 3.1, -4.3, z), DARK)
			end
		end

		-- The tail.
		tube(model, 9, 2.4, Vector3.new(0, 0.6, 11.5), PAINT)
		tube(model, 8, 1.4, Vector3.new(0, 0.9, 19), PAINT)
		part(model, Vector3.new(0.4, 5.4, 2.2), CFrame.new(0, 2.6, 23) * CFrame.Angles(math.rad(30), 0, 0), PAINT)
		part(model, Vector3.new(6.4, 0.3, 1.6), CFrame.new(0, 0.9, 19.5), PAINT)

		-- The rotors.
		part(model, Vector3.new(0.9, 1.8, 0.9), CFrame.new(0, 5.4, 1), DARK)
		blades = {
			part(model, Vector3.new(34, 0.15, 1.2), hub, BLADE),
			part(model, Vector3.new(1.2, 0.15, 34), hub, BLADE),
		}
		local disc = part(
			model,
			Vector3.new(0.05, 34, 34),
			hub * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(190, 200, 215),
			Enum.Material.SmoothPlastic
		)
		disc.Shape = Enum.PartType.Cylinder
		disc.Transparency = 0.93
		tailBlades = {
			part(model, Vector3.new(0.15, 6, 0.6), tailHub, BLADE),
			part(model, Vector3.new(0.15, 0.6, 6), tailHub, BLADE),
		}
	end

	-- Lights: red and green on the sides, a white strobe on the tail, a red beacon under the belly.
	lamp(model, Vector3.new(-3.9, -1.4, -3.4), Color3.fromRGB(255, 40, 40))
	lamp(model, Vector3.new(3.9, -1.4, -3.4), Color3.fromRGB(60, 255, 90))
	local strobe, strobeFlare = lamp(model, Vector3.new(0, 5.3, 24.4), Color3.new(1, 1, 1))
	local beacon, beaconFlare = lamp(model, Vector3.new(0, -4.5, 1), Color3.fromRGB(255, 40, 40))
	glow(beacon, beacon.Color, 10, 0.8)
	-- Warm light inside the cabin, and a cool wash each side so the body stands out from the night sky.
	for _, spec in
		{
			{ Vector3.new(0, 2, 0), Color3.fromRGB(255, 190, 130), 8, 0.7 },
			{ Vector3.new(-9, 3, -3), Color3.fromRGB(196, 210, 235), 22, 0.9 },
			{ Vector3.new(9, 3, -3), Color3.fromRGB(196, 210, 235), 22, 0.9 },
		} :: { { any } }
	do
		local source = part(model, Vector3.one * 0.2, CFrame.new(spec[1]), DARK)
		source.Transparency = 1
		glow(source, spec[2], spec[3], spec[4])
	end

	-- The searchlight under the nose: a narrow cone, short enough not to outshine the aircraft.
	local searchlight = part(
		model,
		Vector3.one * 0.9,
		if asset then CFrame.new(0, -4.1, -11) else CFrame.new(0, -3.8, -6),
		BEAM,
		Enum.Material.Neon
	)
	searchlight.Shape = Enum.PartType.Ball
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Angle = 30
	spot.Range = 60 -- the engine's limit
	spot.Brightness = 8
	spot.Color = BEAM
	spot.Shadows = false
	spot.Parent = searchlight
	local near = Instance.new("Attachment")
	near.Parent = searchlight
	local far = Instance.new("Attachment")
	far.Parent = searchlight
	local beam = Instance.new("Beam")
	beam.Attachment0 = near
	beam.Attachment1 = far
	beam.Color = ColorSequence.new(BEAM)
	beam.Width0 = 1
	beam.Width1 = 13
	beam.Transparency = NumberSequence.new(0.6, 1)
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Parent = searchlight

	-- At low graphics quality the hull is black against the night sky; a warm edge keeps its shape readable.
	local edge = Instance.new("Highlight")
	edge.FillColor = Color3.fromRGB(255, 190, 130)
	edge.FillTransparency = 0.88
	edge.OutlineColor = Color3.fromRGB(255, 200, 140)
	edge.OutlineTransparency = 0.45
	edge.DepthMode = Enum.HighlightDepthMode.Occluded
	edge.Parent = model

	model.WorldPivot = CFrame.identity
	model.Parent = workspace

	return {
		Model = model,
		SeatOut = if asset then 1.3 else 0,
		Body = body,
		Place = function(at: CFrame, t: number)
			model:PivotTo(at)
			local spin = at * hub * CFrame.Angles(0, t * 23, 0)
			for _, blade in blades do
				blade.CFrame = spin
			end
			for _, rotor in spinners do
				rotor.Part.CFrame = at
					* rotor.Hub
					* CFrame.fromAxisAngle(rotor.Axis, t * rotor.Speed)
					* rotor.Hub:Inverse()
					* rotor.Rest
			end
			local tailSpin = at * tailHub * CFrame.Angles(t * 29, 0, 0)
			for _, blade in tailBlades do
				blade.CFrame = tailSpin
			end
			local flash = t % 1.1 < 0.09
			strobe.Transparency = if flash then 0 else 1
			strobeFlare.Enabled = flash
			local on = t % 0.8 < 0.4
			beacon.Transparency = if on then 0 else 1
			beaconFlare.Enabled = on
		end,
		Aim = function(target: Vector3?)
			local on = target ~= nil
			spot.Enabled = on
			beam.Enabled = on
			searchlight.Transparency = if on then 0 else 1
			if target then
				searchlight.CFrame = CFrame.lookAt(searchlight.Position, target)
				far.Position = Vector3.new(0, 0, -math.min(70, (target - searchlight.Position).Magnitude))
			end
		end,
	}
end

-- A thief as they enter the museum: the plain faceless figure in one colour (see ThiefOutfit).
function HeliModel.Figure(color: Color3): Figure
	local model = Instance.new("Model")
	model.Name = "IntroThief"
	local plastic = Enum.Material.SmoothPlastic
	local function piece(size: Vector3): Part
		return part(model, size, CFrame.identity, color, plastic)
	end
	local torso = piece(Vector3.new(2, 2, 1))
	local head = piece(Vector3.one * 1.2)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.one * 1.25
	mesh.Parent = head
	local limbs = {}
	for i, side in { -1, 1 } do
		limbs[i] = {
			side = side,
			thigh = piece(Vector3.new(0.95, LEG, 0.95)),
			shin = piece(Vector3.new(0.9, LEG, 0.9)),
			arm = piece(Vector3.new(0.85, 2, 0.85)),
		}
	end
	model.Parent = workspace

	return {
		Model = model,
		Pose = function(root: CFrame, hip: number, knee: number, arm: number, stride: number?)
			torso.CFrame = root
			head.CFrame = root * CFrame.new(0, 1.6, 0)
			local swing = stride or 0
			for _, limb in limbs do
				local top = root
					* CFrame.new(limb.side * 0.5, -1, 0)
					* CFrame.Angles(math.rad(hip + swing * limb.side), 0, 0)
				limb.thigh.CFrame = top * CFrame.new(0, -LEG / 2, 0)
				local bend = top * CFrame.new(0, -LEG, 0) * CFrame.Angles(math.rad(knee), 0, 0)
				limb.shin.CFrame = bend * CFrame.new(0, -LEG / 2, 0)
				local shoulder = root
					* CFrame.new(limb.side * 1.45, 0.8, 0)
					* CFrame.Angles(math.rad(arm - swing * limb.side), 0, 0)
				limb.arm.CFrame = shoulder * CFrame.new(0, -0.8, 0)
			end
		end,
	}
end

-- How high the middle of a figure's torso is above its feet with its legs bent like this.
function HeliModel.RootHeight(hip: number, knee: number): number
	return 1 + LEG * math.cos(math.rad(hip)) + LEG * math.cos(math.rad(hip + knee))
end

return HeliModel
