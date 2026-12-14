--!strict
-- What stands in every room, how it is lit, and where a round can put artifacts, exits and players.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Figures = require(script.Parent.Figures) :: { [string]: { { any } } }
local Kit = require(script.Parent.Kit)
local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local People = require(script.Parent.People)
local Pictures = require(script.Parent.Pictures) :: { [string]: { string } }
local Shell = require(script.Parent.Shell)
local Styles = require(script.Parent.Styles) :: { [string]: { [string]: any } }

local UP = MuseumPlan.Storey
local NORTH, EAST, SOUTH, WEST = 180, 90, 0, -90 -- the way a piece's front looks, as a turn from south

local WARM = Color3.fromRGB(255, 208, 150)
local CANDLE = Color3.fromRGB(255, 180, 104)
local DAY = Color3.fromRGB(255, 244, 226)
local COOL = Color3.fromRGB(206, 224, 255)

type Place = { Parent: Instance, Theme: any, Y: number }

local spots: Folder

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function turn(degrees: number): CFrame
	return CFrame.Angles(0, math.rad(degrees), 0)
end

-- ---------------------------------------------------------------- helpers

local function put(
	p: Place,
	piece: string,
	x: number,
	z: number,
	facing: number,
	y: number?,
	stretch: Vector3?
): { BasePart }
	return Kit.put(p.Parent, piece, CFrame.new(x, p.Y + (y or 0), z) * turn(facing), p.Theme, stretch)
end

-- Marks a place the round can use. Artifact and Exit look into the room along -Z and +X, as the stands and doors do.
local function spot(p: Place, kind: string, x: number, z: number, facing: number)
	local marker = Instance.new("CFrameValue")
	marker.Name = kind
	local cframe = CFrame.new(x, p.Y, z) * turn(facing + 180) -- -Z towards the facing
	if kind == "Exit" then
		cframe = CFrame.new(x, p.Y, z) * turn(facing - 90) -- +X towards the facing
	end
	marker.Value = MuseumPlan.Origin * cframe
	marker.Parent = spots
end

local function lamp(
	p: Place,
	piece: string?,
	x: number,
	z: number,
	top: number,
	brightness: number,
	range: number,
	color: Color3
)
	local drop = if piece == "Chandelier" then 9 elseif piece == "Lantern" then 6 else 2
	if piece then
		put(p, piece, x, z, 0, top)
	end
	Kit.light(
		p.Parent,
		"PointLight",
		CFrame.new(x, p.Y + top - drop - 2.4, z),
		{ Range = range, Brightness = brightness, Color = color }
	)
end

-- A lamp in the ceiling pointing straight down at something, with a shadow if it matters.
local function beam(
	p: Place,
	x: number,
	z: number,
	top: number,
	angle: number,
	brightness: number,
	color: Color3,
	shadows: boolean?
)
	put(p, "Spot", x, z, 0, top)
	Kit.spot(
		p.Parent,
		v(x, p.Y + top - 2.6, z),
		v(x, p.Y, z + 0.01),
		{ Range = 46, Angle = angle, Brightness = brightness, Color = color, Shadows = shadows == true }
	)
end

