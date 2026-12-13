--!strict
-- Builds Workspace.Museum and ReplicatedStorage.Exhibits from the Blender pieces. Run in Studio, in Edit mode, with
-- studio.project.json synced; the result is saved in the place, like the lobby. Safe to run again:
--     require(game.ServerStorage.StudioBuild.Build).All()

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Assets = require(script.Parent.Assets)
local Exterior = require(script.Parent.Exterior)
local ParkingLot = require(script.Parent.ParkingLot)
local Surroundings = require(script.Parent.Surroundings)
local Furnish = require(script.Parent.Furnish)
local Kit = require(script.Parent.Kit)
local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local Shell = require(script.Parent.Shell)

local Build = {}

-- Reads the shared pieces into ServerStorage.MuseumKit. Needed once, and after an upload.
function Build.Kit()
	Assets.LoadKit({
		"Architecture",
		"Roofs",
		"Furniture",
		"Statues",
		"Centerpiece",
		"Exterior",
		"Helicopter",
		"City",
		"Course",
	})
end

-- The intro's helicopter (blender/grand/helicopter.py) as ReplicatedStorage.HeliAsset, in the frame `HeliModel` expects: the
-- middle of the cabin at the origin, the nose towards -Z (a kit piece's front is +Z, so it is turned half a way round). The
-- rotors carry the attributes SpinHub (a point in the model), SpinAxis and SpinSpeed (degrees a second). `HeliModel.Create`
-- uses it when it exists and draws its own helicopter when not. Run after `Build.Kit()`.
function Build.HeliAsset()
	local piece = ServerStorage.MuseumKit:FindFirstChild("Helicopter")
	assert(piece, "run Build.Kit() first: the kit has no Helicopter")
	local old = ReplicatedStorage:FindFirstChild("HeliAsset")
	if old then
		old:Destroy()
	end
	local cabin = Vector3.new(0, 4.5, -1.5) -- the middle of the open door, in the piece's own frame
	local turn = CFrame.Angles(0, math.pi, 0)
	local model = Instance.new("Model")
	model.Name = "HeliAsset"
	for _, original in piece:GetChildren() do
		local part = original:Clone() :: BasePart
		part:SetAttribute("Material", nil)
		part.CFrame = turn * CFrame.new(-cabin) * (original :: BasePart).CFrame
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		local centre = original:GetAttribute("SpinCenter")
		if typeof(centre) == "Vector3" then
			part:SetAttribute("SpinHub", turn:PointToWorldSpace(centre - cabin))
			part:SetAttribute("SpinAxis", turn:VectorToWorldSpace(original:GetAttribute("SpinAxis") :: Vector3))
		end
		for _, name in { "SpinCenter", "SpinRest", "SpinSwing" } do
			part:SetAttribute(name, nil)
		end
		if part.Color == Color3.new(0.92549, 0.690196, 0.360784) then -- the lit cabin windows
			part.Material = Enum.Material.Neon
			part.Transparency = 0
		end
		part.Parent = model
	end
	model.WorldPivot = CFrame.identity
	model.Parent = ReplicatedStorage
	return model
end

function Build.Museum()
	local old = workspace:FindFirstChild("Museum")
	if old then
		old:Destroy()
	end
	local museum = Instance.new("Model")
	museum.Name = "Museum"
	museum.WorldPivot = MuseumPlan.Origin
	museum.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- camera feeds can be far from the guard
	museum.Parent = workspace
	local spots = Instance.new("Folder")
	spots.Name = "Spots"
	spots.Parent = museum

	for _, room in MuseumPlan.Rooms do
		local model = Kit.model(museum, `Room_{room.Id}`)
		model.WorldPivot = MuseumPlan.GetCenter(room)
		model:SetAttribute("Title", room.Title)
		if room.Id == "Atrium" then
			Shell.BuildAtrium(model)
		else
			Shell.BuildRoom(model, room)
		end
		Furnish.Room(model, room)
		for _, part in model:GetDescendants() do
			if part:GetAttribute("Facing") then -- a thief can blend in beside it
				CollectionService:AddTag(part, "BlendProp")
			end
		end
		task.wait()
	end
	Furnish.Bays(museum)
	Exterior.Build(museum) -- nothing until the Exterior file is uploaded
	ParkingLot.Build(museum)
	Surroundings.Build(museum) -- nothing until the City file is uploaded
	return museum
end

-- All the exhibits, off stage. ExhibitService takes them out and puts them back.
function Build.Exhibits(only: { string }?)
	local folder = ReplicatedStorage:FindFirstChild("Exhibits") or Instance.new("Folder")
	folder.Name = "Exhibits"
	folder.Parent = ReplicatedStorage
	local ids = only
	if not ids then
		ids = {}
		for _, exhibit in require(ReplicatedStorage.ExhibitCatalogue) :: { any } do
			table.insert(ids :: { string }, exhibit.Id)
		end
	end
	for _, id in ids :: { string } do
		local old = folder:FindFirstChild(id)
		if old then
			old:Destroy()
		end
		local model = Assets.LoadExhibit(id)
		for _, part in model:GetDescendants() do
			if part:GetAttribute("Facing") then
				CollectionService:AddTag(part, "BlendProp")
			end
			if part:GetAttribute("SpinSpeed") then
				CollectionService:AddTag(part, "Spinner")
			end
		end
		model.Parent = folder
		task.wait()
	end
end

-- Moonlight through the glass roofs, with enough ambient fill to read the galleries between lamps.
function Build.Lighting()
	local function set(instance: Instance, properties: { [string]: any })
		for property, value in properties do
			(instance :: any)[property] = value
		end
	end
	local function effect(class: string): Instance
		local found = Lighting:FindFirstChildOfClass(class) or Instance.new(class :: any)
		found.Parent = Lighting
		return found
	end
	set(Lighting, {
		LightingStyle = Enum.LightingStyle.Realistic,
		ClockTime = 22.5,
		GeographicLatitude = 28,
		Brightness = 1.4,
		Ambient = Color3.fromRGB(45, 47, 55),
		OutdoorAmbient = Color3.fromRGB(48, 56, 77),
		EnvironmentDiffuseScale = 0.12,
		EnvironmentSpecularScale = 0.45,
		ExposureCompensation = 0.05,
		ShadowSoftness = 0.25,
	})
	set(effect("Sky"), { CelestialBodiesShown = true, MoonAngularSize = 10, StarCount = 1800 })
	set(effect("Atmosphere"), {
		Density = 0.18,
		Offset = 0.05,
		Color = Color3.fromRGB(179, 197, 231),
		Decay = Color3.fromRGB(74, 87, 125),
		Haze = 0.6,
		Glare = 0,
	})
	set(effect("ColorCorrectionEffect"), {
		TintColor = Color3.fromRGB(245, 248, 255),
		Contrast = 0.04,
		Saturation = -0.03,
	})
	set(effect("BloomEffect"), { Intensity = 0.35, Size = 24, Threshold = 1.7 })
	set(effect("SunRaysEffect"), { Enabled = false })
end

function Build.All()
	Build.Lighting()
	Build.Kit()
	Build.Museum()
	Build.Exhibits()
	ServerStorage.MuseumKit:Destroy() -- everything is placed; Kit loads it again if needed
end

return Build
