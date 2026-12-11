--!strict
-- Gets Workspace.Museum (built in Studio by studio/museum/Build.luau) ready for a round: puts artifacts on stands and
-- opens exits at places picked from Museum.Spots, where the builder marked everywhere they can go.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

export type Round = { Folder: Folder, Spawns: { CFrame } } -- what the round added, and where players can start

local ARTIFACT_COUNT = 3
local ARTIFACT_SPACING = 70 -- studs between artifacts, so one guard can't stand by two
local STAND_SIZE = Vector3.new(2.4, 3.2, 2.4)
local EXIT_COUNT = 2
local EXIT_SPACING = 120
local EXIT_SIZE = Vector3.new(0.4, 8, 5)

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

-- Doors in the outer walls, where thieves carry artifacts out.
local function placeExits(museum: Instance, folder: Folder)
	for _, spot in pickSpots(museum, "Exit", EXIT_COUNT, EXIT_SPACING) do
		local door = Instance.new("Part")
		door.Name = "ThiefExit"
		door.Size = EXIT_SIZE
		door.Anchored = true
		door.Material = Enum.Material.Metal
		door.Color = Color3.fromRGB(38, 66, 50)
		door.CFrame = spot * CFrame.new(0, EXIT_SIZE.Y / 2, 0)

		local sign = Instance.new("SurfaceGui")
		sign.Face = Enum.NormalId.Right
		sign.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sign.LightInfluence = 0
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 0.2)
		text.BackgroundColor3 = Color3.fromRGB(20, 120, 60)
		text.Text = "EXIT"
		text.TextColor3 = Color3.new(1, 1, 1)
		text.TextScaled = true
		text.Parent = sign
		sign.Parent = door

		CollectionService:AddTag(door, "ThiefExit")
		door.Parent = folder
	end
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
	placeExits(museum, folder)
	return { Folder = folder, Spawns = getSpots(museum, "Spawn") }
end

return MuseumSetup
