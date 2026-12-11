--!strict
-- Selects the museum's exhibits during intermission. ReplicatedStorage.Exhibits holds the offstage models.
-- Each bay's "Exhibit" attribute tells ExhibitClient what to put on its signs.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ExhibitCatalogue = require(ReplicatedStorage.ExhibitCatalogue)
local ThiefController = require(ReplicatedStorage.ThiefController)

local EXHIBITS_PER_ROUND = 5

local ExhibitService = {}

local pool = ReplicatedStorage:WaitForChild("Exhibits") :: Folder
local rng = Random.new()
local bays: { Model } = {}
local previous: { [string]: boolean } = {}

local function draw(): { ExhibitCatalogue.Exhibit }
	local candidates = table.clone(ExhibitCatalogue)
	repeat
		rng:Shuffle(candidates)
		local chosen = table.move(candidates, 1, EXHIBITS_PER_ROUND, 1, {})
		for _, exhibit in chosen do
			if not previous[exhibit.Id] then
				return chosen
			end
		end
	until false
end

local function clear(bay: Model)
	local old = bay:FindFirstChild(bay:GetAttribute("Exhibit") or "")
	if old then
		ThiefController.Release(old)
		old.Parent = pool
	end
	bay:SetAttribute("Exhibit", nil)
end

local function show(bay: Model, exhibit: ExhibitCatalogue.Exhibit)
	local model = pool:FindFirstChild(exhibit.Id) :: Model
	model:PivotTo(bay:GetPivot())
	model.Parent = bay
	bay:SetAttribute("Exhibit", exhibit.Id)

	for _, light in bay:GetDescendants() do
		if light:IsA("SpotLight") and light:HasTag("ExhibitLight") then
			light.Color = if light.Name == "Back" then exhibit.Back else exhibit.Key
			light.Brightness = exhibit.Brightness
		end
	end
end

function ExhibitService.Start()
	for _, instance in CollectionService:GetTagged("ExhibitBay") do
		if instance:IsA("Model") and instance:IsDescendantOf(workspace) then
			table.insert(bays, instance)
		end
	end
	assert(#bays == EXHIBITS_PER_ROUND, "Museum bay count must match EXHIBITS_PER_ROUND")
	assert(#ExhibitCatalogue > EXHIBITS_PER_ROUND, "The exhibit pool must allow more than one lineup")
	for _, exhibit in ExhibitCatalogue do
		local model = pool:FindFirstChild(exhibit.Id)
		assert(
			model and model:IsA("Model"),
			`ReplicatedStorage.Exhibits.{exhibit.Id} is missing: run studio/museum/Build`
		)
	end
end

-- Only RoundManager calls this, once at the start of each intermission.
function ExhibitService.PrepareRound()
	local chosen = draw()
	for _, bay in bays do
		clear(bay)
	end
	table.clear(previous)
	for i, exhibit in chosen do
		show(bays[i], exhibit)
		previous[exhibit.Id] = true
		task.wait() -- move one exhibit per frame
	end
end

return ExhibitService
