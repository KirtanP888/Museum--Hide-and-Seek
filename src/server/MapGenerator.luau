--!strict
-- Builds a random museum from the modules in ReplicatedStorage.MapAssets.
-- Two storeys around the Grand Atrium, which fills the middle 2 x 2 cells of both. No module is a dead end, so each
-- storey is closed: a ring of cells, joined to the atrium's four exits by corridors.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

type Grid = { [Vector3]: boolean } -- Vector3 because, unlike Vector2, equal values are the same table key

local STOREYS = 2
local ROOMS_PER_STOREY = 10 -- every ring has space for at least 12
local MIN_REACH, MAX_REACH = 2, 3 -- cells from the atrium to the ring

-- Clockwise from north (-Z), so turning a module by k quarter turns moves opening i to i + k.
local DIRECTIONS = { -Vector3.zAxis, Vector3.xAxis, Vector3.zAxis, -Vector3.xAxis }

-- Openings (north, east, south, west) of each module as authored in blender/hallways.py and rooms.py.
local HALLS = {
	Hall_Straight = { true, false, true, false },
	Hall_Corner = { false, true, true, false },
	Hall_T = { true, true, true, false },
}
local ROOM_OPENINGS = HALLS.Hall_Straight

-- The atrium cell behind each exit and the way out of it (OFFSET in blender/atrium.py). The same on both storeys.
-- The atrium is centred on the origin, so cells sit at half-integer X and Z.
local ATRIUM_EXITS = {
	{ cell = Vector3.new(-0.5, 0, -0.5), direction = DIRECTIONS[1] },
	{ cell = Vector3.new(0.5, 0, -0.5), direction = DIRECTIONS[2] },
	{ cell = Vector3.new(0.5, 0, 0.5), direction = DIRECTIONS[3] },
	{ cell = Vector3.new(-0.5, 0, 0.5), direction = DIRECTIONS[4] },
}

-- Spots for standalone exhibits on the atrium floor, in front of the staircase.
local EXHIBIT_COUNT = 6
local EXHIBIT_JITTER = 1.5
local EXHIBIT_SPOTS: { Vector3 } = {}
for _, x in { -18, -6, 6, 18 } do
	for _, z in { 8, 20 } do
		table.insert(EXHIBIT_SPOTS, Vector3.new(x, 0.714, z))
	end
end

-- Floor centre of each Hall_Straight alcove, as a fraction of the cell size (NICHE_* in blender/hallways.py).
local ALCOVES = {
	Vector3.new(0.33, 0.02, 0.22),
	Vector3.new(0.33, 0.02, -0.22),
	Vector3.new(-0.33, 0.02, 0.22),
	Vector3.new(-0.33, 0.02, -0.22),
}

-- Where a standalone prop stands against the wall of a hallway, as a fraction of the cell size, and its turn.
local HALL_PROPS = {
	Hall_T = { spot = Vector3.new(-0.2, 0.02, 0), turn = math.rad(90) },
	Hall_Corner = { spot = Vector3.new(-0.17, 0.02, -0.17), turn = math.rad(45) },
}

local ARTIFACT_COUNT = 3
local ARTIFACT_SPOT = Vector3.new(0.41, 0.02, 0) -- beside a room's east wall; every exhibit keeps it clear
local STAND_SIZE = Vector3.new(2.4, 3.2, 2.4)
local EXIT_COUNT = 2
local EXIT_SPOT = Vector3.new(-0.235, 0.02, 0) -- on the west wall of a Hall_Corner, always an outer wall
local EXIT_SIZE = Vector3.new(0.4, 8, 5)

local MapGenerator = {}

local function createGrid(storey: number, rng: Random): Grid
	local reachX = rng:NextInteger(MIN_REACH, MAX_REACH) + 0.5
	local reachZ = rng:NextInteger(MIN_REACH, MAX_REACH) + 0.5

	local grid: Grid = {}
	for x = -reachX, reachX do
		for z = -reachZ, reachZ do
			if math.abs(x) == reachX or math.abs(z) == reachZ then
				grid[Vector3.new(x, storey, z)] = true
			end
		end
	end
	for _, exit in ATRIUM_EXITS do
		local cell = exit.cell + Vector3.yAxis * storey
		while not grid[cell] do
			grid[cell] = true
			cell += exit.direction
		end
	end
	return grid
end

