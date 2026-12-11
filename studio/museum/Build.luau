--!strict
-- Builds Workspace.Museum and ReplicatedStorage.Exhibits from the Blender pieces. Run in Studio, in Edit mode, with
-- studio.project.json synced; the result is saved in the place, like the lobby. Safe to run again:
--     require(game.ServerStorage.StudioBuild.Build).All()

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Assets = require(script.Parent.Assets)
local Furnish = require(script.Parent.Furnish)
local Kit = require(script.Parent.Kit)
local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local Shell = require(script.Parent.Shell)

local Build = {}

-- Reads the shared pieces into ServerStorage.MuseumKit. Needed once, and after an upload.
function Build.Kit()
	Assets.LoadKit({ "Architecture", "Roofs", "Furniture", "Statues", "Centerpiece" })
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

-- Late afternoon: low sun through the glass roofs, and dim enough inside for the lamps to matter.
function Build.Lighting()
	Lighting.LightingStyle = Enum.LightingStyle.Realistic
	Lighting.ClockTime = 16.9
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(58, 50, 46)
	Lighting.OutdoorAmbient = Color3.fromRGB(88, 78, 74)
	Lighting.EnvironmentDiffuseScale = 0.25
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ExposureCompensation = 0.1
	Lighting.ShadowSoftness = 0.25
end

function Build.All()
	Build.Lighting()
	Build.Kit()
	Build.Museum()
	Build.Exhibits()
	ServerStorage.MuseumKit:Destroy() -- everything is placed; Kit loads it again if needed
end

return Build
