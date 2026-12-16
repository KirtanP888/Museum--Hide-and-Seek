--!strict
-- The museum's floor plan: where every gallery is. Read by the builder (studio/museum), the security cameras and the
-- guard's tablet, so they can't disagree. Positions are in studs from the museum's origin, the middle of the atrium.

export type Room = {
	Id: string,
	Title: string,
	Storey: number, -- 0 ground, 1 first floor
	X0: number,
	X1: number,
	Z0: number,
	Z1: number,
	Tall: boolean?, -- open through both storeys
	Camera: { Vector3 }?, -- where its security camera hangs and what it looks at, from the room's floor centre
}

local STOREY = 26 -- floor to floor

local MuseumPlan = {
	Origin = CFrame.new(0, 1, 0), -- the ground floor lies just above the baseplate
	Storey = STOREY,
	HalfSize = Vector2.new(186, 150),
	AtriumApothem = 66, -- the atrium is an octagon with flat sides to north, east, south and west
	WellRadius = 47, -- the round opening in its balcony
}

local function room(id: string, title: string, storey: number, rect: { number }, more: { [string]: any }?): Room
	local made: any =
		{ Id = id, Title = title, Storey = storey, X0 = rect[1], X1 = rect[2], Z0 = rect[3], Z1 = rect[4] }
	for key, value in more or {} do
		made[key] = value
	end
	return made
end

local function camera(x: number, y: number, z: number, atX: number, atY: number, atZ: number)
	return { Camera = { Vector3.new(x, y, z), Vector3.new(atX, atY, atZ) } }
end

local function tall(x: number, y: number, z: number, atX: number, atY: number, atZ: number)
	return { Tall = true, Camera = { Vector3.new(x, y, z), Vector3.new(atX, atY, atZ) } }
end

MuseumPlan.Rooms = {
	room("Atrium", "Grand Atrium", 0, { -72, 72, -72, 72 }, tall(-50, 46, 30, 0, 8, 0)),
	room("Giants", "Hall of Giants", 0, { 72, 186, -44, 44 }, tall(-50, 44, 40, 4, 6, -4)),
	room("Court", "Marble Court", 0, { -186, -72, -44, 44 }, tall(50, 44, 40, -4, 6, -4)),
	room("Discovery", "Vault of Discovery", 0, { -72, 72, -150, -72 }, tall(-66, 44, 34, 0, 6, 0)),
	room("Entrance", "Entrance Hall", 0, { -40, 40, 72, 150 }, tall(-36, 24, 36, 4, 2, -6)),
	room("Stores", "Museum Stores", 0, { 40, 72, 72, 150 }, camera(-13, 21, 36, 2, 2, 0)),
	room("Cloaks", "Cloakroom", 0, { -72, -40, 72, 150 }),

	room("Explorers", "Explorers' Observatory", 0, { -186, -116, -150, -44 }, camera(31, 21, 49, -2, 5, 0)),
	room("Maps", "Map Room", 0, { -116, -72, -150, -97 }),
	room("Cabinet", "Curiosity Cabinet", 0, { -116, -72, -97, -44 }, camera(19, 21, 24, -3, 2, -3)),

	room("Library", "Reading Room", 0, { 72, 186, -150, -84 }, camera(-54, 21, 30, 10, 2, -4)),
	room("Study", "Keeper's Study", 0, { 72, 130, -84, -44 }),
	room("Archive", "Lost Archive", 0, { 130, 186, -84, -44 }, camera(25, 21, 17, -3, 2, -3)),

	room("Gems", "Gem Cabinet", 0, { 72, 116, 44, 97 }, camera(-19, 21, -24, 2, 3, 2)),
	room("Vault", "Strong Room", 0, { 72, 116, 97, 150 }, camera(-19, 21, 24, 2, 3, 0)),
	room("Treasury", "Royal Treasury", 0, { 116, 186, 44, 150 }, camera(-32, 21, -50, 0, 5, 0)),

	room("Masters", "Old Masters", 0, { -129, -72, 44, 97 }, camera(25, 21, -23, -3, 3, 2)),
	room("Portraits", "Portrait Gallery", 0, { -186, -129, 44, 97 }),
	room("Landscapes", "Landscape Gallery", 0, { -186, -129, 97, 150 }, camera(-25, 21, 23, 3, 3, -2)),
	room("Salon", "The Blue Salon", 0, { -129, -72, 97, 150 }),

	room("Garden", "Winter Garden", 1, { 72, 186, -150, -44 }, camera(-54, 20, 50, 6, 2, -4)),
	room("Armoury", "The Armoury", 1, { -186, -72, -150, -94 }, camera(54, 20, 25, -6, 2, -2)),
	room("Banners", "Long Gallery", 1, { -186, -72, -94, -44 }),
	room("Casts", "Cast Court", 1, { 72, 186, 44, 108 }, camera(54, 20, -29, -4, 2, 2)),
	room("Studio", "Sculptor's Studio", 1, { 72, 129, 108, 150 }),
	room("Echo", "Hall of Victory", 1, { 129, 186, 108, 150 }, camera(-25, 20, 18, 2, 5, -1)),
	room("Modern", "Modern Wing", 1, { -186, -72, 44, 108 }, camera(-54, 20, 29, 4, 2, -2)),
	room("Annexe", "Sculpture Terrace", 1, { -186, -129, 108, 150 }),
	room("Dark", "The Dark Room", 1, { -129, -72, 108, 150 }, camera(25, 20, -18, -2, 3, 1)),
	room("Cafe", "Balcony Café", 1, { 40, 72, 72, 150 }, camera(13, 20, 36, -4, 2, -4)),
	room("Lounge", "Members' Lounge", 1, { -72, -40, 72, 150 }),
} :: { Room }

