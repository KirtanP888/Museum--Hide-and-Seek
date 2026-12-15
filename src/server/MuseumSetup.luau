--!strict
-- Gets Workspace.Museum (built in Studio by studio/museum/Build.luau) ready for a round: puts loot on stands (Loot picks
-- what, and the money quota) and picks the thieves' breach (BreachService) from Museum.Spots, where the builder marked
-- everywhere they can go. Workspace attributes "MoneyNeeded" (the quota) and "MoneyEscaped" (carried out so far).

local CollectionService = game:GetService("CollectionService")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Loot = require(ReplicatedStorage.Loot)
local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local BreachService = require(ServerScriptService.BreachService)

-- What the round added, where the guard can start, and how the thieves get in (they start at its Spawns).
export type Round = { Folder: Folder, Spawns: { CFrame }, Breach: BreachService.Breach, Special: BasePart? }

local MIN_LOOT_SPOTS = 3
local ARTIFACT_SPACING = 70 -- studs between loot stands, so one guard can't stand by two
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

local function isUpstairs(spot: CFrame): boolean
	return spot.Position.Y > MuseumPlan.Origin.Position.Y + MuseumPlan.Storey / 2
end

-- Up to `count` random spots of a kind, each at least `spacing` from the others. `upper` of them are taken upstairs
-- first, as far as they fit; the rest from the ground floor, then from anywhere.
local function pickSpots(museum: Instance, kind: string, count: number, spacing: number, upper: number?): { CFrame }
	local spots = getSpots(museum, kind)
	rng:Shuffle(spots)
	local picked = {}
	local function take(limit: number, wanted: (CFrame) -> boolean)
		for _, spot in spots do
			local clear = #picked < limit and wanted(spot)
			for _, other in picked do
				clear = clear and (spot.Position - other.Position).Magnitude >= spacing
			end
			if clear then
				table.insert(picked, spot)
			end
		end
	end
	take(upper or 0, isUpstairs)
	take(count, function(spot)
		return not isUpstairs(spot)
	end)
	take(count, function()
		return true
	end)
	assert(#picked >= math.min(count, MIN_LOOT_SPOTS), `Too few {kind} spots far enough apart`)
	return picked
end

-- A loot model with its pivot in its middle, which is how ArtifactService straps it on.
local function makeModel(item: Loot.Item): Model
	if item.Template then
		return (ServerStorage.Artifacts :: Folder):FindFirstChild(item.Template):Clone() :: Model
	end
	local model = Instance.new("Model")
	model.Name = item.Name
	for _, spec in item.Parts :: { Loot.PartSpec } do
		local piece = Instance.new("Part")
		piece.Name = spec.Name
		piece.Shape = spec.Shape or Enum.PartType.Block
		piece.Size = spec.Size
		piece.CFrame = CFrame.new(spec.Offset)
		piece.Color = spec.Color
		piece.Material = spec.Material
		piece.Anchored = true
		piece.TopSurface, piece.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		piece.Parent = model
	end
	model.WorldPivot = CFrame.new()
	return model
end

local function placeLoot(museum: Instance, folder: Folder, thieves: number): BasePart?
	local force = if RunService:IsStudio() then workspace:GetAttribute("ForceSpecialRound") else nil
	local special = if typeof(force) == "boolean" then force else Loot.rollSpecial(rng)
	local count = Loot.LOOT_BASE + Loot.LOOT_PER_THIEF * thieves
	-- Half the pieces go upstairs, where the better loot is
	local spots = pickSpots(museum, "Artifact", count + (if special then 1 else 0), ARTIFACT_SPACING, count // 2)
	local upstairs = {}
	for i, spot in spots do
		upstairs[i] = isUpstairs(spot)
	end
	local plan = Loot.plan(#spots, thieves, rng, special, upstairs)
	local tracker: BasePart? = nil
	for i, spot in spots do
		local item = plan.Items[i]
		local stand = Instance.new("Part")
		stand.Name = "ArtifactStand"
		stand.Size = STAND_SIZE
		stand.Anchored = true
		stand.Material = Enum.Material.Marble
		stand.Color = Color3.fromRGB(52, 48, 54)
		stand.CFrame = spot * CFrame.new(0, STAND_SIZE.Y / 2, 0)

		stand:SetAttribute("Value", item.Value)
		stand:SetAttribute("Weight", item.Weight)

		local artifact = makeModel(item)
		artifact.Name = item.Name
		-- A model without a PrimaryPart leaves its pivot behind when welded to a moving thief.
		-- Bind that same pivot to the first part so Drop can put the whole piece back on its stand.
		if not artifact.PrimaryPart then
			local anchor = assert(artifact:FindFirstChildWhichIsA("BasePart"))
			anchor.PivotOffset = anchor.CFrame:ToObjectSpace(artifact:GetPivot())
			artifact.PrimaryPart = anchor
		end
		artifact:PivotTo(stand.CFrame * CFrame.new(0, (STAND_SIZE.Y + artifact:GetExtentsSize().Y) / 2, 0))
		if i == plan.SpecialIndex then
			stand:SetAttribute("SpecialLoot", true)
			tracker = artifact.PrimaryPart
			local glow = Instance.new("PointLight")
			glow.Color = Color3.fromRGB(72, 243, 255)
			glow.Brightness = 1.5
			glow.Range = 9
			glow.Parent = tracker
		end
		artifact.Parent = stand
		CollectionService:AddTag(stand, "ArtifactStand")
		stand.Parent = folder
	end
	workspace:SetAttribute("MoneyNeeded", plan.Quota)
	workspace:SetAttribute("MoneyEscaped", 0)
	return tracker
end

-- Clears away the last round and sets out a new one, with loot and a quota for `thieves` thieves.
-- The hanger rods of the round skywalk got a collision shape that walls off the walkway itself. The builder no longer
-- gives them one (studio/museum/Assets), so this only matters until the museum is next rebuilt.
local function openSkywalk(museum: Instance)
	for _, part in (museum:FindFirstChild("Room_Discovery") :: Instance):GetChildren() do
		-- The rods are the one tall mesh that spans the whole ring.
		if part:IsA("BasePart") and part.Size.X > 60 and part.Size.Y > 20 and part.Size.Z > 60 then
			part.CanCollide = false
			part.CanQuery = false -- nor may it stop a flashlight
		end
	end
end

function MuseumSetup.Prepare(thieves: number): Round
	local museum = workspace:FindFirstChild("Museum")
	assert(museum, "Workspace.Museum is missing: run studio/museum/Build in Studio first")
	openSkywalk(museum)
	local old = museum:FindFirstChild("Round")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Round"
	folder.Parent = museum
	local special = placeLoot(museum, folder, thieves)
	local breach = BreachService.Prepare(getSpots(museum, "Exit"))
	local spawns = {}
	for _, spawn in getSpots(museum, "Spawn") do
		if (spawn.Position - breach.CFrame.Position).Magnitude >= GUARD_DISTANCE then
			table.insert(spawns, spawn)
		end
	end
	return { Folder = folder, Spawns = spawns, Breach = breach, Special = special }
end

return MuseumSetup
