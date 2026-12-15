--!strict
-- How the thieves get in, which is also the only way out. Each round has one breach, picked at random (the helicopter more often):
--   Helicopter: ropes hang from the atrium's oculus to the floor, and thieves slide down them.
--   WallBlast: a wall is blown open at one of the museum's exit spots.
--   Painting: a large painting in the Portrait Gallery swings open on a hidden passage.
--   Stragglers: four statues by the front doors were thieves all along.
-- Prepare picks it and says where thieves start, but builds nothing, so nobody can see it early. Play announces it with
-- workspace attributes (see BreachLayout), waits for the clients' cutscene, then builds the ropes or the hole and a
-- ThiefExit there, which ArtifactService turns into the way to smuggle artifacts out. A second ThiefExit, a door in an
-- outer wall far from the breach, is built with it, so a guard camping the breach can't shut every way out. With
-- THIRD_EXIT_PLAYERS or more there are two guards, and a third door far from both keeps them from sitting on every one.
-- Everything it builds is neither solid nor in the way of sight rays, so it is never a gap and never blocks the flashlight.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BreachLayout = require(ReplicatedStorage.BreachLayout)
local MuseumPlan = require(ReplicatedStorage.MuseumPlan)

export type Breach = {
	Type: "Helicopter" | "WallBlast" | "Painting" | "Stragglers",
	CFrame: CFrame, -- the entry point, on the floor
	Spawns: { CFrame }, -- where thieves start
	Escapes: { CFrame }, -- the other ways out: one exit spot (+X into the room), or two with enough players
}

local HELICOPTER_CHANCE = 0.4 -- of rounds; the painting and the statues take their share, the rest blow a wall open
local PAINTING_CHANCE = 0.2
local STRAGGLERS_CHANCE = 0.2
local ROPE_THICKNESS = 0.3
local ROPES_CENTRE = CFrame.new(0, 0, 34) -- on the atrium floor, north of the platform; the atrium's own spawn is here
local BLAST_SMOKE_TIME = 10 -- seconds the hole smokes after the blast
local CRATER_SIZE = Vector3.new(0.6, 10, 9)
local RUBBLE_COUNT = 9
local WALL_SPAWN_DEPTH = 8 -- studs in from the wall
local WALL_SPAWN_SPACING = 4
local ESCAPE_MIN_DISTANCE = 150 -- studs between ways out, so a guard can't cover two from one spot
local THIRD_EXIT_PLAYERS = 4 -- from this many in the server there are two guards
local ESCAPE_DOOR_SIZE = Vector3.new(0.4, 8, 5)
local PASSAGE_SIZE = Vector3.new(16, 10, 12) -- the hole behind the painting: width, height, depth into the wall

local BreachService = {}

local rng = Random.new()

local function makePart(name: string, size: Vector3, cframe: CFrame, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false -- sight rays go through it
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function addSign(exit: Part)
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
	sign.Parent = exit
end

-- A door at an exit spot, with a sign.
local function buildDoor(spot: CFrame, folder: Folder): Part
	local door = Instance.new("Part")
	door.Name = "ThiefExit"
	door.Size = ESCAPE_DOOR_SIZE
	door.Anchored = true
	door.Material = Enum.Material.Metal
	door.Color = Color3.fromRGB(38, 66, 50)
	door.CFrame = spot * CFrame.new(0, ESCAPE_DOOR_SIZE.Y / 2, 0)
	addSign(door)
	door.Parent = folder
	return door
end

-- Whether a person standing at `from` could see a person standing just inside the exit spot.
local function canSee(from: Vector3, exit: CFrame): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Museum }
	local eye = Vector3.yAxis * 4
	local to = (exit * CFrame.new(3, 0, 0)).Position
	return workspace:Raycast(from + eye, to - from, params) == nil
end

