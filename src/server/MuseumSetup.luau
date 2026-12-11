--!strict
-- Gets Workspace.Museum (built in Studio by studio/museum/Build.luau) ready for a round: puts artifacts on stands and
-- picks the thieves' breach (BreachService) from Museum.Spots, where the builder marked everywhere they can go.

local CollectionService = game:GetService("CollectionService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local BreachService = require(ServerScriptService.BreachService)

-- What the round added, where the guard can start, and how the thieves get in (they start at its Spawns).
export type Round = { Folder: Folder, Spawns: { CFrame }, Breach: BreachService.Breach }

local ARTIFACT_COUNT = 3
local ARTIFACT_SPACING = 70 -- studs between artifacts, so one guard can't stand by two
local STAND_SIZE = Vector3.new(2.4, 3.2, 2.4)
local GUARD_DISTANCE = 50 -- studs the guard starts from the breach, at least

local MuseumSetup = {}

local rng = Random.new()

local function getSpots(museum: Instance, kind: string): { CFrame }
	local spots = {}
	for _, marker in (museum:FindFirstChild("Spots") :: Instance):GetChildren() do
		if marker.Name == kind then
			table.insert(spots, (marker :: CFrameValue).Value)
		end
	end
	return spots
end

-- Random spots of a kind, each at least `spacing` from the others.
local function pickSpots(museum: Instance, kind: string, count: number, spacing: number): { CFrame }
	local spots = getSpots(museum, kind)
	rng:Shuffle(spots)
	local picked = {}
	for _, spot in spots do
		local clear = #picked < count
		for _, other in picked do
			clear = clear and (spot.Position - other.Position).Magnitude >= spacing
		end
		if clear then
			table.insert(picked, spot)
		end
	end
	assert(#picked == count, `Too few {kind} spots far enough apart`)
	return picked
end

local function placeArtifacts(museum: Instance, folder: Folder)
	local templates = ServerStorage.Artifacts:GetChildren()
	rng:Shuffle(templates)
	for i, spot in pickSpots(museum, "Artifact", ARTIFACT_COUNT, ARTIFACT_SPACING) do
		local stand = Instance.new("Part")
		stand.Name = "ArtifactStand"
		stand.Size = STAND_SIZE
		stand.Anchored = true
		stand.Material = Enum.Material.Marble
		stand.Color = Color3.fromRGB(52, 48, 54)
		stand.CFrame = spot * CFrame.new(0, STAND_SIZE.Y / 2, 0)

		local artifact = templates[i]:Clone() :: Model
		artifact:PivotTo(stand.CFrame * CFrame.new(0, (STAND_SIZE.Y + artifact:GetExtentsSize().Y) / 2, 0))
		artifact.Parent = stand
		CollectionService:AddTag(stand, "ArtifactStand")
		stand.Parent = folder
	end
	workspace:SetAttribute("ArtifactsTotal", ARTIFACT_COUNT)
	workspace:SetAttribute("ArtifactsStolen", 0)
end

-- Clears away the last round and sets out a new one.
function MuseumSetup.Prepare(): Round
	local museum = workspace:FindFirstChild("Museum")
	assert(museum, "Workspace.Museum is missing: run studio/museum/Build in Studio first")
	local old = museum:FindFirstChild("Round")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Round"
	folder.Parent = museum
	placeArtifacts(museum, folder)
	local breach = BreachService.Prepare(getSpots(museum, "Exit"))
	local spawns = {}
	for _, spawn in getSpots(museum, "Spawn") do
		if (spawn.Position - breach.CFrame.Position).Magnitude >= GUARD_DISTANCE then
			table.insert(spawns, spawn)
		end
	end
	return { Folder = folder, Spawns = spawns, Breach = breach }
end

return MuseumSetup
