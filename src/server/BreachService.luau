--!strict
-- How the thieves get in, which is also the only way out. Each round has one breach, picked at random (the helicopter more often):
--   Helicopter: ropes hang from the atrium's oculus to the floor, and thieves slide down them.
--   WallBlast: a wall is blown open at one of the museum's exit spots.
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
	Type: "Helicopter" | "WallBlast",
	CFrame: CFrame, -- the entry point, on the floor
	Spawns: { CFrame }, -- where thieves start
	Escapes: { CFrame }, -- the other ways out: one exit spot (+X into the room), or two with enough players
}

local HELICOPTER_CHANCE = 2 / 3 -- the rest of the rounds blow a wall open
local INSIDE_VIEW_CHANCE = 1 / 2 -- of the wall blasts, filmed from inside where the room is deep enough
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

-- Whether there is room for the cutscene's camera inside the wall being blown open.
local function deepEnough(wall: CFrame): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Museum }
	local from = wall.Position + wall.RightVector + Vector3.yAxis * 9
	return workspace:Raycast(from, wall.RightVector * (BreachLayout.INSIDE_CAMERA + 2), params) == nil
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

-- Picks how thieves get in this round. exits are the museum's exit spots, +X into the room.
function BreachService.Prepare(exits: { CFrame }): Breach
	for _, name in
		{
			"BreachType",
			"BreachCFrame",
			"BreachInside",
			"BreachStartsAt",
			"IntroSkipVotes",
			"IntroSkipNeeded",
			"IntroSkipped",
		}
	do
		workspace:SetAttribute(name, nil)
	end

	if #exits == 0 or rng:NextNumber() < HELICOPTER_CHANCE then
		local entry = MuseumPlan.Origin * ROPES_CENTRE
		local spawns = {}
		for _, rope in BreachLayout.GetRopes(entry, MuseumPlan.Origin) do
			table.insert(spawns, CFrame.new(rope.Base))
		end
		return { Type = "Helicopter", CFrame = entry, Spawns = spawns, Escapes = pickEscapes(exits, entry.Position) }
	end

	local wall = exits[rng:NextInteger(1, #exits)]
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
	workspace:SetAttribute("BreachType", breach.Type)
	workspace:SetAttribute("BreachCFrame", breach.CFrame)
	workspace:SetAttribute(
		"BreachInside",
		breach.Type == "WallBlast" and rng:NextNumber() < INSIDE_VIEW_CHANCE and deepEnough(breach.CFrame)
	)
	workspace:SetAttribute("BreachStartsAt", workspace:GetServerTimeNow()) -- last: clients start on this
	local startedAt = workspace:GetServerTimeNow()
	while
		workspace:GetServerTimeNow() - startedAt < BreachLayout.IntroTime(breach.Type)
		and not workspace:GetAttribute("IntroSkipped")
	do
		task.wait(0.1)
	end
	stopVotes()

	local exit = if breach.Type == "Helicopter" then buildRopes(breach, folder) else buildHole(breach, folder)
	CollectionService:AddTag(exit, "ThiefExit")
	for _, escape in breach.Escapes do
		CollectionService:AddTag(buildDoor(escape, folder), "ThiefExit")
	end
end

return BreachService