local function isAtrium(cell: Vector3): boolean
	return math.abs(cell.X) < 1 and math.abs(cell.Z) < 1
end

local function getOpenings(grid: Grid, cell: Vector3): { boolean }
	local openings = {}
	for i, direction in DIRECTIONS do
		openings[i] = grid[cell + direction] == true
	end
	return openings
end

-- Quarter turns that line a module's openings up with the ones a cell needs, or nil if it can't fit.
local function findTurns(module: { boolean }, needed: { boolean }): number?
	for turns = 0, 3 do
		local fits = true
		for i = 1, 4 do
			fits = fits and module[i] == needed[(i - 1 + turns) % 4 + 1]
		end
		if fits then
			return turns
		end
	end
	return nil
end

-- Straight-through cells for the exhibit rooms, never two in a row so a hallway always separates them.
local function pickRoomCells(grid: Grid, rng: Random): Grid
	local candidates = {}
	for cell in grid do
		if findTurns(ROOM_OPENINGS, getOpenings(grid, cell)) then
			table.insert(candidates, cell)
		end
	end
	-- Table iteration order isn't guaranteed; sort so a seed always gives the same map.
	table.sort(candidates, function(a, b)
		return if a.X == b.X then a.Z < b.Z else a.X < b.X
	end)
	rng:Shuffle(candidates)

	local rooms: Grid = {}
	local remaining = ROOMS_PER_STOREY
	for _, cell in candidates do
		local besideRoom = false
		for _, direction in DIRECTIONS do
			besideRoom = besideRoom or rooms[cell + direction] == true
		end
		if remaining > 0 and not besideRoom then
			rooms[cell] = true
			remaining -= 1
		end
	end
	return rooms
end