-- A painting's canvas, facing +Z. lit: 0 glows by itself, 1 needs a lamp.
local function hangCanvas(p: Place, set: string, index: number, size: Vector2, place: CFrame, lit: number)
	local canvas =
		Kit.block(p.Parent, "Canvas", v(size.X, size.Y, 0.2), place, { CanCollide = false, CastShadow = false })
	canvas.Name = "Painting"
	local images = Pictures[set]
	if images and #images > 0 then
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.LightInfluence = lit
		gui.MaxDistance = 260
		local image = Instance.new("ImageLabel")
		image.Size = UDim2.fromScale(1, 1)
		image.BorderSizePixel = 0
		image.Image = images[(index - 1) % #images + 1]
		image.ScaleType = Enum.ScaleType.Crop
		image.Parent = gui
		gui.Parent = canvas
	end
end

-- Hangs a picture on a wall. at: the wall's face; facing: the way the wall looks.
local function picture(
	p: Place,
	kind: string,
	set: string,
	index: number,
	x: number,
	z: number,
	facing: number,
	y: number?
)
	local sizes = { Landscape = Vector2.new(10, 7), Portrait = Vector2.new(6, 8), Large = Vector2.new(16, 10) }
	local size = sizes[kind]
	local frame = CFrame.new(x, p.Y + (y or 11.5), z) * turn(facing)
	Kit.put(p.Parent, `Frame_{kind}`, frame, p.Theme)
	hangCanvas(p, set, index, size + Vector2.new(0.4, 0.4), frame * CFrame.new(0, 0, 0.35), 0.8)
	Kit.spot(
		p.Parent,
		(frame * CFrame.new(0, 9, 9)).Position,
		frame.Position,
		{ Range = 24, Angle = 62, Brightness = 1.5, Color = WARM }
	)
end

-- A white or coloured wall standing free in a gallery.
local function screen(p: Place, x: number, z: number, along: number, width: number, height: number)
	Kit.block(
		p.Parent,
		"Wall",
		v(width, height, 1.6),
		CFrame.new(x, p.Y + height / 2, z) * turn(along),
		{ Theme = p.Theme }
	)
	Kit.block(
		p.Parent,
		"Trim",
		v(width + 0.5, 0.5, 2.1),
		CFrame.new(x, p.Y + height + 0.25, z) * turn(along),
		{ Theme = p.Theme }
	)
	Kit.block(
		p.Parent,
		"Trim",
		v(width + 0.3, 0.9, 1.9),
		CFrame.new(x, p.Y + 0.45, z) * turn(along),
		{ Theme = p.Theme }
	)
end

-- A marble Roblox person (see People) standing `y` above the room's floor
local function person(p: Place, name: string, x: number, z: number, facing: number, y: number, scale: number?)
	People.Statue(p.Parent, name, CFrame.new(x, p.Y + y, z) * turn(facing), scale)
end

local function statue(p: Place, name: string, x: number, z: number, facing: number, round: boolean?)
	put(p, if round then "Plinth_Round" else "Plinth", x, z, facing)
	person(p, name, x, z, facing, if round then 4.3 else 3.6)
end

-- The name of the gallery beyond an arch, on a plate over it. at: middle of the wall's face.
local function wayfinder(p: Place, text: string, x: number, z: number, facing: number, y: number?)
	local place = CFrame.new(x, p.Y + (y or 24.6), z) * turn(facing) * CFrame.new(0, 0, 0.5)
	Kit.sign(p.Parent, place, Vector2.new(math.max(12, #text * 0.95), 1.9), text:upper(), { LightInfluence = 0.25 })
end

local function balcony(p: Place, floor: string, x0: number, x1: number, z0: number, z1: number)
	Shell.Balcony(p.Parent, p.Theme, floor, v(x0, UP, z0), v(x1, UP, z1))
end

local function rail(p: Place, kind: string, x0: number, z0: number, x1: number, z1: number, y: number?)
	Shell.Rail(p.Parent, kind, v(x0, p.Y + (y or UP), z0), v(x1, p.Y + (y or UP), z1), p.Theme)
end

-- ---------------------------------------------------------------- the stages of the rotating exhibits

local function buildBay(museum: Instance, bay: any, hang: number)
	local model = Kit.model(museum, `Bay_{bay.Id}`)
	local origin = CFrame.new(bay.Position) * turn(bay.Facing)
	model:SetAttribute("Bay", bay.Id)
	model.WorldPivot = MuseumPlan.Origin * origin
	CollectionService:AddTag(model, "ExhibitBay")

	for i, ring in { { 20.6, 0.07, "Brass" }, { 20.2, 0.1, "MarbleBlack" } } do
		local disc = Kit.block(
			model,
			ring[3] :: string,
			v(ring[2] :: number, (ring[1] :: number) * 2, (ring[1] :: number) * 2),
			origin * CFrame.new(0, (ring[2] :: number) / 2 - 0.01, 0) * CFrame.Angles(0, 0, math.pi / 2),
			{ CanCollide = false, CastShadow = false }
		)
		disc.Shape = Enum.PartType.Cylinder
		disc.Name = `Inlay{i}`
	end
	Kit.put(model, "CurtainRing", origin * CFrame.new(0, 23.2, 0))
	for _, part in Kit.put(model, "Curtain", origin * CFrame.new(0, 21.6, 0), nil, v(1, 0.05, 1)) do -- gathered; ExhibitClient lets it down
		part.Name = "Curtain"
	end
	if hang > 24 then
		for k = 0, 7 do
			Kit.block(
				model,
				"Steel",
				v(0.14, hang - 23.4, 0.14),
				origin * turn(45 * k) * CFrame.new(19.1, (hang + 23.4) / 2, 0),
				{ CanCollide = false, CastShadow = false }
			)
		end
	end
	for _, angle in { -38, 38, 180 } do -- 0 is the front
		local stand = origin * turn(angle) * CFrame.new(0, 0, 23.2)
		Kit.put(model, "Lectern", stand)
		local label = Kit.sign(
			model,
			stand * CFrame.new(0, 3.4, 0) * CFrame.Angles(math.rad(-55), 0, 0) * CFrame.new(0, 0, 0.12),
			Vector2.new(4.4, 2.4),
			"",
			{ Board = "PaintBlack", TextColor = Color3.fromRGB(240, 226, 196), Fill = 0.86, LightInfluence = 0.2 }
		)
		label.TextScaled = false
		label.TextSize = 11
		label.TextWrapped = true
		label.RichText = true
		label.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json")
		CollectionService:AddTag(label, "ExhibitPlaque")
		label:SetAttribute("Bay", bay.Id)
	end
	for _, angle in { -50, 50, 180 } do -- exhibit lights; the service colours them
		local from = origin * turn(angle) * CFrame.new(0, 22.6, 18)
		local light = Kit.spot(
			model,
			from.Position,
			(origin * CFrame.new(0, 4, 0)).Position,
			{ Range = 50, Angle = 78, Brightness = 3, Color = WARM, Shadows = angle ~= 180 }
		)
		light.Name = if angle == 180 then "Back" else "Key"
		CollectionService:AddTag(light, "ExhibitLight")
		light:SetAttribute("Bay", bay.Id)
	end
end

-- ---------------------------------------------------------------- rooms

local rooms: { [string]: (Place) -> () } = {}

function rooms.Atrium(p)
	local engine = Kit.model(p.Parent, "Centerpiece")
	engine.WorldPivot = MuseumPlan.Origin * CFrame.new(0, 3.86, 0)
	for _, part in Kit.put(engine, "Centerpiece", CFrame.new(0, 3.86, 0)) do
		if part:GetAttribute("SpinSpeed") then
			CollectionService:AddTag(part, "Spinner")
		end
	end
	Kit.light(
		engine,
		"PointLight",
		CFrame.new(0, 24.9, 0),
		{ Range = 46, Brightness = 2.2, Color = Color3.fromRGB(255, 214, 150) }
	)
	for k = 0, 3 do -- spotlights on the engine from the dome gallery, and the dome washed from below
		Kit.spot(
			p.Parent,
			(turn(90 * k + 45) * CFrame.new(45, 55, 0)).Position,
			v(0, 22, 0),
			{ Range = 60, Angle = 44, Brightness = 5, Color = DAY, Shadows = k == 0 }
		)
	end
	for k = 0, 7 do
		Kit.spot(
			p.Parent,
			(turn(45 * k) * CFrame.new(52, 57, 0)).Position,
			(turn(45 * k + 180) * CFrame.new(6, 108, 0)).Position,
			{ Range = 60, Angle = 100, Brightness = 2.2, Color = WARM }
		)
		local under = turn(45 * k) * CFrame.new(57, 0, 0)
		lamp(p, "Lantern", under.X, under.Z, 24, 1.1, 36, WARM)
		local above = { Parent = p.Parent, Theme = p.Theme, Y = UP }
		lamp(above, "Lantern", under.X, under.Z, 23.8, 1.1, 36, WARM)
	end

	local figures = { "Venus", "Athlete", "Muse", "Orator", "Warrior", "Thinker", "Muse", "Athlete" }
	for k = 0, 3 do
		local side = turn(90 * k + 45)
		for i, z in { -15, 15 } do
			local at = side * CFrame.new(61.5, 0, z)
			statue(p, figures[k * 2 + i], at.X, at.Z, 90 * k + 45 - 90, true)
			local bench = side * CFrame.new(62, 0, z)
			put(p, "Bench_Gallery", bench.X, bench.Z, 90 * k + 45 - 90, UP)
		end
		local seat = side * CFrame.new(26, 0, 0)
		put(p, "Bench_Gilt", seat.X, seat.Z, 90 * k + 45 + 90)
		local main = turn(90 * k)
		for _, z in { -19.5, 19.5 } do
			local at = main * CFrame.new(62.4, 0, z)
			put(p, "Topiary", at.X, at.Z, 90 * k - 90)
			statue({ Parent = p.Parent, Theme = p.Theme, Y = UP }, "Bust", at.X, at.Z, 90 * k - 90)
		end
	end

	-- A banner in five of the bays names what each hall is showing.
	for _, hung in
		{ { 270, "Discovery" }, { 315, "Treasury" }, { 225, "Court" }, { 45, "Giants" }, { 135, "Explorers" } }
	do
		local angle, bay = hung[1] :: number, hung[2] :: string
		local place = turn(angle) * CFrame.new(46, 49.6, 0) * turn(-90)
		Kit.put(p.Parent, "Banner", place, { Accent = Color3.fromRGB(34, 44, 78) }, v(1.5, 1, 1))
		for _, flip in { 0, 180 } do
			local label = Kit.sign(p.Parent, place * turn(flip) * CFrame.new(0, -8.6, 0.12), Vector2.new(8, 14), "", {
				Board = "PaintNavy",
				Transparency = 1,
				TextColor = Color3.fromRGB(244, 214, 150),
				Fill = 0.94,
				LightInfluence = 0.3,
			})
			label.RichText = true
			label.TextScaled = false
			label.TextSize = 46
			label.TextWrapped = true
			CollectionService:AddTag(label, "ExhibitBanner")
			label:SetAttribute("Bay", bay)
		end
	end
	wayfinder(p, "Hall of Giants", 65.4, 0, WEST, 23)
	wayfinder(p, "Marble Court", -65.4, 0, EAST, 23)
	wayfinder(p, "Vault of Discovery", 0, -65.4, SOUTH, 23)
	wayfinder(p, "Entrance", 0, 65.4, NORTH, 23)
	wayfinder(p, "Hall of Giants", 65.4, 0, WEST, UP + 23)
	wayfinder(p, "Marble Court", -65.4, 0, EAST, UP + 23)
	wayfinder(p, "Vault of Discovery", 0, -65.4, SOUTH, UP + 23)
	wayfinder(p, "Café & Lounge", 0, 65.4, NORTH, UP + 23)
	spot(p, "Spawn", 0, 34, NORTH)
end

-- The east and west halls are mirror images in plan: side is 1 for the east.
local function greatHall(p: Place, side: number, column: string, railing: string, floor: string)
	local function x(distance: number): number -- from the atrium's wall
		return side * (72 + distance)
	end
	balcony(p, floor, x(1), x(12), -43, 43)
	balcony(p, floor, x(12), x(103), 33, 43)
	balcony(p, floor, x(12), x(103), -43, -33)
	balcony(p, floor, x(103), x(113), -43, 43)
	balcony(p, floor, x(93), x(103), -33, -18)
	rail(p, railing, x(12), -33, x(12), 33)
	rail(p, railing, x(12), 33, x(103), 33)
	rail(p, railing, x(12), -33, x(93), -33)
	rail(p, railing, x(93), -33, x(93), -18)
	rail(p, railing, x(103), -18, x(103), 33)
	Shell.Flight(p.Parent, p.Theme, v(x(98), 0, 22), -Vector3.zAxis, 8.6, 40, UP)
	for i = 0, 4 do
		for _, z in { -32.6, 32.6 } do
			if not (i == 4 and z < 0) then
				put(p, column, x(19 + 19 * i), z, 0)
			end
			put(p, column, x(19 + 19 * i), z, 0, UP)
			if i < 4 then
				lamp(p, "Lantern", x(28.5 + 19 * i), if z > 0 then 38.5 else -38.5, 24, 0.9, 28, WARM)
			end
		end
	end
	for _, distance in { 8, 106 } do
		for _, z in { -26, 26 } do
			lamp({ Parent = p.Parent, Theme = p.Theme, Y = UP }, nil, x(distance), z, 20, 1.2, 50, WARM)
		end
	end
	spot(p, "Spawn", x(16), 0, if side > 0 then WEST else EAST)
	spot(p, "Exit", x(113), 34, if side > 0 then WEST else EAST)
end

function rooms.Giants(p)
	local room = MuseumPlan.GetRoom("Giants")
	Shell.BuildHallRoof(p.Parent, room, "Vault_Iron", true)
	greatHall(p, 1, "Column_Iron", "RailingIron", "WoodOak")
	for i, piece in { "Case_Skull", "Case_Ammonite", "Case_Skull", "Case_Table" } do
		put(p, piece, 100.5 + 19 * (i - 1), 38.5, NORTH)
	end
	put(p, "Case_Ammonite", 119.5, -38.5, SOUTH)
	put(p, "Case_Table", 138.5, -38.5, SOUTH)
	put(p, "Crate", 157, -39, 14)
	for _, at in { { 79, -38 }, { 79, 38 }, { 181, -14 }, { 181, 14 } } do
		put(p, "Palm", at[1], at[2], if at[1] > 100 then WEST else EAST)
	end
	for _, z in { -27, 27 } do
		put(p, "Bench_Gallery", 129, z, if z > 0 then NORTH else SOUTH)
		put(p, "Bench_Gallery", 110, if z > 0 then 39 else -39, if z > 0 then NORTH else SOUTH, UP)
		put(p, "Palm", 180, z * 1.4, WEST, UP)
	end
	picture(p, "Large", "Masters", 2, 120.5, 43, NORTH, 13)
	picture(p, "Large", "Landscapes", 5, 124, -43, SOUTH, 13)
	picture(p, "Large", "Landscapes", 1, 154, -43, SOUTH, 13)
	picture(p, "Large", "Landscapes", 6, 185, 0, WEST, UP + 12.5)
	spot(p, "Artifact", 110, 40, NORTH)
	spot(p, "Artifact", 181, 0, WEST)
	wayfinder(p, "Keeper's Study", 101, -43, SOUTH, 20.4)
	wayfinder(p, "Royal Treasury", 151, 43, NORTH, 24.4)
end

function rooms.Court(p)
	local room = MuseumPlan.GetRoom("Court")
	Shell.BuildHallRoof(p.Parent, room, "Vault_Barrel", true)
	greatHall(p, -1, "Column_Order", "Balustrade", "MarbleCream")
	local figures = { "Orator", "Venus", "Warrior", "Muse" }
	for i, name in figures do
		if i ~= 1 and i ~= 4 then
			statue(p, name, -(100.5 + 19 * (i - 1)), 38, NORTH)
		end
	end
	statue(p, "Athlete", -119.5, -38, SOUTH)
	statue(p, "Thinker", -170, -39, SOUTH)
	statue(p, "Victory", -181, 0, EAST)
	statue(p, "Muse", -79, -36, EAST)
	statue(p, "Orator", -79, 36, EAST)
	for _, z in { -27, 27 } do
		put(p, "Bench_Gilt", -129, z, if z > 0 then NORTH else SOUTH)
		statue(
			{ Parent = p.Parent, Theme = p.Theme, Y = UP },
			"Bust",
			-110,
			if z > 0 then 41 else -41,
			if z > 0 then NORTH else SOUTH
		)
		statue(
			{ Parent = p.Parent, Theme = p.Theme, Y = UP },
			"Bust",
			-148,
			if z > 0 then 41 else -41,
			if z > 0 then NORTH else SOUTH
		)
		put(p, "Topiary", -181, z * 0.6, EAST)
	end
	spot(p, "Artifact", -138.5, -40, SOUTH)
	spot(p, "Artifact", -84, 40, NORTH)
	wayfinder(p, "Explorers", -151, -43, SOUTH, 24.4)
	wayfinder(p, "Old Masters", -100.5, 43, NORTH, 20.4)
	wayfinder(p, "Portraits", -157.5, 43, NORTH, 20.4)
end

function rooms.Discovery(p)
	local room = MuseumPlan.GetRoom("Discovery")
	Shell.BuildEye(p.Parent, room)
	local center = CFrame.new(0, UP, -111)
	Kit.put(p.Parent, "Ring_Walk", center, p.Theme)
	Kit.put(p.Parent, "Ring_RailInner", center, p.Theme)
	Kit.put(p.Parent, "Ring_RailOuter", center, p.Theme)
	local middle = v(0, 0, -111)
	Shell.CurvedBarrier(p.Parent, 24.4, 0, 360, UP, middle)
	for _, arc in { { 13, 167 }, { 193, 257 }, { 283, 347 } } do
		Shell.CurvedBarrier(p.Parent, 32.6, arc[1], arc[2], UP, middle)
	end
	for _, side in { -1, 1 } do -- bridges to the first-floor galleries
		balcony(p, "WoodPale", side * 31.8, side * 71, -117, -105)
		rail(p, "RailingGlass", side * 32, -117, side * 71, -117)
		rail(p, "RailingGlass", side * 32, -105, side * 71, -105)
	end
	balcony(p, "WoodPale", -7, 7, -79, -73)
	rail(p, "RailingGlass", -7, -79, -7, -73)
	rail(p, "RailingGlass", 7, -79, 7, -73)

	put(p, "Modern_Hoops", -56, -138, 20)
	put(p, "Modern_Pierced", 56, -138, -20)
	put(p, "Modern_Stack", 58, -84, -140)
	put(p, "Modern_Knot", -58, -84, 140)
	for _, x in { -38, 38 } do
		put(p, "Bench_Gallery", x, -88, if x > 0 then WEST else EAST)
		put(p, "Bench_Gallery", x, -134, if x > 0 then WEST else EAST)
		put(p, "Case_Astrolabe", x * 1.15, -146, SOUTH)
	end
	for _, x in { -54, 54 } do -- light slots in the plain ceiling
		for _, z in { -135, -87 } do
			Kit.block(p.Parent, "GlowSoft", v(16, 0.2, 1), CFrame.new(x, 49.9, z), { CanCollide = false })
			Kit.light(p.Parent, "PointLight", CFrame.new(x, 40, z), { Range = 54, Brightness = 1.1, Color = COOL })
			Kit.light(p.Parent, "PointLight", CFrame.new(x, 17, z), { Range = 34, Brightness = 0.7, Color = DAY })
		end
	end
	Kit.sign(
		p.Parent,
		CFrame.new(0, 40, -148.8),
		Vector2.new(104, 5),
		"EVERY DISCOVERY BEGINS WITH A QUESTION",
		{ Transparency = 1, TextColor = Color3.fromRGB(150, 116, 60), Fill = 1, LightInfluence = 0.8 }
	)
	for _, panel in -- backlit photographs
		{
			{ "Masters", 7, -54, -148.8, SOUTH },
			{ "Landscapes", 6, -34, -148.8, SOUTH },
			{ "Landscapes", 1, 34, -148.8, SOUTH },
			{ "Masters", 6, 54, -148.8, SOUTH },
			{ "Landscapes", 5, -32, -73.2, NORTH },
			{ "Masters", 2, 32, -73.2, NORTH },
		}
	do
		local place = CFrame.new(panel[3] :: number, 16.6, panel[4] :: number) * turn(panel[5] :: number)
		Kit.block(p.Parent, "PaintBlack", v(17, 10.6, 0.5), place, { CanCollide = false })
		hangCanvas(p, panel[1] :: string, panel[2] :: number, Vector2.new(16, 9.6), place * CFrame.new(0, 0, 0.2), 0)
	end
	spot(p, "Artifact", -66, -100, EAST)
	spot(p, "Artifact", 66, -100, WEST)
	spot(p, "Exit", -20, -149, SOUTH)
	spot(p, "Spawn", 54, -111, WEST)
	wayfinder(p, "Map Room", -71, -118, EAST, 24.6)
	wayfinder(p, "Reading Room", 71, -118, WEST, 24.6)
	wayfinder(p, "Armoury", -71, -111, EAST, UP + 20.5)
	wayfinder(p, "Winter Garden", 71, -111, WEST, UP + 20.5)
end

function rooms.Entrance(p)
	put(p, "Desk", 0, 104, SOUTH)
	balcony(p, "MarbleCream", -40, 40, 73, 88)
	rail(p, "Balustrade", -40, 88, 40, 88)
	rail(p, "Balustrade", -40.5, 88, -40.5, 150)
	rail(p, "Balustrade", 40.5, 88, 40.5, 150)
	for _, x in { -38, 38 } do
		put(p, "Column_Doric", x, 87, 0)
		for _, z in { 89, 108, 127, 146 } do
			put(p, "Column_Doric", if x > 0 then 42.5 else -42.5, z, 0, UP)
		end
		put(p, "Topiary", x * 0.45, 146, NORTH)
		put(p, "Bench_Gilt", x * 0.95, 110, if x > 0 then WEST else EAST)
		put(p, "Banner", x * 0.68, 90, SOUTH, 49)
	end
	for _, x in { -9, 9 } do -- the great doors
		Kit.block(p.Parent, "WoodDark", v(11, 22, 0.8), CFrame.new(x * 0.61, 11, 149.6))
		for _, y in { 3.5, 9, 14.5 } do
			Kit.block(p.Parent, "WoodRed", v(8, 4.4, 0.3), CFrame.new(x * 0.61, y, 149.1), { CanCollide = false })
		end
		Kit.block(
			p.Parent,
			"Brass",
			v(0.3, 2.4, 0.5),
			CFrame.new(if x > 0 then 0.9 else -0.9, 8, 148.9),
			{ CanCollide = false }
		)
	end
	for i = 0, 3 do -- a queue for the desk
		for _, x in { -12, 12 } do
			put(p, "Stanchion", x, 117 + 6 * i, 0)
			if i < 3 then
				put(p, "Rope", x, 120 + 6 * i, 90)
			end
		end
	end
	Kit.sign(
		p.Parent,
		CFrame.new(0, 25, 88.4),
		Vector2.new(44, 3.4),
		"THE GRAND MUSEUM",
		{ Board = "PaintNavy", TextColor = Color3.fromRGB(244, 214, 150), LightInfluence = 0.2 }
	)
	for _, x in { -27, 27 } do -- what is on today
		local board = Kit.sign(
			p.Parent,
			CFrame.new(x, 7.4, 99) * turn(if x > 0 then -18 else 18),
			Vector2.new(9, 11),
			"",
			{ Board = "PaintNavy", TextColor = Color3.fromRGB(244, 226, 190), Fill = 0.92, LightInfluence = 0.2 }
		)
		board.RichText = true
		board.TextScaled = false
		board.TextSize = 24
		board.TextWrapped = true
		CollectionService:AddTag(board, "ExhibitProgramme")
		Kit.block(p.Parent, "Brass", v(0.4, 3, 0.4), CFrame.new(x, 1.5, 98.4))
		Kit.block(p.Parent, "Brass", v(5, 0.3, 2.4), CFrame.new(x, 0.15, 99))
	end
	lamp(p, "Chandelier", 0, 102, 50, 1.5, 58, WARM)
	lamp(p, "Chandelier", 0, 132, 50, 1.5, 58, WARM)
	for _, x in { -24, 24 } do
		lamp(p, nil, x, 80, 22, 1, 32, WARM)
		lamp(p, nil, x, 130, 26, 1, 44, WARM)
	end
	wayfinder(p, "Grand Atrium", 0, 73, SOUTH, 23)
	wayfinder(p, "Museum Stores", 39, 124, WEST, 20.4)
	wayfinder(p, "Cloakroom", -39, 124, EAST, 20.4)
	spot(p, "Spawn", 0, 142, NORTH)
	spot(p, "Artifact", 34, 141, WEST)
end

function rooms.Stores(p)
	for i = 0, 3 do
		put(p, "StoreShelf", 66, 80 + 11 * i, WEST)
		if i ~= 1 then
			put(p, "StoreShelf", 52, 92 + 11 * i, EAST)
		end
	end
	for _, at in
		{
			{ 45, 78, 8 },
			{ 49.6, 80, 30 },
			{ 45.4, 83, -10 },
			{ 47, 146, 12 },
			{ 60, 146, -20 },
			{ 66, 140, 40 },
			{ 47, 106, 0 },
		}
	do
		put(p, "Crate", at[1], at[2], at[3])
	end
	put(p, "Crate", 46, 80, 20, 4)
	statue(p, "Orator", 56, 144, NORTH)
	for _, z in { 84, 104, 124, 144 } do
		lamp(p, "Lantern", 58, z, 22.5, 0.8, 30, COOL)
	end
	spot(p, "Artifact", 59, 76, SOUTH)
	spot(p, "Exit", 56, 149, NORTH)
end

function rooms.Cloaks(p)
	local cloths = { "VelvetRed", "VelvetGreen", "VelvetNavy", "Leather", "Canvas", "WoodDark" }
	for row = 0, 2 do -- racks of coats, dense enough to stand between
		local z = 82 + 13 * row
		Kit.block(p.Parent, "Brass", v(20, 0.25, 0.25), CFrame.new(-56, 6.4, z))
		for _, x in { -66, -46 } do
			Kit.block(p.Parent, "Brass", v(0.3, 6.4, 0.3), CFrame.new(x, 3.2, z))
			Kit.block(p.Parent, "Brass", v(0.4, 0.2, 3), CFrame.new(x, 0.1, z))
		end
		for i = 0, 11 do
			local cloth = cloths[(i * 5 + row * 2) % #cloths + 1]
			local long = 4 + (i * 7 + row) % 3 * 0.45
			Kit.block(
				p.Parent,
				cloth,
				v(0.7, long, 2.3),
				CFrame.new(-65 + 1.65 * i, 6.1 - long / 2, z) * turn((i * 37) % 13 - 6),
				{ CanCollide = false }
			)
		end
		Kit.barrier(p.Parent, v(20, 6, 0.8), CFrame.new(-56, 3, z))
	end
	for _, z in { 118, 134 } do
		put(p, "Bench_Gallery", -52, z, SOUTH)
	end
	put(p, "Armour", -68, 146, EAST)
	put(p, "Palm", -45, 146, NORTH)
	put(p, "Globe", -67, 76, EAST)
	for _, z in { 88, 114, 138 } do
		lamp(p, "Lantern", -56, z, 22.5, 0.9, 34, WARM)
	end
	picture(p, "Portrait", "Portraits", 4, -56, 149, NORTH)
	spot(p, "Artifact", -68, 112, EAST)
end

-- ---------------------------------------------------------------- north-west: explorers

local function telescope(p: Place, x: number, z: number, facing: number)
	local frame = CFrame.new(x, p.Y, z) * turn(facing)
	for k = 0, 2 do
		local foot = turn(120 * k) * v(0, 0, 2.6)
		Kit.block(
			p.Parent,
			"WoodRed",
			v(0.35, 6.6, 0.35),
			frame * CFrame.lookAt(v(0, 5.6, 0):Lerp(foot, 0.5), foot) * CFrame.Angles(math.pi / 2, 0, 0)
		)
	end
	local barrel = frame * CFrame.new(0, 6.6, 0) * CFrame.Angles(math.rad(-32), 0, 0)
	for _, tube in { { 7, 1.5, 0.6, "Brass" }, { 2.4, 1.9, 4.4, "BrassDark" }, { 2, 0.9, -3.8, "BrassDark" } } do
		local part = Kit.block(
			p.Parent,
			tube[4] :: string,
			v(tube[1] :: number, tube[2] :: number, tube[2] :: number),
			barrel * CFrame.new(0, 0, tube[3] :: number) * turn(90)
		)
		part.Shape = Enum.PartType.Cylinder
	end
end

function rooms.Explorers(p)
	local rng = Random.new(7)
	for _ = 1, 90 do -- a night sky on the ceiling
		local size = rng:NextNumber(0.12, 0.34)
		Kit.block(
			p.Parent,
			"Glow",
			v(size, 0.08, size),
			CFrame.new(rng:NextNumber(-184, -118), 23.97, rng:NextNumber(-148, -46)) * turn(45),
			{ CanCollide = false, CanQuery = false }
		)
	end
	for _, at in { { -180, -144, 45 }, { -122, -144, -45 }, { -180, -51, 135 } } do
		put(p, "Globe", at[1], at[2], at[3])
	end
	telescope(p, -123, -50, 150)
	telescope(p, -181, -97, 90)
	put(p, "Case_Astrolabe", -181, -78, EAST)
	put(p, "Case_Astrolabe", -120, -97, WEST)
	put(p, "Case_Table", -165, -146, SOUTH)
	put(p, "Case_Table", -137, -146, SOUTH)
	put(p, "Bench_Gallery", -181, -120, EAST)
	for _, at in { { -178, -134 }, { -124, -134 }, { -178, -60 }, { -124, -60 } } do
		lamp(p, "Lantern", at[1], at[2], 23.9, 0.9, 34, CANDLE)
	end
	lamp(p, nil, -151, -55, 22, 0.7, 30, Color3.fromRGB(130, 150, 255))
	picture(p, "Large", "Masters", 7, -151, -149, SOUTH, 14.5) -- where the explorers went
	picture(p, "Large", "Maps", 1, -185, -64, EAST, 13)
	picture(p, "Large", "Maps", 2, -185, -136, EAST, 13)
	picture(p, "Large", "Landscapes", 5, -117, -97, WEST, 14)
	spot(p, "Artifact", -151, -147, SOUTH)
	spot(p, "Exit", -185, -110, EAST)
	spot(p, "Spawn", -130, -70, SOUTH)
	wayfinder(p, "Map Room", -117, -124, WEST, 20.4)
end

function rooms.Maps(p)
	put(p, "ReadingTable", -94, -128, SOUTH)
	for _, x in { -98, -90 } do
		put(p, "Chair", x, -123, NORTH)
		put(p, "Chair", x, -133, SOUTH)
	end
	put(p, "Globe", -77, -145, WEST)
	put(p, "Globe", -111, -102, EAST)
	for _, x in { -107.5, -84 } do
		put(p, "Bookcase", x, -147.4, SOUTH)
	end
	picture(p, "Large", "Maps", 1, -115, -141, EAST, 12)
	picture(p, "Large", "Maps", 2, -73, -138.5, WEST, 12)
	picture(p, "Landscape", "Maps", 3, -108, -98, NORTH)
	put(p, "Case_Astrolabe", -78, -102, NORTH)
	lamp(p, "Chandelier", -94, -128, 22.5, 1.3, 40, WARM)
	lamp(p, "Lantern", -94, -106, 22.5, 0.9, 30, WARM)
	spot(p, "Artifact", -95.8, -146, SOUTH)
end

function rooms.Cabinet(p)
	local cases = { "Case_Mask", "Case_Skull", "Case_Vase", "Case_Ammonite", "Case_Dagger", "Case_Mask" }
	for i, piece in cases do
		local column, row = (i - 1) % 3, (i - 1) // 3
		put(p, piece, -104 + 10 * column, -78 + 14 * row, if row == 0 then NORTH else SOUTH)
	end
	put(p, "Case_Table", -94, -71, SOUTH)
	put(p, "Armour_Halberd", -112, -93, 45)
	put(p, "Globe", -76, -93, -45)
	put(p, "Bookcase", -82, -94.4, SOUTH)
	put(p, "StoreShelf", -111, -49, EAST)
	put(p, "Crate", -86, -48, 130) -- clear of the doorway to the stair lobby at (-72, -52)
	put(p, "ShieldTrophy", -73, -74, WEST, 13)
	put(p, "ShieldTrophy", -115, -84, EAST, 13)
	for _, at in { { -104, -84 }, { -84, -84 }, { -94, -56 } } do
		lamp(p, "Lantern", at[1], at[2], 22.5, 0.9, 30, CANDLE)
	end
	spot(p, "Artifact", -76, -80, WEST)
end

-- ---------------------------------------------------------------- north-east: books

function rooms.Library(p)
	for i = 0, 7 do
		put(p, "Bookcase", 81 + 13.7 * i, -147.4, SOUTH)
	end
	for _, x in { 80.5, 121, 144.5, 178.8 } do
		put(p, "Bookcase", x, -86.6, NORTH)
	end
	put(p, "Bookcase", 158, -93.5, NORTH) -- stands clear of the wall: the way into the Lost Archive is behind it
	for _, x in { 114, 144 } do -- reading bays
		put(p, "Bookcase", x - 1.6, -138, WEST)
		put(p, "Bookcase", x + 1.6, -138, EAST)
	end
	for _, x in { 99, 129, 159 } do
		put(p, "ReadingTable", x, -116, SOUTH)
		for _, dx in { -3, 3 } do
			put(p, "Chair", x + dx, -111, NORTH)
			put(p, "Chair", x + dx, -121, SOUTH)
		end
		lamp(p, "Chandelier", x, -116, 22.5, 1.2, 40, WARM)
	end
	put(p, "Globe", 80, -104, EAST)
	put(p, "Globe", 179, -116, WEST)
	put(p, "Palm", 180, -140, WEST)
	statue(p, "Bust", 129, -132, SOUTH)
	statue(p, "Thinker", 99, -133, SOUTH)
	lamp(p, "Lantern", 158, -136, 22.5, 0.8, 28, WARM)
	lamp(p, "Lantern", 176, -98, 22.5, 0.8, 28, WARM)
	lamp(p, "Lantern", 84, -98, 22.5, 0.8, 28, WARM)
	spot(p, "Artifact", 129, -143.4, SOUTH)
	spot(p, "Artifact", 181, -128, WEST)
	spot(p, "Exit", 185, -103, WEST)
	spot(p, "Spawn", 110, -100, SOUTH)
	wayfinder(p, "Keeper's Study", 101, -85, NORTH, 20.4)
end

function rooms.Study(p)
	put(p, "ReadingTable", 112, -62, SOUTH)
	put(p, "Chair", 112, -67, SOUTH)
	put(p, "Bookcase", 121, -81.4, SOUTH)
	put(p, "Bookcase", 82, -81.4, SOUTH)
	put(p, "Globe", 125, -49, -135)
	put(p, "Armour", 77, -62, EAST)
	put(p, "Bench_Gilt", 88, -50, NORTH)
	put(p, "Case_Dagger", 88, -70, EAST)
	-- fireplace in the east wall
	Kit.block(p.Parent, "MarbleCream", v(2.4, 8, 11), CFrame.new(127.8, 4, -64))
	Kit.block(p.Parent, "Black", v(2.5, 5.2, 6.4), CFrame.new(127.7, 2.6, -64), { CanCollide = false })
	Kit.block(p.Parent, "WoodDark", v(3.2, 0.7, 12.4), CFrame.new(127.6, 8.3, -64))
	for i, size in { 1.1, 0.9, 0.8 } do
		Kit.block(
			p.Parent,
			"WoodDark",
			v(size, 0.6, 3.6),
			CFrame.new(126.6, 0.4 + 0.35 * (i - 1), -64.4 + 0.5 * i) * turn(20 * i),
			{ CanCollide = false }
		)
	end
	Kit.block(p.Parent, "LavaGlow", v(0.8, 0.3, 2.6), CFrame.new(126.6, 0.5, -64) * turn(10), { CanCollide = false })
	Kit.light(
		p.Parent,
		"PointLight",
		CFrame.new(124.5, 2.6, -64),
		{ Range = 24, Brightness = 2, Color = Color3.fromRGB(255, 130, 54) }
	)
	picture(p, "Portrait", "Portraits", 1, 129, -64, WEST, 15)
	lamp(p, "Chandelier", 101, -62, 22.5, 1.1, 40, WARM)
	spot(p, "Artifact", 119, -48, NORTH)
end

function rooms.Archive(p)
	for _, z in { -78, -64 } do
		put(p, "StoreShelf", 137, z, EAST)
		put(p, "StoreShelf", 182, z, WEST)
	end
	for _, at in { { 148, -50, 10 }, { 152.4, -49, -14 }, { 146, -55, 30 }, { 166, -79, 5 }, { 170, -52, 20 } } do
		put(p, "Crate", at[1], at[2], at[3])
	end
	put(p, "Crate", 150, -50, 34, 4)
	statue(p, "Warrior", 163, -62, NORTH)
	put(p, "Case_Mask", 152, -66, NORTH)
	put(p, "Globe", 146, -72, NORTH)
	lamp(p, "Lantern", 158, -70, 22.5, 0.7, 34, CANDLE)
	lamp(p, "Lantern", 176, -56, 22.5, 0.5, 26, CANDLE)
	spot(p, "Artifact", 158, -47, NORTH)
	spot(p, "Artifact", 175, -80, SOUTH)
end

-- ---------------------------------------------------------------- south-east: treasure

function rooms.Gems(p)
	put(p, "Case_Crown", 94, 72, NORTH)
	for i, at in { { 82, 62 }, { 106, 58 }, { 82, 84 }, { 106, 84 } } do
		put(p, if i % 2 == 0 then "Case_Gem" else "Case_Gem", at[1], at[2], if at[2] > 72 then NORTH else SOUTH)
		beam(p, at[1], at[2], 23.9, 34, 4, if i % 2 == 0 then COOL else Color3.fromRGB(222, 180, 255))
	end
	beam(p, 94, 72, 23.9, 40, 6, WARM, true)
	put(p, "Bench_Gallery", 94, 86, NORTH)
	put(p, "Plinth_Round", 76, 92, 135)
	put(p, "Plinth_Round", 112, 92, -135)
	for _, at in { { 80, 92 }, { 108, 48 } } do
		lamp(p, nil, at[1], at[2], 20, 0.6, 30, Color3.fromRGB(150, 110, 255))
	end
	spot(p, "Artifact", 76, 74, EAST)
end

function rooms.Vault(p)
	for _, stack in { { 80, 106 }, { 80, 118 }, { 104, 142 } } do -- gold bars, in pyramids
		for layer = 0, 3 do
			for i = 1, 5 - layer do
				for j = 1, 3 do
					if layer == 3 or i == 1 or i == 5 - layer or j == 1 or j == 3 then
						Kit.block(
							p.Parent,
							"Gold",
							v(1.5, 0.7, 2.2),
							CFrame.new(
								stack[1] - (5 - layer) * 0.8 + 1.6 * i - 0.8,
								0.5 + 0.72 * layer,
								stack[2] + 2.4 * (j - 2)
							),
							{ CanCollide = false }
						)
					end
				end
			end
		end
		Kit.block(p.Parent, "Iron", v(9, 0.2, 8), CFrame.new(stack[1], 0.1, stack[2]))
		Kit.barrier(p.Parent, v(7.6, 3, 7), CFrame.new(stack[1], 1.5, stack[2]))
	end
	put(p, "StoreShelf", 88, 147.6, NORTH)
	put(p, "StoreShelf", 76, 134, EAST)
	put(p, "Case_Crown", 94, 126, NORTH)
	put(p, "Crate", 111, 103, 200)
	put(p, "Crate", 111, 146, 20)
	-- the great round door, swung open
	local door = CFrame.new(110, 7.6, 132.6) * turn(14)
	for _, disc in { { 1.8, 13.6, "Steel" }, { 2.3, 10.4, "Iron" }, { 2.7, 3, "Brass" } } do
		local part = Kit.block(
			p.Parent,
			disc[3] :: string,
			v(disc[1] :: number, disc[2] :: number, disc[2] :: number),
			door * turn(90)
		)
		part.Shape = Enum.PartType.Cylinder
	end
	for k = 0, 2 do
		Kit.block(
			p.Parent,
			"Brass",
			v(6.4, 0.4, 0.4),
			door * CFrame.new(0, 0, -1.6) * CFrame.Angles(0, 0, math.rad(60 * k)),
			{ CanCollide = false }
		)
	end
	for _, at in { { 84, 112 }, { 94, 126 }, { 104, 138 } } do
		beam(p, at[1], at[2], 23.9, 80, 2.6, COOL)
	end
	lamp(p, nil, 94, 124, 20, 0.6, 40, COOL)
	spot(p, "Artifact", 96, 146, NORTH)
	spot(p, "Exit", 73, 144, EAST)
	spot(p, "Spawn", 100, 110, NORTH)
end

function rooms.Treasury(p)
	for _, x in { 124, 178 } do
		for _, z in { 68, 126 } do
			put(p, "Column_Order", x, z, 0)
		end
	end
	local pieces = {
		{ "Case_Crown", 124, 56, 135 },
		{ "Case_Dagger", 178, 56, -135 },
		{ "Case_Mask", 124, 140, 45 },
		{ "Case_Crown", 178, 140, -45 },
		{ "Case_Table", 181, 97, WEST },
		{ "Case_Vase", 138, 146, NORTH },
		{ "Case_Dagger", 164, 146, NORTH },
	}
	for _, item in pieces do
		put(p, item[1] :: string, item[2] :: number, item[3] :: number, item[4] :: number)
	end
	for _, z in { 80, 112 } do
		put(p, "Armour_Halberd", 182, z, WEST)
	end
	put(p, "Bench_Gilt", 121, 97, EAST)
	for _, at in { { 130, 54 }, { 172, 54 }, { 130, 140 }, { 172, 140 } } do
		lamp(p, "Lantern", at[1], at[2], 22.5, 1, 34, CANDLE)
	end
	spot(p, "Artifact", 151, 147, NORTH)
	spot(p, "Exit", 185, 130, WEST)
	wayfinder(p, "Gem Cabinet", 117, 66, EAST, 20.4)
end

-- ---------------------------------------------------------------- south-west: pictures

function rooms.Masters(p)
	for i, at in { { -118, 45, SOUTH }, { -83, 45, SOUTH }, { -118, 96, NORTH }, { -83, 96, NORTH } } do
		picture(p, "Landscape", "Masters", i, at[1], at[2], at[3])
	end
	picture(p, "Large", "Masters", 5, -73, 78, WEST, 12.5)
	picture(p, "Portrait", "Portraits", 5, -128, 54, EAST)
	picture(p, "Portrait", "Portraits", 6, -128, 87, EAST)
	screen(p, -90, 70.5, 90, 18, 15)
	picture(p, "Landscape", "Masters", 6, -90.8, 70.5, WEST, 8.6)
	picture(p, "Landscape", "Masters", 7, -89.2, 70.5, EAST, 8.6)
	put(p, "Bench_Gilt", -106, 70.5, EAST)
	statue(p, "Bust", -124, 64, EAST)
	put(p, "Palm", -124, 92, 45)
	put(p, "Palm", -77, 92, -45)
	lamp(p, "Chandelier", -108, 70.5, 22.5, 1.1, 42, WARM)
	spot(p, "Artifact", -76, 64, WEST)
	wayfinder(p, "Portraits", -128, 70.5, EAST, 20.4)
end

function rooms.Portraits(p)
	for i, at in
		{
			{ -178, 45, SOUTH },
			{ -169, 45, SOUTH },
			{ -146, 45, SOUTH },
			{ -137, 45, SOUTH },
			{ -178, 96, NORTH },
			{ -169, 96, NORTH },
			{ -146, 96, NORTH },
			{ -137, 96, NORTH },
		}
	do
		picture(p, "Portrait", "Portraits", i, at[1], at[2], at[3])
	end
	picture(p, "Large", "Masters", 3, -185, 70.5, EAST, 12.5)
	put(p, "Bench_Gilt", -157.5, 66, NORTH)
	put(p, "Bench_Gilt", -157.5, 75, SOUTH)
	statue(p, "Muse", -171, 70.5, EAST)
	for _, z in { 50, 91 } do
		put(p, "Topiary", -133, z, WEST)
		put(p, "Plinth", -181, z, EAST)
	end
	lamp(p, "Chandelier", -148, 70.5, 23.9, 1.1, 42, WARM)
	spot(p, "Artifact", -133, 60, WEST)
	spot(p, "Exit", -185, 87, EAST)
	spot(p, "Spawn", -157.5, 58, NORTH)
end

function rooms.Landscapes(p)
	for i, at in { { -176, 98, SOUTH }, { -139, 98, SOUTH }, { -172, 149, NORTH }, { -143, 149, NORTH } } do
		picture(p, "Landscape", "Landscapes", i, at[1], at[2], at[3])
	end
	picture(p, "Large", "Landscapes", 5, -185, 123.5, EAST, 12.5)
	screen(p, -152, 125, 90, 24, 15)
	picture(p, "Large", "Landscapes", 6, -152.8, 125, WEST, 8)
	picture(p, "Large", "Landscapes", 7, -151.2, 125, EAST, 8)
	put(p, "Bench_Gallery", -167, 125, EAST)
	put(p, "Bench_Gallery", -138, 137, WEST)
	put(p, "Palm", -181, 145, 135)
	put(p, "Palm", -181, 102, 45)
	lamp(p, "Lantern", -170, 110, 22.5, 1, 36, DAY)
	lamp(p, "Lantern", -142, 112, 22.5, 1, 36, DAY)
	lamp(p, "Lantern", -160, 142, 22.5, 1, 36, DAY)
	spot(p, "Artifact", -133, 144, WEST)
	spot(p, "Exit", -185, 108, EAST)
end

function rooms.Salon(p)
	for i, at in { { -118, 98, SOUTH }, { -83, 98, SOUTH } } do
		picture(p, "Portrait", "Portraits", i + 1, at[1], at[2], at[3])
	end
	picture(p, "Large", "Landscapes", 2, -100.5, 149, NORTH, 12.5)
	picture(p, "Portrait", "Portraits", 7, -128, 106, EAST)
	picture(p, "Portrait", "Portraits", 8, -128, 141, EAST)
	for _, at in { { -107, 123.5, EAST }, { -94, 123.5, WEST }, { -100.5, 116, SOUTH }, { -100.5, 131, NORTH } } do
		put(p, "Bench_Gilt", at[1], at[2], at[3])
	end
	statue(p, "Venus", -100.5, 123.5, SOUTH, true)
	put(p, "Topiary", -123, 145, 135)
	put(p, "Topiary", -78, 145, -135)
	put(p, "Case_Vase", -78, 103, -45)
	put(p, "Case_Vase", -123, 132, EAST)
	lamp(p, "Chandelier", -112, 138, 23.9, 1.1, 40, WARM)
	lamp(p, "Chandelier", -88, 109, 23.9, 1.1, 40, WARM)
	spot(p, "Artifact", -77, 138, WEST)
end

-- ---------------------------------------------------------------- first floor, east

function rooms.Garden(p)
	for _, z in { -123.5, -70.5 } do
		for i = 0, 5 do
			put(p, "Vault_Garden", 81.5 + 19 * i, z, 0, 24)
		end
		for _, x in { 72.6, 185.4 } do
			put(p, "VaultEnd", x, z, 0, 24, v(1, 0.64, 0.594))
		end
	end
	Kit.block(p.Parent, "PaintWhite", v(113.9, 1.6, 2), CFrame.new(128.95, p.Y + 24.4, -97))
	for _, x in { 91, 110, 148, 167 } do
		put(p, "Column_Iron", x, -97, 0)
	end
	put(p, "Fountain", 129, -97, 0)
	for i, at in { { 97, -125 }, { 161, -125 }, { 97, -69 }, { 161, -69 } } do
		put(p, "Bed", at[1], at[2], 0)
		put(p, "Fig", at[1], at[2], 77 * i, 1.4)
		for k = 0, 4 do
			local around = turn(72 * k + 20 * i) * CFrame.new(5, 0, 0)
			put(
				p,
				if k % 2 == 0 then "Fern" else "BroadLeaf",
				at[1] + around.X,
				at[2] + around.Z,
				60 * k,
				1.5,
				if k % 2 == 0 then nil else v(0.7, 0.7, 0.7)
			)
		end
	end
	for _, at in
		{
			{ 78, -144 },
			{ 180, -144 },
			{ 129, -144 },
			{ 78, -86 },
			{ 180, -50 },
			{ 180, -97 },
			{ 112, -50 },
			{ 146, -50 },
		}
	do
		put(p, "Palm", at[1], at[2], if at[2] < -100 then SOUTH else NORTH)
	end
	for _, at in { { 129, -118, NORTH }, { 129, -76, SOUTH }, { 108, -97 + 12, WEST }, { 150, -97 - 12, EAST } } do
		put(p, "Bench_Gilt", at[1], at[2], at[3])
	end
	for _, x in { 97, 129, 161 } do
		for _, z in { -123.5, -70.5 } do
			lamp(p, "Lantern", x + 14, z, 36, 0.8, 40, WARM)
		end
	end
	spot(p, "Artifact", 112, -146, SOUTH)
	spot(p, "Artifact", 182, -70, WEST)
	spot(p, "Spawn", 129, -60, NORTH)
end

function rooms.Casts(p)
	put(p, "Plinth_Round", 129, 78, NORTH, 0, v(1.6, 0.7, 1.6))
	person(p, "Victory", 129, 78, NORTH, 3, 1.25)
	local figures = { "Venus", "Athlete", "Orator", "Muse", "Warrior", "Thinker" }
	for i, name in figures do
		local x = 84 + 14 * ((i - 1) % 3) + (if i > 3 then 62 else 0)
		statue(p, name, x, if i % 2 == 0 then 64 else 90, if i % 2 == 0 then SOUTH else NORTH)
	end
	for _, x in { 105, 153 } do -- plaster casts of two doorways, standing as screens
		Kit.block(p.Parent, "Plaster", v(1.6, 24, 4), CFrame.new(x, p.Y + 12, 77 - 12.9))
		Kit.block(p.Parent, "Plaster", v(1.6, 24, 4), CFrame.new(x, p.Y + 12, 77 + 12.9))
		Kit.put(p.Parent, "ArchHead_22", CFrame.new(x, p.Y + 10, 77) * turn(90), { Wall = "Plaster" })
		Kit.put(
			p.Parent,
			"ArchTrim_22",
			CFrame.new(x + 0.6, p.Y, 77) * turn(90),
			{ Trim = "Plaster", Accent = "Travertine" }
		)
	end
	for _, x in { 78, 180 } do
		statue(p, "Bust", x, 50, SOUTH)
		statue(p, "Bust", x, 102, NORTH)
		lamp(p, "Lantern", x, 77, 23.5, 0.9, 36, DAY)
	end
	put(p, "Bench_Gallery", 129, 62, NORTH)
	put(p, "Bench_Gallery", 129, 98, NORTH)
	spot(p, "Artifact", 182, 88, WEST)
	spot(p, "Spawn", 112, 56, SOUTH)
	wayfinder(p, "Hall of Victory", 157.5, 107, NORTH, 20.4)
	wayfinder(p, "Sculptor's Studio", 100.5, 107, NORTH, 20.4)
end

function rooms.Studio(p)
	statue(p, "Athlete", 92, 132, SOUTH)
	for _, rough in { { 106, 134, 6 }, { 112, 128, 8.5 }, { 84, 142, 5 } } do -- marble waiting to be carved
		Kit.block(
			p.Parent,
			"Statue",
			v(3.6, rough[3], 3.2),
			CFrame.new(rough[1], p.Y + rough[3] / 2, rough[2]) * turn(rough[1] * 7)
		)
	end
	person(p, "Bust", 112, 128, NORTH, 8.5)
	put(p, "StoreShelf", 120, 147.6, NORTH)
	put(p, "StoreShelf", 108, 147.6, NORTH)
	put(p, "ReadingTable", 84, 120, SOUTH)
	put(p, "Crate", 77, 145, 20)
	put(p, "Crate", 124, 113, 70)
	put(p, "Chair", 84, 125, NORTH)
	for i = 1, 14 do -- chips on the floor
		local angle = i * 2.4
		Kit.block(
			p.Parent,
			"Statue",
			v(0.4, 0.2, 0.3),
			CFrame.new(106 + 3.4 * math.cos(angle), p.Y + 0.1, 133 + 3 * math.sin(angle)) * turn(i * 50),
			{ CanCollide = false }
		)
	end
	lamp(p, "Lantern", 88, 116, 23.5, 0.8, 34, DAY)
	lamp(p, "Lantern", 114, 140, 23.5, 0.8, 34, DAY)
	spot(p, "Artifact", 97, 146, NORTH)
end

function rooms.Echo(p)
	for i = 0, 2 do
		local size = 15 - 3 * i
		Kit.block(p.Parent, "MarbleBlue", v(size, 1, size), CFrame.new(157.5, p.Y + 0.5 + i, 133))
	end
	person(p, "Victory", 157.5, 133, NORTH, 3, 1.7)
	Kit.spot(
		p.Parent,
		v(150, p.Y + 22, 116),
		v(157.5, p.Y + 11, 133),
		{ Range = 50, Angle = 46, Brightness = 4, Color = DAY, Shadows = false }
	)
	Kit.spot(
		p.Parent,
		v(172, p.Y + 22, 146),
		v(157.5, p.Y + 10, 133),
		{ Range = 40, Angle = 50, Brightness = 3, Color = Color3.fromRGB(110, 140, 255) }
	)
	for _, x in { 136, 179 } do
		put(p, "Column_Doric", x, 114, 0)
		put(p, "Column_Doric", x, 144, 0)
		put(p, "Bench_Gallery", x, 129, if x < 150 then EAST else WEST)
		lamp(p, nil, x, 129, 20, 0.5, 30, Color3.fromRGB(140, 160, 255))
	end
	spot(p, "Artifact", 157.5, 147, NORTH)
end

-- ---------------------------------------------------------------- first floor, west

function rooms.Armoury(p)
	-- an open timber roof, 56 across
	local slope = math.atan2(15, 28)
	for i = 0, 5 do
		put(p, "Truss_Timber", -81.5 - 19 * i, -122, 0, 20)
	end
	for _, side in { -1, 1 } do
		Kit.block(
			p.Parent,
			"Planks",
			v(114, 0.6, 33),
			CFrame.new(-129, p.Y + 28.4, -122 + side * 14) * CFrame.Angles(side * slope, 0, 0)
		)
		for _, x in { -72.6, -185.4 } do -- gables
			local place = CFrame.fromMatrix(
				v(x, p.Y + 28, -122 + side * 14.5),
				Vector3.xAxis * -side,
				Vector3.yAxis,
				Vector3.zAxis * -side
			)
			Kit.block(p.Parent, "Wall", v(1, 16, 29), place, { Wedge = true, Theme = p.Theme })
		end
	end
	for i = 0, 3 do
		local x = -94 - 22 * i
		put(p, if i % 2 == 0 then "Armour" else "Armour_Halberd", x, -146, SOUTH)
		put(p, if i % 2 == 0 then "Armour_Halberd" else "Armour", x - 8, -98, NORTH)
		put(p, "ShieldTrophy", x - 11, -149, SOUTH, 13)
	end
	put(p, "ShieldTrophy", -129, -95, NORTH, 13)
	put(p, "ShieldTrophy", -185, -122, EAST, 14)
	put(p, "Cannon", -140, -122, EAST)
	put(p, "Cannon", -118, -122, WEST)
	put(p, "Case_Dagger", -129, -132, NORTH)
	put(p, "Case_Dagger", -129, -112, SOUTH)
	put(p, "Case_Table", -164, -122, EAST)
	put(p, "Case_Table", -96, -122, WEST)
	put(p, "Crate", -181, -145, 45)
	put(p, "Crate", -181, -99, 130)
	for _, x in { -108, -129, -150 } do
		put(p, "Banner", x - 11, -149.3, SOUTH, 22, v(0.8, 0.6, 1))
		lamp(p, "Lantern", x, -122, 22, 1.2, 46, CANDLE)
	end
	lamp(p, "Lantern", -176, -122, 22, 1, 40, CANDLE)
	lamp(p, "Lantern", -84, -122, 22, 1, 40, CANDLE)
	spot(p, "Artifact", -181, -110, EAST)
	spot(p, "Spawn", -110, -110, EAST)
end

function rooms.Banners(p)
	local colors = {
		Color3.fromRGB(132, 30, 38),
		Color3.fromRGB(32, 72, 62),
		Color3.fromRGB(178, 132, 44),
		Color3.fromRGB(40, 48, 96),
	}
	for i = 0, 5 do
		for j, z in { -82, -56 } do
			local cloth = { Accent = colors[(i + j * 2) % 4 + 1] }
			Kit.put(p.Parent, "Banner", CFrame.new(-82 - 19 * i, p.Y + 22.4, z) * turn(90), cloth, v(1, 0.8, 1))
		end
	end
	for i, x in { -84, -114, -143, -174 } do
		picture(p, "Portrait", "Portraits", i + 2, x, -45, NORTH)
	end
	for _, x in { -84, -129, -174 } do
		picture(p, "Landscape", "Landscapes", math.round(-x / 20), x, -93, SOUTH)
	end
	for _, x in { -96, -129, -162 } do
		put(p, "Bench_Gallery", x, -69, SOUTH)
		lamp(p, "Chandelier", x + 16, -69, 22.5, 1.1, 42, WARM)
	end
	statue(p, "Bust", -112, -90, SOUTH)
	statue(p, "Bust", -146, -90, SOUTH)
	put(p, "Armour", -181, -50, 135)
	put(p, "Armour_Halberd", -181, -88, 45)
	put(p, "Case_Vase", -112.5, -69, SOUTH)
	put(p, "Case_Mask", -145.5, -69, SOUTH)
	spot(p, "Artifact", -182, -69, EAST)
	spot(p, "Artifact", -77, -80, WEST)
end

-- A large abstract canvas: a few flat shapes.
local function abstract(p: Place, x: number, z: number, facing: number, seed: number)
	local rng = Random.new(seed)
	local frame = CFrame.new(x, p.Y + 10, z) * turn(facing)
	Kit.block(
		p.Parent,
		"PaintWhite",
		v(13, 10, 0.5),
		frame * CFrame.new(0, 0, 0.25),
		{ CanCollide = false, Color = Color3.fromRGB(238, 230, 212) }
	)
	local paints = { "PaintRed", "PaintBlue", "PaintYellow", "PaintBlack", "PaintOrange", "PaintTeal" }
	for i = 1, 6 do
		local w, h = rng:NextNumber(1.2, 5), rng:NextNumber(1, 4.4)
		local place = frame
			* CFrame.new(
				rng:NextNumber(-6 + w / 2, 6 - w / 2),
				rng:NextNumber(-4.6 + h / 2, 4.6 - h / 2),
				0.5 + 0.025 * i -- every shape starts at the canvas and stands 0.05 prouder than the last: none flicker
			)
		local shape = Kit.block(
			p.Parent,
			paints[rng:NextInteger(1, #paints)],
			v(w, h, 0.05 * i),
			place,
			{ CanCollide = false, CastShadow = false }
		)
		if i % 3 == 0 then
			shape.Shape = Enum.PartType.Cylinder
			shape.Size = v(0.05 * i, h, h)
			shape.CFrame = MuseumPlan.Origin * place * turn(90)
		end
	end
	Kit.spot(
		p.Parent,
		(frame * CFrame.new(0, 11, 10)).Position,
		frame.Position,
		{ Range = 26, Angle = 70, Brightness = 1.4, Color = DAY }
	)
end

function rooms.Modern(p)
	screen(p, -100, 72, 90, 26, 15)
	screen(p, -146, 80, 0, 24, 15)
	screen(p, -166, 64, 90, 18, 15)
	abstract(p, -99.2, 72, EAST, 1)
	abstract(p, -100.8, 72, WEST, 2)
	abstract(p, -146, 80.8, SOUTH, 3)
	abstract(p, -146, 79.2, NORTH, 4)
	abstract(p, -165.2, 64, EAST, 5)
	abstract(p, -166.8, 64, WEST, 11) -- seed 6 left the blue and black top edges coplanar
	abstract(p, -185, 76, EAST, 7)
	abstract(p, -112, 45, SOUTH, 8)
	abstract(p, -73, 88, WEST, 9)
	abstract(p, -150, 45, SOUTH, 10)
	put(p, "Modern_Knot", -122, 78, -120)
	put(p, "Modern_Hoops", -84, 66, 60)
	put(p, "Modern_Pierced", -178, 96, 130)
	put(p, "Modern_Stack", -130, 100, NORTH)
	put(p, "Bench_Gallery", -122, 62, NORTH)
	put(p, "Bench_Gallery", -176, 76, WEST)
	lamp(p, nil, -86, 90, 20, 0.8, 44, DAY)
	lamp(p, nil, -172, 60, 20, 0.8, 44, DAY)
	spot(p, "Artifact", -77, 100, WEST)
	spot(p, "Artifact", -182, 52, EAST)
	spot(p, "Spawn", -120, 52, SOUTH)
	wayfinder(p, "The Dark Room", -100.5, 107, NORTH, 20.4)
	wayfinder(p, "Sculpture Terrace", -157.5, 107, NORTH, 24.4)
end

function rooms.Annexe(p)
	put(p, "Modern_Stack", -172, 122, 40)
	put(p, "Modern_Pierced", -143, 124, -40)
	put(p, "Modern_Hoops", -158, 138, NORTH)
	for _, x in { -180, -135 } do
		put(p, "Topiary", x, 145, NORTH)
		put(p, "Topiary", x, 113, SOUTH)
	end
	put(p, "Bench_Gallery", -158, 120, SOUTH)
	for _, x in { -172, -143 } do
		lamp(p, nil, x, 130, 20, 0.9, 40, COOL)
	end
	spot(p, "Artifact", -182, 130, EAST)
end

function rooms.Dark(p)
	put(p, "Modern_Mobile", -100.5, 129, 0, 23.9)
	put(p, "Modern_Knot", -88, 140, 200)
	Kit.spot(
		p.Parent,
		v(-112, p.Y + 22, 116),
		v(-99, p.Y + 14, 130),
		{ Range = 46, Angle = 56, Brightness = 7, Color = DAY, Shadows = false }
	)
	beam(p, -88, 140, 23.9, 44, 5, Color3.fromRGB(255, 120, 90), true)
	beam(p, -118, 141, 23.9, 40, 5, Color3.fromRGB(110, 160, 255), true)
	put(p, "Modern_Pierced", -118, 141, 150)
	put(p, "Bench_Gallery", -108, 122, SOUTH)
	put(p, "Bench_Gallery", -84, 120, WEST)
	spot(p, "Artifact", -100.5, 146, NORTH)
end

function rooms.Cafe(p)
	for _, at in { { 50, 82 }, { 52, 100 }, { 50, 118 }, { 54, 138 } } do
		put(p, "CafeTable", at[1], at[2], at[2] * 3)
		lamp(p, "Lantern", at[1], at[2], 22.5, 0.9, 30, WARM)
	end
	Kit.block(p.Parent, "MarbleGreen", v(3, 4, 22), CFrame.new(64, p.Y + 2, 96))
	Kit.block(p.Parent, "MarbleWhite", v(3.8, 0.4, 22.8), CFrame.new(64, p.Y + 4.2, 96))
	Kit.block(p.Parent, "Brass", v(0.2, 0.3, 22), CFrame.new(62.2, p.Y + 0.7, 96), { CanCollide = false })
	put(p, "StoreShelf", 69.6, 92, WEST)
	put(p, "StoreShelf", 69.6, 102, WEST)
	put(p, "Palm", 67, 146, WEST)
	put(p, "Palm", 67, 112, WEST)
	spot(p, "Artifact", 68, 122, WEST)
end

function rooms.Lounge(p)
	put(p, "Bookcase", -69.6, 90, EAST)
	put(p, "Bookcase", -69.6, 104, EAST)
	put(p, "ReadingTable", -55, 104, EAST)
	for _, at in { { -60, 101, EAST }, { -60, 107, EAST }, { -50, 101, WEST }, { -50, 107, WEST } } do
		put(p, "Chair", at[1], at[2], at[3])
	end
	put(p, "Bench_Gilt", -52, 82, SOUTH)
	put(p, "Bench_Gilt", -52, 124, NORTH)
	put(p, "Globe", -66, 118, EAST)
	put(p, "Palm", -67, 145, EAST)
	put(p, "Case_Vase", -46, 138, WEST)
	picture(p, "Landscape", "Landscapes", 3, -56, 149, NORTH)
	for _, z in { 86, 104, 134 } do
		lamp(p, if z == 104 then "Chandelier" else "Lantern", -56, z, 22.5, 0.9, 34, WARM)
	end
	spot(p, "Artifact", -67, 138, EAST)
end

-- ---------------------------------------------------------------- everything

local Furnish = {}

function Furnish.Room(model: Instance, room: any)
	spots = model.Parent:FindFirstChild("Spots") :: Folder
	local place = { Parent = model, Theme = Styles[room.Id].Theme, Y = room.Storey * UP }
	rooms[room.Id](place)
	for _, figure in Figures[room.Id] or {} do -- the extra statues
		statue(place, figure[1], figure[2], figure[3], figure[4])
	end
end

local SMALL_SHADOW = 4 -- studs: a part with no side longer than this casts no shadow, to save frame time on phones

-- Small trim and props stop casting shadows. Figures keep theirs: a thief who takes one over casts a shadow too.
local function trimShadows(museum: Instance)
	for _, part in museum:GetDescendants() do
		if part:IsA("BasePart") and math.max(part.Size.X, part.Size.Y, part.Size.Z) <= SMALL_SHADOW then
			local model = part:FindFirstAncestorOfClass("Model")
			if not (model and model.PrimaryPart and model.PrimaryPart:GetAttribute("Statue")) then
				part.CastShadow = false
			end
		end
	end
end

function Furnish.Bays(museum: Instance)
	local hang = { Giants = 70, Court = 66, Discovery = 49.5 }
	for _, bay in MuseumPlan.Bays do
		buildBay(museum, bay, hang[bay.Id] or 24)
	end
	trimShadows(museum) -- last, so it covers the rooms and the bays
end

return Furnish