-- A random exit spot far from the breach (and from `other`, a way out already picked), one the breach has no sightline
-- to if there is one.
local function pickEscape(exits: { CFrame }, entry: Vector3, other: CFrame?): CFrame?
	local far, hidden = {}, {}
	for _, spot in exits do
		local apart = not other or (spot.Position - other.Position).Magnitude >= ESCAPE_MIN_DISTANCE
		if apart and (spot.Position - entry).Magnitude >= ESCAPE_MIN_DISTANCE then
			table.insert(far, spot)
			if not canSee(entry, spot) then
				table.insert(hidden, spot)
			end
		end
	end
	local pool = if #hidden > 0 then hidden else far
	return pool[rng:NextInteger(1, math.max(#pool, 1))]
end

local function pickEscapes(exits: { CFrame }, entry: Vector3): { CFrame }
	local first = pickEscape(exits, entry)
	local third = if first and #Players:GetPlayers() >= THIRD_EXIT_PLAYERS then pickEscape(exits, entry, first) else nil
	return { first, third } :: { CFrame }
end

-- Whether an exit spot is on one of the museum's four outer walls (within 2 studs of the plan's edge).
local function onOuterWall(spot: CFrame): boolean
	local at = MuseumPlan.Origin:PointToObjectSpace(spot.Position)
	return math.abs(at.X) >= MuseumPlan.HalfSize.X - 2 or math.abs(at.Z) >= MuseumPlan.HalfSize.Y - 2
end

local function helicopterBreach(exits: { CFrame }): Breach
	local entry = MuseumPlan.Origin * ROPES_CENTRE
	local spawns = {}
	for _, rope in BreachLayout.GetRopes(entry, MuseumPlan.Origin) do
		table.insert(spawns, CFrame.new(rope.Base))
	end
	return { Type = "Helicopter", CFrame = entry, Spawns = spawns, Escapes = pickEscapes(exits, entry.Position) }
end

-- Picks how thieves get in this round. exits are the museum's exit spots, +X into the room.
function BreachService.Prepare(exits: { CFrame }): Breach
	for _, name in
		{
			"BreachType",
			"BreachCFrame",
			"BreachStartsAt",
			"IntroSkipVotes",
			"IntroSkipNeeded",
			"IntroSkipped",
		}
	do
		workspace:SetAttribute(name, nil)
	end

	local roll = rng:NextNumber()
	if #exits == 0 or roll < HELICOPTER_CHANCE then
		return helicopterBreach(exits)
	end

	if roll < HELICOPTER_CHANCE + PAINTING_CHANCE then
		local wall = MuseumPlan.Origin * BreachLayout.PAINTING
		local spawns = {}
		for i = -1, 1 do
			local position = (wall * CFrame.new(6, 0, i * 5)).Position
			table.insert(spawns, CFrame.lookAt(position, position + wall.RightVector))
		end
		return { Type = "Painting", CFrame = wall, Spawns = spawns, Escapes = pickEscapes(exits, wall.Position) }
	end
	if roll < HELICOPTER_CHANCE + PAINTING_CHANCE + STRAGGLERS_CHANCE then
		local doors = MuseumPlan.Origin * BreachLayout.FRONT_DOORS
		local spawns = {}
		for _, straggler in BreachLayout.STRAGGLERS do
			local position = MuseumPlan.Origin * straggler.Spawn
			table.insert(spawns, CFrame.lookAt(position, position + doors.RightVector))
		end
		return { Type = "Stragglers", CFrame = doors, Spawns = spawns, Escapes = pickEscapes(exits, doors.Position) }
	end

	-- Only an outer wall can be filmed from outside (IntroCutscene): the camera 52 studs back from an interior wall, like
	-- the Strong Room's, would sit in another room. Those exits stay open as ways out.
	local outer = {}
	for _, spot in exits do
		if onOuterWall(spot) then
			table.insert(outer, spot)
		end
	end
	if #outer == 0 then
		return helicopterBreach(exits)
	end
	local wall = outer[rng:NextInteger(1, #outer)]
	local spawns = {}
	for i = -1, 1 do
		local position = (wall * CFrame.new(WALL_SPAWN_DEPTH, 0, i * WALL_SPAWN_SPACING)).Position
		table.insert(spawns, CFrame.lookAt(position, position + wall.RightVector))
	end
	return { Type = "WallBlast", CFrame = wall, Spawns = spawns, Escapes = pickEscapes(exits, wall.Position) }
end

local function buildRopes(breach: Breach, folder: Folder): Part
	for i, rope in BreachLayout.GetRopes(breach.CFrame, MuseumPlan.Origin) do
		local length = (rope.Top - rope.Base).Magnitude
		local part = makePart(
			`Rope{i}`,
			Vector3.new(ROPE_THICKNESS, ROPE_THICKNESS, length),
			CFrame.lookAt((rope.Top + rope.Base) / 2, rope.Base),
			folder
		)
		part.Material = Enum.Material.Fabric
		part.Color = Color3.fromRGB(176, 150, 98)
	end
	-- The way out is between the ropes, within reach of all of them.
	local exit = makePart("ThiefExit", Vector3.new(2, 6, 2), breach.CFrame * CFrame.new(0, 3, 0), folder)
	exit.Transparency = 1
	return exit
end

local function buildHole(breach: Breach, folder: Folder): Part
	local hole = makePart("ThiefExit", CRATER_SIZE, breach.CFrame * CFrame.new(0, CRATER_SIZE.Y / 2, 0), folder)
	hole.Material = Enum.Material.Slate
	hole.Color = Color3.fromRGB(22, 20, 20)
	addSign(hole)
	local smoke = Instance.new("Smoke")
	smoke.Size = 6
	smoke.Opacity = 0.25
	smoke.RiseVelocity = 4
	smoke.Parent = hole
	Debris:AddItem(smoke, BLAST_SMOKE_TIME)
	for i = 1, RUBBLE_COUNT do
		local size = rng:NextNumber(0.8, 2.4)
		local lift = size / 2
		local rubble = makePart(
			`Rubble{i}`,
			Vector3.new(size, size * rng:NextNumber(0.5, 1), size * rng:NextNumber(0.7, 1.3)),
			breach.CFrame
				* CFrame.new(rng:NextNumber(1, 6), lift, rng:NextNumber(-6, 6))
				* CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
			folder
		)
		rubble.Material = Enum.Material.Concrete
		rubble.Color = Color3.fromRGB(110, 106, 100)
	end
	return hole
end

-- The way in a painting or a front door leaves behind: an unseen part with an EXIT sign, facing into the room.
local function buildSignedExit(at: CFrame, size: Vector3, folder: Folder): Part
	local exit = makePart("ThiefExit", size, at, folder)
	exit.Transparency = 1
	addSign(exit)
	return exit
end

-- A lit service passage behind the large painting. The gallery wall is redrawn around the hole (the real one stays solid,
-- only unseen) and the facade behind it is hidden; both come back when the round folder goes.
local function digPassage(breach: Breach, folder: Folder)
	local wall = breach.CFrame
	local centre = wall * BreachLayout.PAINTING_CENTRE
	local halfWidth, halfHeight, depth = PASSAGE_SIZE.X / 2, PASSAGE_SIZE.Y / 2, PASSAGE_SIZE.Z
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:FindFirstChild("Museum") }
	local hidden: { [BasePart]: number } = {}
	local region = wall * CFrame.new(BreachLayout.PAINTING_CENTRE + Vector3.new(-2.5, 0, 0))
	for _, part in workspace:GetPartBoundsInBox(region, Vector3.new(4, halfHeight * 2 - 2, halfWidth * 2 - 2), params) do
		if part.Name == "Painting" then
			continue -- the canvas swings in the cutscene, and is hidden once it is over
		end
		hidden[part] = part.Transparency
		if part:IsA("Part") and part.Name == "Wall" then
			local size = part.Size
			local hole = part.CFrame:PointToObjectSpace(centre)
			local left, right = hole.X - halfWidth, hole.X + halfWidth
			local bottom, top = hole.Y - halfHeight, hole.Y + halfHeight
			for _, slab in
				{
					{ -size.X / 2, left, -size.Y / 2, size.Y / 2 },
					{ right, size.X / 2, -size.Y / 2, size.Y / 2 },
					{ left, right, top, size.Y / 2 },
					{ left, right, -size.Y / 2, bottom },
				}
			do
				local x0, x1, y0, y1 = table.unpack(slab)
				if x1 - x0 > 0.05 and y1 - y0 > 0.05 then
					local piece = part:Clone()
					piece.Name = "PassageWall"
					piece.Size = Vector3.new(x1 - x0, y1 - y0, size.Z)
					piece.CFrame = part.CFrame * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0)
					piece.CanCollide, piece.CanQuery, piece.CanTouch = false, false, false
					piece.Parent = folder
				end
			end
		end
		part.Transparency = 1
	end
	folder.Destroying:Connect(function()
		for part, transparency in hidden do
			part.Transparency = transparency
		end
	end)

	local sill = BreachLayout.PAINTING_CENTRE.Y - halfHeight -- above the floor
	local function add(size: Vector3, x: number, y: number, z: number, material: Enum.Material, color: Color3): Part
		local part = makePart("Passage", size, wall * CFrame.new(x, sill + y, z), folder)
		part.Material = material
		part.Color = color
		return part
	end
	local brick, wood = Color3.fromRGB(122, 74, 58), Color3.fromRGB(105, 74, 46)
	local long, wide, tall = depth + 0.4, halfWidth * 2 + 0.8, halfHeight * 2
	add(Vector3.new(long, 0.4, wide), -depth / 2, -0.2, 0, Enum.Material.WoodPlanks, wood)
	add(Vector3.new(long, 0.4, wide), -depth / 2, tall + 0.2, 0, Enum.Material.WoodPlanks, wood)
	for _, z in { -halfWidth - 0.2, halfWidth + 0.2 } do
		add(Vector3.new(long, tall, 0.4), -depth / 2, tall / 2, z, Enum.Material.Brick, brick)
	end
	add(Vector3.new(0.4, tall, wide), -depth - 0.2, tall / 2, 0, Enum.Material.Brick, brick)
	for _, x in { -3, -depth + 3 } do -- ceiling beams
		add(Vector3.new(0.7, 0.6, halfWidth * 2), x, tall - 0.3, 0, Enum.Material.Wood, wood)
	end
	-- the door at the far end, ajar, with moonlight behind it
	add(Vector3.new(0.3, 7.6, 3.8), -depth + 0.15, 3.8, -0.4, Enum.Material.Wood, wood)
	add(Vector3.new(0.2, 7.6, 0.5), -depth + 0.1, 3.8, 1.75, Enum.Material.Neon, Color3.fromRGB(150, 180, 235))
	for _, crate in { Vector3.new(-depth + 2, 1.3, -6), Vector3.new(-depth + 1.8, 1, 5.8) } do
		add(
			Vector3.one * crate.Y * 2,
			crate.X,
			crate.Y,
			crate.Z,
			Enum.Material.WoodPlanks,
			Color3.fromRGB(140, 104, 64)
		)
	end
	for _, lamp in { { -5, 6.5, halfWidth - 0.5 }, { -depth + 2.5, 7, -halfWidth + 0.5 } } do
		local lantern =
			add(Vector3.new(0.7, 1, 0.7), lamp[1], lamp[2], lamp[3], Enum.Material.Neon, Color3.fromRGB(255, 190, 110))
		local light = Instance.new("PointLight")
		light.Color = lantern.Color
		light.Range = 16
		light.Brightness = 1.2
		light.Parent = lantern
	end
end

-- The painting stands open: the lit passage inside its frame and a rope ladder down to the floor.
local function buildPassage(breach: Breach, folder: Folder): Part
	local museum = workspace:FindFirstChild("Museum")
	local centre = breach.CFrame * BreachLayout.PAINTING_CENTRE
	for _, part in if museum then museum:GetDescendants() else {} do
		if part:IsA("BasePart") and part.Name == "Painting" and (part.Position - centre).Magnitude < 1 then
			local transparency = part.Transparency
			part.Transparency = 1
			local faces = {}
			for _, child in part:GetChildren() do
				if child:IsA("SurfaceGui") and child.Enabled then
					child.Enabled = false
					table.insert(faces, child)
				end
			end
			folder.Destroying:Connect(function()
				part.Transparency = transparency
				for _, face in faces do
					face.Enabled = true
				end
			end)
		end
	end
	local sill = BreachLayout.PAINTING_CENTRE.Y - 5 -- above the floor
	for _, z in { -1.2, 1.2 } do
		local rope =
			makePart("Ladder", Vector3.new(0.2, sill, 0.2), breach.CFrame * CFrame.new(0.8, sill / 2, z), folder)
		rope.Material = Enum.Material.Fabric
		rope.Color = Color3.fromRGB(176, 150, 98)
	end
	for y = 1, sill - 0.5, 1.2 do
		local rung = makePart("Rung", Vector3.new(0.25, 0.2, 2.6), breach.CFrame * CFrame.new(0.8, y, 0), folder)
		rung.Material = Enum.Material.Wood
		rung.Color = Color3.fromRGB(105, 74, 46)
	end
	return buildSignedExit(breach.CFrame * CFrame.new(1.2, 3, 0), Vector3.new(0.4, 6, 5), folder)
end

-- The cutscene is skipped for everyone once a majority of the players in the server have voted for it (the remote
-- IntroSkipVote). Clients read the attributes "IntroSkipVotes", "IntroSkipNeeded" and "IntroSkipped".
local function collectSkipVotes(): () -> ()
	local voted: { [Player]: boolean } = {}
	local function recount()
		local votes = 0
		for player in voted do
			if player.Parent == Players then
				votes += 1
			end
		end
		local needed = #Players:GetPlayers() // 2 + 1
		workspace:SetAttribute("IntroSkipVotes", votes)
		workspace:SetAttribute("IntroSkipNeeded", needed)
		if votes >= needed then
			workspace:SetAttribute("IntroSkipped", true)
		end
	end
	recount()
	local leaving = Players.PlayerRemoving:Connect(function()
		task.defer(recount)
	end)
	local voting = ReplicatedStorage.IntroSkipVote.OnServerEvent:Connect(function(player: Player)
		voted[player] = true
		recount()
	end)
	return function()
		leaving:Disconnect()
		voting:Disconnect()
	end
end

-- Announces the breach, gives the clients its cutscene, then builds it. Takes BreachLayout.IntroTime(its type), or less when
-- the players vote to skip it: the round carries straight on into the game then.
function BreachService.Play(breach: Breach, folder: Folder)
	local stopVotes = collectSkipVotes()
	if breach.Type == "Painting" then
		digPassage(breach, folder) -- before the cutscene opens the canvas onto it
	end
	workspace:SetAttribute("BreachType", breach.Type)
	workspace:SetAttribute("BreachCFrame", breach.CFrame)
	workspace:SetAttribute("BreachStartsAt", workspace:GetServerTimeNow()) -- last: clients start on this
	local startedAt = workspace:GetServerTimeNow()
	while
		workspace:GetServerTimeNow() - startedAt < BreachLayout.IntroTime(breach.Type)
		and not workspace:GetAttribute("IntroSkipped")
	do
		task.wait(0.1)
	end
	stopVotes()

	local exit = if breach.Type == "Helicopter"
		then buildRopes(breach, folder)
		elseif breach.Type == "Painting" then buildPassage(breach, folder)
		elseif breach.Type == "Stragglers" then buildSignedExit(
			breach.CFrame * CFrame.new(1.2, 4, 0),
			Vector3.new(0.4, 8, 8),
			folder
		)
		else buildHole(breach, folder)
	CollectionService:AddTag(exit, "ThiefExit")
	for _, escape in breach.Escapes do
		CollectionService:AddTag(buildDoor(escape, folder), "ThiefExit")
	end
end

return BreachService