local function scatterExhibits(atrium: Model, exhibits: { Instance }, rng: Random)
	local spots = table.clone(EXHIBIT_SPOTS)
	rng:Shuffle(spots)
	rng:Shuffle(exhibits)
	for i = 1, math.min(EXHIBIT_COUNT, #exhibits) do
		local exhibit = exhibits[i]:Clone() :: Model
		local jitter = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * EXHIBIT_JITTER
		local turn = CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
		exhibit:PivotTo(atrium:GetPivot() * CFrame.new(spots[i] + jitter) * turn)
		exhibit.Parent = atrium
	end
end

-- Puts each artifact on a stand in a different room.
local function placeArtifacts(museum: Model, rooms: { Model }, cellSize: number, rng: Random)
	local templates = ServerStorage.Artifacts:GetChildren()
	rng:Shuffle(rooms)
	for i = 1, ARTIFACT_COUNT do
		local stand = Instance.new("Part")
		stand.Name = "ArtifactStand"
		stand.Size = STAND_SIZE
		stand.Anchored = true
		stand.Material = Enum.Material.Marble
		stand.Color = Color3.fromRGB(52, 48, 54)
		stand.CFrame = rooms[i]:GetPivot()
			* CFrame.new(ARTIFACT_SPOT * cellSize + Vector3.yAxis * STAND_SIZE.Y / 2)
			* CFrame.Angles(0, math.pi / 2, 0) -- facing into the room

		local artifact = templates[i]:Clone() :: Model
		artifact:PivotTo(stand.CFrame * CFrame.new(0, (STAND_SIZE.Y + artifact:GetExtentsSize().Y) / 2, 0))
		artifact.Parent = stand
		CollectionService:AddTag(stand, "ArtifactStand")
		stand.Parent = museum
	end
	workspace:SetAttribute("ArtifactsTotal", ARTIFACT_COUNT)
	workspace:SetAttribute("ArtifactsStolen", 0)
end

-- Doors in the outer wall of ground-floor corners, where thieves carry artifacts out.
local function placeExits(museum: Model, corners: { Model }, cellSize: number, rng: Random)
	rng:Shuffle(corners)
	for i = 1, EXIT_COUNT do
		local door = Instance.new("Part")
		door.Name = "ThiefExit"
		door.Size = EXIT_SIZE
		door.Anchored = true
		door.Material = Enum.Material.Metal
		door.Color = Color3.fromRGB(38, 66, 50)
		door.CFrame = corners[i]:GetPivot() * CFrame.new(EXIT_SPOT * cellSize + Vector3.yAxis * EXIT_SIZE.Y / 2)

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
		door.Parent = museum
	end
end

local function getRoomAssets(assets: Instance): { Model }
	local rooms = {}
	for _, asset in assets:GetChildren() do
		if asset:IsA("Model") and asset.Name:match("^Room_") then
			table.insert(rooms, asset)
		end
	end
	assert(#rooms > 0, "MapAssets has no Room_* models")
	table.sort(rooms, function(a, b)
		return a.Name < b.Name
	end)
	return rooms
end

-- Replaces Workspace.Museum with a new map. The same seed always gives the same map.
function MapGenerator.Generate(seed: number?): Model
	local assets = ReplicatedStorage:FindFirstChild("MapAssets")
	assert(assets, "ReplicatedStorage.MapAssets is missing: import the GameAssets modules first")

	local mapSeed = seed or Random.new():NextInteger(1, 2 ^ 31 - 1)
	local rng = Random.new(mapSeed)
	local roomAssets = getRoomAssets(assets)
	local cellSize = (assets:FindFirstChild("Hall_Straight") :: Model):GetExtentsSize() -- Y is a storey

	local emptyPedestal = assets:FindFirstChild("Room_Classical_PedestalEmpty", true) :: BasePart

	local museum = Instance.new("Model")
	museum.Name = "Museum"
	museum:SetAttribute("Seed", mapSeed)

	local function place(asset: Model, cell: Vector3, turns: number): Model
		local module = asset:Clone()
		module:PivotTo(CFrame.new(cell * cellSize) * CFrame.Angles(0, -turns * math.pi / 2, 0))
		if asset.Name == "Hall_Straight" then
			for _, alcove in ALCOVES do
				local pedestal = emptyPedestal:Clone()
				local base = alcove * cellSize.X + Vector3.yAxis * pedestal.Size.Y / 2
				pedestal.CFrame = module:GetPivot() * CFrame.new(base)
				pedestal:SetAttribute("Facing", if alcove.X > 0 then 90 else 270) -- out into the corridor
				pedestal.Parent = module
			end
		elseif asset.Name == "Atrium" then
			scatterExhibits(module, (assets:FindFirstChild("Standalone") :: Folder):GetChildren(), rng)
		elseif HALL_PROPS[asset.Name] then
			local props = (assets:FindFirstChild("Standalone") :: Folder):GetChildren()
			local hallProp = HALL_PROPS[asset.Name]
			local prop = props[rng:NextInteger(1, #props)]:Clone() :: Model
			prop:PivotTo(
				module:GetPivot() * CFrame.new(hallProp.spot * cellSize.X) * CFrame.Angles(0, hallProp.turn, 0)
			)
			prop.Parent = module
		end
		for _, part in module:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				if part:GetAttribute("Facing") then -- set on every asset a thief can blend in beside
					CollectionService:AddTag(part, "BlendProp")
				end
			end
		end
		module.Parent = museum
		return module
	end

	local rooms: { Model }, groundCorners: { Model } = {}, {}
	local bag: { Model } = {}
	place(assets:FindFirstChild("Atrium") :: Model, Vector3.zero, 0)
	for storey = 0, STOREYS - 1 do
		local grid = createGrid(storey, rng)
		local roomCells = pickRoomCells(grid, rng)
		local cells = {}
		for cell in grid do
			table.insert(cells, cell)
		end
		table.sort(cells, function(a, b)
			return if a.X == b.X then a.Z < b.Z else a.X < b.X
		end)

		for _, cell in cells do
			local needed = getOpenings(grid, cell)
			if isAtrium(cell) then
				continue
			elseif roomCells[cell] then
				if #bag == 0 then -- every exhibit appears once before any repeats
					bag = table.clone(roomAssets)
					rng:Shuffle(bag)
				end
				local turns = findTurns(ROOM_OPENINGS, needed) :: number
				table.insert(rooms, place(table.remove(bag) :: Model, cell, turns))
			else
				for name, openings in HALLS do
					local turns = findTurns(openings, needed)
					if turns then
						local hall = place(assets:FindFirstChild(name) :: Model, cell, turns)
						if name == "Hall_Corner" and storey == 0 then
							table.insert(groundCorners, hall)
						end
					end
				end
			end
		end
	end

	placeArtifacts(museum, rooms, cellSize.X, rng)
	placeExits(museum, groundCorners, cellSize.X, rng)

	local previous = workspace:FindFirstChild("Museum")
	if previous then
		previous:Destroy()
	end
	museum.Parent = workspace
	return museum
end

return MapGenerator