-- Doorways: x, z, height of the floor, width. 22 and 12 are arches, 8 a door.
MuseumPlan.Doorways = {
	-- Ground floor
	{ 72, 0, 0, 22 },
	{ -72, 0, 0, 22 },
	{ 0, -72, 0, 22 },
	{ 0, 72, 0, 22 }, -- atrium to the four halls
	{ 72, 52, 0, 8 },
	{ 72, -52, 0, 8 },
	{ -72, 52, 0, 8 },
	{ -72, -52, 0, 8 }, -- stair lobbies to the corner galleries
	{ 52, 72, 0, 8 },
	{ -52, 72, 0, 8 },
	{ 52, -72, 0, 8 },
	{ -52, -72, 0, 8 },
	{ 101, -44, 0, 12 },
	{ 178, -44, 0, 8 },
	{ 94, 44, 0, 12 },
	{ 151, 44, 0, 22 }, -- Hall of Giants
	{ -151, -44, 0, 22 },
	{ -94, -44, 0, 12 },
	{ -100.5, 44, 0, 12 },
	{ -157.5, 44, 0, 12 }, -- Marble Court
	{ -72, -118, 0, 22 },
	{ 72, -118, 0, 22 }, -- Vault of Discovery
	{ -94, -97, 0, 12 },
	{ -116, -124, 0, 12 },
	{ -116, -66, 0, 12 },
	{ 101, -84, 0, 12 },
	{ 158, -84, 0, 8 },
	{ 94, 97, 0, 12 },
	{ 116, 66, 0, 12 },
	{ 116, 124, 0, 8 },
	{ 72, 124, 0, 8 },
	{ -129, 70.5, 0, 12 },
	{ -157.5, 97, 0, 12 },
	{ -129, 123.5, 0, 12 },
	{ -100.5, 97, 0, 12 },
	{ -72, 124, 0, 8 },
	{ 40, 124, 0, 12 },
	{ -40, 124, 0, 12 },
	{ 0, 150, 0, 22 },
	-- First floor
	{ 72, 0, STOREY, 22 },
	{ -72, 0, STOREY, 22 },
	{ 0, -72, STOREY, 22 },
	{ 0, 72, STOREY, 22 },
	{ 72, 52, STOREY, 8 },
	{ 72, -52, STOREY, 8 },
	{ -72, 52, STOREY, 8 },
	{ -72, -52, STOREY, 8 },
	{ 52, 72, STOREY, 8 },
	{ -52, 72, STOREY, 8 },
	{ 129, -44, STOREY, 12 },
	{ 129, 44, STOREY, 12 },
	{ -129, -44, STOREY, 12 },
	{ -129, 44, STOREY, 12 },
	{ 72, -111, STOREY, 12 },
	{ -72, -111, STOREY, 12 },
	{ -100, -94, STOREY, 12 },
	{ -158, -94, STOREY, 12 },
	{ 100.5, 108, STOREY, 12 },
	{ 157.5, 108, STOREY, 12 },
	{ 129, 129, STOREY, 8 },
	{ 72, 129, STOREY, 8 },
	{ -157.5, 108, STOREY, 22 },
	{ -100.5, 108, STOREY, 12 },
	{ -129, 129, STOREY, 8 },
	{ -72, 129, STOREY, 8 },
} :: { { number } }

-- Where the rotating exhibits stand: the middle of each stage, facing (degrees, 0 = south) and who looks at it from where.
MuseumPlan.Bays = {
	{ Id = "Giants", Position = Vector3.new(129, 0, 0), Facing = -90 },
	{ Id = "Court", Position = Vector3.new(-129, 0, 0), Facing = 90 },
	{ Id = "Discovery", Position = Vector3.new(0, 0, -111), Facing = 0 },
	{ Id = "Explorers", Position = Vector3.new(-151, 0, -97), Facing = 0 },
	{ Id = "Treasury", Position = Vector3.new(151, 0, 97), Facing = 180 },
}

function MuseumPlan.GetRoom(id: string): Room?
	for _, found in MuseumPlan.Rooms do
		if found.Id == id then
			return found
		end
	end
	return nil
end

-- The room a point in the world is in: the gallery on its storey, else a tall room open through both. Nil outside them.
function MuseumPlan.RoomAt(position: Vector3): Room?
	local at = MuseumPlan.Origin:PointToObjectSpace(position)
	local storey = if at.Y >= STOREY then 1 else 0
	local openRoom = nil
	for _, candidate in MuseumPlan.Rooms do
		if at.X >= candidate.X0 and at.X <= candidate.X1 and at.Z >= candidate.Z0 and at.Z <= candidate.Z1 then
			if candidate.Storey == storey then
				return candidate
			elseif candidate.Tall then
				openRoom = candidate
			end
		end
	end
	return openRoom
end

-- The middle of a room's floor, in the world.
function MuseumPlan.GetCenter(of: Room): CFrame
	return MuseumPlan.Origin * CFrame.new((of.X0 + of.X1) / 2, of.Storey * STOREY, (of.Z0 + of.Z1) / 2)
end

return MuseumPlan
