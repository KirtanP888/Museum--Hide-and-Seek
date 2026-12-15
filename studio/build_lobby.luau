-- Builds Workspace.Lobby and makes it the only default spawn: the Museum Gift Shop hall, with a statue gallery to
-- practise poses in through the west door and a training course through the east one. Needs ReplicatedStorage.Poses.
-- Run in Studio's command bar in Edit mode (the lobby is saved in the place, like MapAssets). Safe to run again.

local ORIGIN = CFrame.new(0, 0, 600) -- on the baseplate, well clear of the museum
local WIDTH, DEPTH, HEIGHT = 96, 72, 22 -- the main hall, inside the walls
local WING_LENGTH, WING_DEPTH, WING_Z = 56, 48, 12 -- the two side wings: along x, along z, and their centre's z
local COURSE_LENGTH, COURSE_HEIGHT = 72, 30 -- the east wing is longer and taller, for the climb
local DOOR_Z0, DOOR_Z1, DOOR_HEIGHT = 12, 28, 14 -- the doorway in each side wall
local FLOOR = 1 -- floor top

local WALL = Color3.fromRGB(236, 233, 226)
local BLACK = Color3.fromRGB(28, 29, 33)
local OAK = Color3.fromRGB(190, 150, 108)
local GOLD = Color3.fromRGB(212, 175, 85)
local TEAL = Color3.fromRGB(38, 110, 118)
local CORAL = Color3.fromRGB(222, 104, 84)
local CREAM = Color3.fromRGB(245, 240, 228)
-- The grand finish (T169): marble, gold and red velvet
local MARBLE_WHITE = Color3.fromRGB(236, 232, 224)
local MARBLE_DARK = Color3.fromRGB(46, 44, 50)
local PLASTER = Color3.fromRGB(240, 232, 214)
local VELVET = Color3.fromRGB(140, 24, 40)
local PANEL_GREEN = Color3.fromRGB(38, 78, 64)

local old = workspace:FindFirstChild("Lobby")
if old then
	old:Destroy()
end
local lobby = Instance.new("Model")
lobby.Name = "Lobby"

local function folder(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = lobby
	return f
end
local shell, decor, mapVotes, loadouts = folder("Shell"), folder("Decor"), folder("MapVotes"), folder("Loadouts")
local practice = folder("PracticePoses") -- LobbyService puts a "copy this pose" prompt on each

-- x is right, z is toward the entrance wall, y is the height of the part's centre above the floor.
local function part(parent, name, size, x, y, z, color, material, rotation)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = ORIGIN * CFrame.new(x, FLOOR + y, z) * (rotation or CFrame.identity)
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function surface(target, face)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.3
	gui.Parent = target
	return gui
end

local function text(gui, name, value, y, height, color, font)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.06, y)
	label.Size = UDim2.fromScale(0.88, height)
	label.Font = font or Enum.Font.GothamBold
	label.Text = value
	label.TextColor3 = color
	label.TextScaled = true
	label.Parent = gui
	return label
end

-- Shell
local T = 1
-- A checker of white and black marble tiles over a dark base, so no two faces share a plane
part(shell, "FloorBase", Vector3.new(WIDTH + 2 * T, 1, DEPTH + 2 * T), 0, -0.6, 0, MARBLE_DARK, Enum.Material.Marble)
local TILE = 8
for i = 0, WIDTH / TILE - 1 do
	for j = 0, DEPTH / TILE - 1 do
		local color = if (i + j) % 2 == 0 then MARBLE_WHITE else MARBLE_DARK
		local x, z = -WIDTH / 2 + TILE / 2 + i * TILE, -DEPTH / 2 + TILE / 2 + j * TILE
		part(shell, "FloorTile", Vector3.new(TILE, 0.2, TILE), x, -0.1, z, color, Enum.Material.Marble).Reflectance =
			0.08
	end
end
part(shell, "Ceiling", Vector3.new(WIDTH + 2 * T, 1, DEPTH + 2 * T), 0, HEIGHT + 0.5, 0, PLASTER)
part(shell, "WallNorth", Vector3.new(WIDTH + 2 * T, HEIGHT, T), 0, HEIGHT / 2, -(DEPTH + T) / 2, WALL)
part(shell, "WallSouth", Vector3.new(WIDTH + 2 * T, HEIGHT, T), 0, HEIGHT / 2, (DEPTH + T) / 2, WALL)
-- The side walls, each with a doorway to its wing
for _, side in { -1, 1 } do
	local x = side * (WIDTH + T) / 2
	local name = if side < 0 then "WallWest" else "WallEast"
	for _, run in { { -DEPTH / 2, DOOR_Z0 }, { DOOR_Z1, DEPTH / 2 } } do
		part(shell, name, Vector3.new(T, HEIGHT, run[2] - run[1]), x, HEIGHT / 2, (run[1] + run[2]) / 2, WALL)
	end
	local door = DOOR_Z1 - DOOR_Z0
	part(
		shell,
		name,
		Vector3.new(T, HEIGHT - DOOR_HEIGHT, door),
		x,
		(HEIGHT + DOOR_HEIGHT) / 2,
		DOOR_Z0 + door / 2,
		WALL
	)
end
for _, z in { -DEPTH / 2 + 0.1, DEPTH / 2 - 0.1 } do
	part(shell, "Baseboard", Vector3.new(WIDTH, 0.8, 0.2), 0, 0.4, z, BLACK)
end
for _, x in { -WIDTH / 2 + 0.1, WIDTH / 2 - 0.1 } do
	for _, run in { { -DEPTH / 2, DOOR_Z0 }, { DOOR_Z1, DEPTH / 2 } } do
		part(shell, "Baseboard", Vector3.new(0.2, 0.8, run[2] - run[1]), x, 0.4, (run[1] + run[2]) / 2, BLACK)
	end
end
local function light(panel, range)
	local glow = Instance.new("SurfaceLight")
	glow.Face = Enum.NormalId.Bottom
	glow.Angle = 140
	glow.Range = range or 34
	glow.Brightness = 1.1
	glow.Color = Color3.fromRGB(255, 244, 225)
	glow.Parent = panel
end
local function ceilingLight(x, z)
	light(part(shell, "LightPanel", Vector3.new(10, 0.2, 3), x, HEIGHT - 0.1, z, CREAM, Enum.Material.Neon))
end
for _, x in { -36, -12, 12, 36 } do
	for _, z in { -24, 0, 24 } do
		ceilingLight(x, z)
	end
end

-- The wings: `side` -1 is west, 1 is east. Returns the x of the wing's centre.
local function wing(side, length, height, floorColor, material, wallColor)
	local x = side * (WIDTH / 2 + T + length / 2)
	part(shell, "Floor", Vector3.new(length, 1, WING_DEPTH + 2 * T), x, -0.5, WING_Z, floorColor, material)
	part(shell, "Ceiling", Vector3.new(length, 1, WING_DEPTH + 2 * T), x, height + 0.5, WING_Z, BLACK)
	for _, dz in { -1, 1 } do
		local z = WING_Z + dz * (WING_DEPTH + T) / 2
		part(shell, "WingWall", Vector3.new(length, height, T), x, height / 2, z, wallColor)
	end
	local far = x + side * (length + T) / 2
	part(shell, "WingWall", Vector3.new(T, height, WING_DEPTH + 2 * T), far, height / 2, WING_Z, wallColor)
	if height > HEIGHT then -- close the gap over the main hall's side wall and ceiling
		local rise = height - HEIGHT
		local size = Vector3.new(T, rise, WING_DEPTH + 2 * T)
		part(shell, "WingWall", size, side * (WIDTH + T) / 2, HEIGHT + 1 + rise / 2, WING_Z, wallColor)
	end
	local tall = height > HEIGHT -- more, longer-reaching lights under a higher ceiling
	for _, dx in if tall then { -24, 0, 24 } else { -14, 14 } do
		for _, dz in { -12, 12 } do
			local size = Vector3.new(10, 0.2, 3)
			local panel = part(shell, "LightPanel", size, x + dx, height - 0.1, WING_Z + dz, CREAM, Enum.Material.Neon)
			light(panel, if tall then height + 16 else nil)
		end
	end
	return x
end

-- Default spawn
local rug = part(decor, "Rug", Vector3.new(16, 0.1, 12), 0, 0.05, 8, TEAL, Enum.Material.Fabric)
rug.CanCollide = false
local spawn = Instance.new("SpawnLocation")
spawn.Name = "LobbySpawn"
spawn.Size = Vector3.new(14, 1, 10)
spawn.CFrame = ORIGIN * CFrame.new(0, FLOOR - 0.5, 8) -- flush with the floor, facing the vote board
spawn.Transparency = 1
spawn.Anchored = true
spawn.Duration = 0
spawn.Neutral = true
spawn.Parent = lobby

-- Map vote board (north wall)
local NORTH = -DEPTH / 2
-- When the next heist starts; each client writes the time (RoundClient).
local countdown = part(decor, "Countdown", Vector3.new(18, 2.2, 0.3), 0, 15, NORTH + 0.2, BLACK)
local countdownGui = surface(countdown, Enum.NormalId.Back)
countdownGui.LightInfluence = 0
text(countdownGui, "Time", "NEXT HEIST SOON", 0.1, 0.8, GOLD)
part(decor, "BoardFrame", Vector3.new(25, 11, 0.4), 0, 7.5, NORTH + 0.2, BLACK)
part(
	decor,
	"BoardCork",
	Vector3.new(24, 10, 0.2),
	0,
	7.5,
	NORTH + 0.45,
	Color3.fromRGB(176, 132, 88),
	Enum.Material.Fabric
)
local boardTitle = part(decor, "BoardTitle", Vector3.new(16, 1.6, 0.2), 0, 11.2, NORTH + 0.6, BLACK)
text(surface(boardTitle, Enum.NormalId.Back), "Title", "TONIGHT'S EXHIBITION: VOTE", 0.1, 0.8, CREAM)
local function voteCard(map, blurb, x, color)
	local card = part(mapVotes, map, Vector3.new(9, 7, 0.2), x, 6.6, NORTH + 0.6, color)
	card:SetAttribute("Label", map)
	local gui = surface(card, Enum.NormalId.Back)
	text(gui, "Title", map, 0.08, 0.25, CREAM)
	text(gui, "Blurb", blurb, 0.36, 0.32, CREAM, Enum.Font.GothamBold)
	text(gui, "Votes", "0 votes", 0.72, 0.2, GOLD)
end
voteCard("Standard", "A quiet night at the museum", -5.5, TEAL)
voteCard("Thunderstorm", "Lights out. Lightning gives you away", 5.5, Color3.fromRGB(44, 48, 78))

-- Loadout stations: a wall sign and four display plinths each
local function station(title, slot, side, options)
	local wallX = side * (WIDTH / 2)
	local face = if side < 0 then Enum.NormalId.Right else Enum.NormalId.Left
	local sign = part(decor, slot .. "Sign", Vector3.new(0.3, 2, 30), wallX - side * 0.15, 11, -8, BLACK)
	text(surface(sign, face), "Title", title, 0.1, 0.8, CREAM)
	for i, option in options do
		-- Stations of up to five plinths keep 7 studs apart; a sixth plinth (the thief wall) squeezes them to fit
		local spacing, centre = 7, 2.5
		if #options > 5 then
			spacing, centre = 26 / #options, (#options + 1) / 2
		end
		local z = -8 + (i - centre) * spacing
		local plinth =
			part(loadouts, option.Name, Vector3.new(4, 3.4, 4), wallX - side * 4, 1.7, z, CREAM, Enum.Material.Marble)
		plinth:SetAttribute("Slot", slot)
		plinth:SetAttribute("Label", option.Label)
		local gui = surface(plinth, face)
		text(gui, "Title", option.Label, 0.12, 0.3, BLACK)
		text(gui, "Blurb", option.Blurb, 0.5, 0.36, BLACK, Enum.Font.Gotham)
		option.Display(wallX - side * 4, 3.4, z)
	end
end

local function torch(headSize)
	return function(x, y, z)
		local lie = CFrame.Angles(0, math.rad(90), 0)
		part(decor, "TorchBody", Vector3.new(0.5, 0.5, 1.8), x, y + 0.5, z, BLACK, Enum.Material.Metal)
		local head = part(
			decor,
			"TorchHead",
			Vector3.new(0.6, headSize, headSize),
			x,
			y + headSize / 2,
			z - 1.2,
			BLACK,
			Enum.Material.Metal,
			lie
		)
		head.Shape = Enum.PartType.Cylinder
		local lens = part(
			decor,
			"TorchLens",
			Vector3.new(0.1, headSize * 0.8, headSize * 0.8),
			x,
			y + headSize / 2,
			z - 1.53,
			Color3.fromRGB(255, 236, 170),
			Enum.Material.Neon,
			lie
		)
		lens.Shape = Enum.PartType.Cylinder
	end
end
station("GUARD EQUIPMENT", "GuardLoadout", -1, {
	{ Name = "WideBeam", Label = "Wide-Beam", Blurb = "Flood: light up everything around you", Display = torch(1.6) },
	{
		Name = "Spotlight",
		Label = "Spotlight",
		Blurb = "Focus: a long beam that catches at once",
		Display = torch(0.8),
	},
	{
		Name = "MotionSensor",
		Label = "Motion Sensor",
		Blurb = "Three long-range sensors that say which one tripped",
		Display = function(x, y, z)
			part(decor, "SensorBase", Vector3.new(1.4, 0.8, 1.4), x, y + 0.4, z, BLACK, Enum.Material.Metal)
			local lamp =
				part(decor, "SensorLamp", Vector3.new(0.6, 0.6, 0.6), x, y + 1.1, z, Color3.fromRGB(255, 40, 40))
			lamp.Shape = Enum.PartType.Ball
			lamp.Material = Enum.Material.Neon
		end,
	},
	{
		Name = "FastAlarm",
		Label = "Fast Alarm",
		Blurb = "Faster alarm that shows movers through walls",
		Display = function(x, y, z)
			part(decor, "SirenBase", Vector3.new(1.6, 0.4, 1.6), x, y + 0.2, z, BLACK, Enum.Material.Metal)
			local dome = part(decor, "SirenDome", Vector3.new(1.4, 1.2, 1.2), x, y + 1, z, CORAL, Enum.Material.Neon)
			dome.Shape = Enum.PartType.Cylinder
		end,
	},
})
station("THIEF PERKS", "ThiefPerk", 1, {
	{
		Name = "SilentFootsteps",
		Label = "Silent Footsteps",
		Blurb = "Nobody hears you run, and sensors miss you walking",
		Display = function(x, y, z)
			for _, dz in { -0.5, 0.5 } do
				part(decor, "ShoeSole", Vector3.new(2, 0.2, 0.8), x, y + 0.1, z + dz, CREAM)
				part(
					decor,
					"ShoeToe",
					Vector3.new(1.1, 0.4, 0.7),
					x - 0.4,
					y + 0.4,
					z + dz,
					CORAL,
					Enum.Material.Fabric
				)
				part(
					decor,
					"ShoeHeel",
					Vector3.new(0.8, 0.9, 0.7),
					x + 0.55,
					y + 0.65,
					z + dz,
					CORAL,
					Enum.Material.Fabric
				)
			end
		end,
	},
	{
		Name = "CoinFlip",
		Label = "Coin Flip",
		Blurb = "Toss a coin: guards think they see you there",
		Display = function(x, y, z)
			local coin = part(decor, "Coin", Vector3.new(0.2, 1.8, 1.8), x, y + 0.9, z, GOLD, Enum.Material.Metal)
			coin.Shape = Enum.PartType.Cylinder
		end,
	},
	{
		Name = "SmokeBomb",
		Label = "Smoke Bomb",
		Blurb = "Two uses. Blinds guards inside, but the pop is heard",
		Display = function(x, y, z)
			local bomb = part(
				decor,
				"Bomb",
				Vector3.new(1.6, 1.6, 1.6),
				x,
				y + 0.8,
				z,
				Color3.fromRGB(70, 72, 78),
				Enum.Material.Metal
			)
			bomb.Shape = Enum.PartType.Ball
			part(decor, "Fuse", Vector3.new(0.15, 0.7, 0.15), x, y + 1.95, z, CORAL)
		end,
	},
	{
		Name = "QuickHands",
		Label = "Quick Hands",
		Blurb = "Grab, steal and smuggle four times as fast",
		Display = function(x, y, z)
			for _, dz in { -0.6, 0.6 } do
				part(decor, "GlovePalm", Vector3.new(0.9, 0.5, 0.8), x, y + 0.4, z + dz, CORAL, Enum.Material.Fabric)
				part(
					decor,
					"GloveCuff",
					Vector3.new(0.9, 0.6, 0.3),
					x + 0.8,
					y + 0.4,
					z + dz,
					CREAM,
					Enum.Material.Fabric
				)
			end
		end,
	},
	{
		Name = "Decoy",
		Label = "Decoy",
		Blurb = "Two uses. Leave a copy of you. Breaking it blinds a guard",
		Display = function(x, y, z)
			local grey = Color3.fromRGB(163, 162, 165)
			part(decor, "DecoyBody", Vector3.new(0.8, 1.2, 0.6), x, y + 0.6, z, grey)
			part(decor, "DecoyHead", Vector3.new(0.6, 0.6, 0.6), x, y + 1.5, z, grey).Shape = Enum.PartType.Ball
		end,
	},
	{
		Name = "Distraction",
		Label = "Noise Canister",
		Blurb = "Throw it: where it pops, guards walk to the bang",
		Display = function(x, y, z)
			local canister = part(
				decor,
				"Canister",
				Vector3.new(1.6, 0.9, 0.9),
				x,
				y + 0.6,
				z,
				Color3.fromRGB(115, 118, 128),
				Enum.Material.Metal
			)
			canister.Shape = Enum.PartType.Cylinder
		end,
	},
})

-- The crew's planning table: the museum's ground floor on a blueprint, with the targets marked.
local PLAN_Z = -12
local Plan = require(game:GetService("ReplicatedStorage").MuseumPlan)
part(decor, "PlanTableTop", Vector3.new(16, 0.4, 13.4), 0, 2.8, PLAN_Z, Color3.fromRGB(92, 64, 44), Enum.Material.Wood)
for _, x in { -7, 7 } do
	for _, z in { -5.6, 5.6 } do
		part(decor, "PlanTableLeg", Vector3.new(0.8, 2.6, 0.8), x, 1.3, PLAN_Z + z, BLACK, Enum.Material.Metal)
	end
end
local sheet = part(
	decor,
	"Blueprint",
	Vector3.new(12, 0.1, 14.6),
	0,
	3.05,
	PLAN_Z,
	Color3.fromRGB(24, 62, 108),
	nil,
	CFrame.Angles(0, math.rad(-90), 0) -- so the top of the drawing is north, away from the spawn
)
local sheetGui = surface(sheet, Enum.NormalId.Top)
sheetGui.LightInfluence = 0.1
local function box(x, y, width, height, color, transparency)
	local frame = Instance.new("Frame")
	frame.Position = UDim2.fromScale(x, y)
	frame.Size = UDim2.fromScale(width, height)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = transparency
	frame.BorderSizePixel = 0
	frame.Parent = sheetGui
	return frame
end
local half = Plan.HalfSize
for i, room in Plan.Rooms do
	if room.Storey == 0 and room.Id ~= "Atrium" then
		local outline = box(
			0.04 + 0.92 * (room.X0 + half.X) / (2 * half.X),
			0.04 + 0.92 * (room.Z0 + half.Y) / (2 * half.Y),
			0.92 * (room.X1 - room.X0) / (2 * half.X),
			0.92 * (room.Z1 - room.Z0) / (2 * half.Y),
			CREAM,
			1
		)
		local stroke = Instance.new("UIStroke")
		stroke.Color = CREAM
		stroke.Thickness = 3
		stroke.Parent = outline
		if i % 4 == 0 then -- a target
			local mark = Instance.new("TextLabel")
			mark.BackgroundTransparency = 1
			mark.Size = UDim2.fromScale(1, 1)
			mark.Font = Enum.Font.GothamBlack
			mark.Text = "X"
			mark.TextColor3 = CORAL
			mark.TextScaled = true
			mark.Parent = outline
		end
	end
end
text(sheetGui, "Title", "THE JOB", 0.44, 0.1, GOLD)
for i, at in { { -5.5, 3.5 }, { 6, -4 } } do -- a mug and a lantern on the paper
	part(decor, "PlanItem", Vector3.new(0.9, 1, 0.9), at[1], 3.6, PLAN_Z + at[2], if i == 1 then CORAL else GOLD)
end

-- Which role they would rather play (north wall, beside the vote board). The same kind of plinth as the loadouts, so
-- LobbyService handles them alike. A preference never guarantees a role: see RolePicker.
local roleSign = part(decor, "RoleSign", Vector3.new(20, 2, 0.3), 34, 14, NORTH + 0.15, BLACK)
text(surface(roleSign, Enum.NormalId.Back), "Title", "I'D RATHER PLAY...", 0.1, 0.8, CREAM)
for i, role in
	{
		{ Name = "Guard", Label = "Guard", Blurb = "Ask for the flashlight", Color = TEAL },
		{ Name = "Any", Label = "Either", Blurb = "Take turns", Color = CREAM },
		{ Name = "Thief", Label = "Thief", Blurb = "Ask to sneak", Color = CORAL },
	}
do
	local x = 20 + i * 7 -- clear of the north-east column, which mirrors the north-west one
	local plinth = part(loadouts, role.Name, Vector3.new(4, 3.4, 4), x, 1.7, NORTH + 7, CREAM, Enum.Material.Marble)
	plinth:SetAttribute("Slot", "RolePreference")
	plinth:SetAttribute("Label", role.Label)
	local gui = surface(plinth, Enum.NormalId.Back)
	text(gui, "Title", role.Label, 0.12, 0.3, BLACK)
	text(gui, "Blurb", role.Blurb, 0.5, 0.36, BLACK, Enum.Font.Gotham)
	part(decor, "RoleToken", Vector3.new(1.4, 1.4, 1.4), x, 4.1, NORTH + 7, role.Color).Shape = Enum.PartType.Ball
end

-- Checkout (south wall)
local SOUTH = DEPTH / 2
local signBoard = part(decor, "ShopSign", Vector3.new(26, 3, 0.3), 0, 12, SOUTH - 0.15, BLACK)
text(surface(signBoard, Enum.NormalId.Front), "Title", "MUSEUM GIFT SHOP", 0.15, 0.7, GOLD)

-- Cosmetic shop kiosk: a prompt on it opens the shop (MonetizationService adds the prompt when the game starts)
local kiosk = part(decor, "CosmeticKiosk", Vector3.new(4, 4, 2), 12.5, 2, SOUTH - 6, BLACK)
local kioskTop = part(decor, "KioskSign", Vector3.new(4.4, 1.2, 2.4), 12.5, 4.6, SOUTH - 6, GOLD, Enum.Material.Metal)
text(surface(kioskTop, Enum.NormalId.Front), "Title", "COSMETIC SHOP", 0.1, 0.8, BLACK)
text(surface(kiosk, Enum.NormalId.Front), "Title", "Outfits, torches & more", 0.3, 0.3, CREAM, Enum.Font.Gotham)

-- New players: where the loadout stations are and what they do. The how-to-play cards are in HelpClient.
-- Centred on the shelf (x -22), 8.3 to 13.3 high: above the top row of stock (8.1), between the sconces at x -30 and -14,
-- and clear of the paintings (the south wall's are at x +-40, see the end of the file). Nothing may stand in front of it.
local helpBoard = part(decor, "HelpSign", Vector3.new(14, 5, 0.3), -22, 10.8, SOUTH - 0.2, BLACK)
local helpGui = surface(helpBoard, Enum.NormalId.Front)
text(helpGui, "Title", "NEW HERE?", 0.06, 0.24, GOLD)
text(helpGui, "Blurb1", "GUARD EQUIPMENT: your flashlight (west wall)", 0.34, 0.16, CREAM, Enum.Font.Gotham)
text(helpGui, "Blurb2", "THIEF PERKS: your trick (east wall)", 0.52, 0.16, CREAM, Enum.Font.Gotham)
text(helpGui, "Blurb3", "Walk up to a plinth and press its prompt", 0.7, 0.14, CREAM, Enum.Font.Gotham)
part(decor, "Counter", Vector3.new(16, 3.4, 3), 0, 1.7, SOUTH - 6, CREAM)
part(decor, "CounterTop", Vector3.new(16.6, 0.3, 3.6), 0, 3.55, SOUTH - 6, OAK, Enum.Material.Wood)
part(decor, "Register", Vector3.new(2, 0.8, 1.6), -4, 4.1, SOUTH - 6, BLACK)
part(
	decor,
	"RegisterScreen",
	Vector3.new(1.8, 1.3, 0.15),
	-4,
	5.1,
	SOUTH - 6,
	TEAL,
	Enum.Material.Glass,
	CFrame.Angles(math.rad(15), 0, 0)
)
for i = 1, 5 do
	part(decor, "GiftBag", Vector3.new(0.9, 1.2, 0.6), 1 + i * 1.1, 4.3, SOUTH - 6, if i % 2 == 0 then CORAL else TEAL)
end

-- Merchandise shelves along the south corners and display tables in the middle
local rng = Random.new(6)
local palette = { TEAL, CORAL, GOLD, CREAM, Color3.fromRGB(92, 70, 120) }
local function merchandise(x, y, z)
	local kind = rng:NextInteger(1, 3)
	local color = palette[rng:NextInteger(1, #palette)]
	if kind == 1 then -- mug
		local mug = part(
			decor,
			"Mug",
			Vector3.new(0.9, 0.8, 0.8),
			x,
			y + 0.45,
			z,
			color,
			nil,
			CFrame.Angles(0, 0, math.rad(90))
		)
		mug.Shape = Enum.PartType.Cylinder
	elseif kind == 2 then -- book
		part(decor, "Book", Vector3.new(0.9, 1.2, 0.3), x, y + 0.6, z, color)
	else -- miniature bust
		part(decor, "BustBase", Vector3.new(0.7, 0.4, 0.7), x, y + 0.2, z, BLACK)
		part(decor, "BustHead", Vector3.new(0.7, 0.9, 0.7), x, y + 0.8, z, Color3.new(1, 1, 1), Enum.Material.Marble).Shape =
			Enum.PartType.Ball
	end
end
for _, side in { -1, 1 } do
	local x = side * 22
	part(decor, "ShelfBack", Vector3.new(16, 9, 0.3), x, 4.5, SOUTH - 0.15, OAK, Enum.Material.Wood)
	for level = 0, 2 do
		local y = 1.5 + level * 2.6
		part(decor, "Shelf", Vector3.new(16, 0.3, 2), x, y, SOUTH - 1.2, OAK, Enum.Material.Wood)
		for i = 0, 7 do
			merchandise(x - 7 + i * 2, y + 0.15, SOUTH - 1.2)
		end
	end
	local tableX = side * 15
	part(decor, "TableTop", Vector3.new(7, 0.3, 5), tableX, 2.85, 6, OAK, Enum.Material.Wood)
	part(decor, "TableBase", Vector3.new(6, 2.7, 4), tableX, 1.35, 6, BLACK)
	for dx = -2, 2, 2 do
		for dz = -1.2, 1.2, 2.4 do
			merchandise(tableX + dx, 3, 6 + dz)
		end
	end
end

-- Posters
for _, poster in
	{
		{ "THE CLASSICAL WING", -22, TEAL },
		{ "DEEP SEA & SAIL", 22, CORAL },
		{ "ANCIENT EGYPT", -38, GOLD },
		{ "OUTER SPACE", 38, Color3.fromRGB(44, 48, 78) },
	}
do
	local p = part(decor, "Poster", Vector3.new(7, 9, 0.2), poster[2], 7.5, NORTH + 0.1, poster[3])
	local gui = surface(p, Enum.NormalId.Back)
	text(gui, "Title", poster[1], 0.1, 0.3, CREAM)
	text(gui, "Blurb", "Now showing", 0.8, 0.1, CREAM, Enum.Font.Gotham)
end

-- Doorway signs, facing into the hall
for _, door in { { -1, "STATUE GALLERY" }, { 1, "TRAINING COURSE" } } do
	local side = door[1]
	local face = if side < 0 then Enum.NormalId.Right else Enum.NormalId.Left
	local z = (DOOR_Z0 + DOOR_Z1) / 2
	local sign = part(decor, "DoorSign", Vector3.new(0.3, 3, 16), side * (WIDTH / 2 - 0.15), DOOR_HEIGHT + 2, z, BLACK)
	text(surface(sign, face), "Title", door[2], 0.15, 0.7, GOLD)
end

-- Hanging model of the planets over the hall
local function ball(parent, name, diameter, x, y, z, color, material)
	local p = part(parent, name, Vector3.one * diameter, x, y, z, color, material)
	p.Shape = Enum.PartType.Ball
	return p
end
part(decor, "OrreryCable", Vector3.new(0.3, 3, 0.3), 0, HEIGHT - 1.5, -6, BLACK, Enum.Material.Metal)
ball(decor, "Sun", 4, 0, HEIGHT - 4, -6, Color3.fromRGB(255, 200, 80), Enum.Material.Neon)
for i, planet in
	{
		{ 4.5, 0.8, CREAM },
		{ 6.5, 1.3, CORAL },
		{ 8.5, 1.5, TEAL },
		{ 10.5, 1.1, Color3.fromRGB(190, 90, 60) },
		{ 13, 2.4, OAK },
	}
do
	local angle = i * 2.4
	local radius = planet[1]
	local x, z = math.cos(angle) * radius, -6 + math.sin(angle) * radius
	part(
		decor,
		"OrreryArm",
		Vector3.new(0.15, 0.15, radius),
		x / 2,
		HEIGHT - 4,
		(z - 6) / 2,
		GOLD,
		Enum.Material.Metal,
		CFrame.Angles(0, math.atan2(x, z + 6), 0)
	)
	ball(decor, "Planet", planet[2], x, HEIGHT - 4, z, planet[3])
end

-- Benches to sit on, and balls to kick about while waiting
for _, side in { -1, 1 } do
	for i = -1, 1 do
		local seat = Instance.new("Seat")
		seat.Name = "BenchSeat"
		seat.Size = Vector3.new(3, 1, 3)
		seat.CFrame = ORIGIN * CFrame.new(side * 40 + i * 3, FLOOR + 1.5, SOUTH - 3)
		seat.Color = TEAL
		seat.Material = Enum.Material.Fabric
		seat.Anchored = true
		seat.Parent = decor
	end
	part(decor, "BenchBack", Vector3.new(9, 3, 0.6), side * 40, 3.4, SOUTH - 1.2, TEAL, Enum.Material.Fabric)
	part(decor, "BenchBase", Vector3.new(9, 1, 3), side * 40, 0.5, SOUTH - 3, BLACK)

	local toy = ball(decor, "KickBall", 3, side * 14, 1.5, -22, if side < 0 then CORAL else GOLD)
	toy.Anchored = false
	toy.CustomPhysicalProperties = PhysicalProperties.new(0.15, 0.3, 0.8)
end

-- West wing: statues in the museum's poses, to copy, and the trophy wall
local Poses = require(game:GetService("ReplicatedStorage").Poses)
local west =
	wing(-1, WING_LENGTH, HEIGHT, Color3.fromRGB(70, 72, 82), Enum.Material.Marble, Color3.fromRGB(112, 52, 60))
local STONE = Color3.fromRGB(224, 221, 212)

-- A plain blocky figure standing on `base` (its front is the base's -Z), jointed the way a character is.
local function figure(base, joints)
	local function limb(parent, joint, anchor, name, size, offset)
		local p = part(decor, name, size, 0, 0, 0, STONE, Enum.Material.Marble)
		p.CFrame = parent * CFrame.new(anchor) * (joints[joint] or CFrame.identity) * CFrame.new(offset)
		return p.CFrame
	end
	local hips = limb(base, "Root", Vector3.new(0, 3.1, 0), "Hips", Vector3.new(2, 0.6, 1), Vector3.zero)
	local chest = limb(hips, "Waist", Vector3.new(0, 0.3, 0), "Chest", Vector3.new(2, 1.6, 1), Vector3.new(0, 0.8, 0))
	limb(chest, "Neck", Vector3.new(0, 0.8, 0), "Head", Vector3.one * 1.2, Vector3.new(0, 0.6, 0))
	for side, name in { [-1] = "Left", [1] = "Right" } do
		local arm = Vector3.new(0.75, 1.3, 0.75)
		local upper =
			limb(chest, name .. "Shoulder", Vector3.new(side * 1.4, 0.55, 0), "Arm", arm, Vector3.new(0, -0.55, 0))
		limb(upper, name .. "Elbow", Vector3.new(0, -0.65, 0), "Forearm", arm, Vector3.new(0, -0.65, 0))
		local leg = Vector3.new(0.9, 1.4, 0.9)
		local thigh = limb(hips, name .. "Hip", Vector3.new(side * 0.5, -0.3, 0), "Thigh", leg, Vector3.new(0, -0.7, 0))
		limb(thigh, name .. "Knee", Vector3.new(0, -0.7, 0), "Shin", leg, Vector3.new(0, -0.7, 0))
	end
end

local perRow = math.ceil(#Poses / 2)
for i, pose in Poses do
	local row = if i <= perRow then -1 else 1 -- north row, then south row
	local column = (i - 1) % perRow
	local x = west - WING_LENGTH / 2 + (column + 0.5) * WING_LENGTH / perRow
	local z = WING_Z + row * (WING_DEPTH / 2 - 4)
	local turn = CFrame.Angles(0, if row < 0 then math.pi else 0, 0) -- facing the middle of the room
	local plinth = part(practice, pose.Name, Vector3.new(5, 2, 5), x, 1, z, BLACK, Enum.Material.Marble)
	plinth:SetAttribute("Pose", pose.Name)
	plinth:SetAttribute("Label", pose.Name)
	local face = if row < 0 then Enum.NormalId.Back else Enum.NormalId.Front
	text(surface(plinth, face), "Title", string.upper(pose.Name), 0.2, 0.6, GOLD)
	figure(ORIGIN * CFrame.new(x, FLOOR + 2, z) * turn, pose.Joints)
	if pose.Joints.Root then -- a seated pose needs something to sit on
		local behind = z + row * 1.2
		part(decor, "StatueSeat", Vector3.new(2.2, 1.4, 1.6), x, 2.7, behind, BLACK, Enum.Material.Marble)
	end
end

local gallerySign = part(decor, "PracticeSign", Vector3.new(14, 4, 0.4), west + 8, 2, WING_Z, BLACK)
for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
	local gui = surface(gallerySign, face)
	text(gui, "Title", "STRIKE A POSE", 0.08, 0.38, GOLD)
	text(gui, "Blurb", "Thieves vanish by copying statues. Try one: walk to move again.", 0.55, 0.32, CREAM)
end

local trophyX = west - WING_LENGTH / 2 + 0.3
local trophySign = part(decor, "TrophySign", Vector3.new(0.3, 2.5, 20), trophyX, 13, WING_Z, BLACK)
text(surface(trophySign, Enum.NormalId.Right), "Title", "HALL OF FAME", 0.1, 0.8, GOLD)
for level = 0, 2 do
	local y = 3 + level * 3.2
	part(decor, "TrophyShelf", Vector3.new(2, 0.3, 30), trophyX + 1, y, WING_Z, OAK, Enum.Material.Wood)
	for i = 0, 6 do
		local z = WING_Z - 12 + i * 4
		local size = 1 + (i + level) % 3 * 0.35
		part(decor, "CupBase", Vector3.new(0.9, 0.4, 0.9), trophyX + 1, y + 0.35, z, BLACK)
		part(decor, "CupStem", Vector3.new(0.3, 0.6, 0.3), trophyX + 1, y + 0.85, z, GOLD, Enum.Material.Metal)
		local cup = part(
			decor,
			"Cup",
			Vector3.new(size, size, size),
			trophyX + 1,
			y + 1.15 + size / 2,
			z,
			GOLD,
			Enum.Material.Metal,
			CFrame.Angles(0, 0, math.rad(90))
		)
		cup.Shape = Enum.PartType.Cylinder
	end
end

-- East wing: a climb to the golden idol
local east = wing(
	1,
	COURSE_LENGTH,
	COURSE_HEIGHT,
	Color3.fromRGB(52, 56, 66),
	Enum.Material.Concrete,
	Color3.fromRGB(70, 92, 104)
)
local left = east - COURSE_LENGTH / 2 -- the doorway end

local function step(x, z, width, top)
	part(decor, "Step", Vector3.new(width, 1, width), x, top - 0.5, z, OAK, Enum.Material.Wood)
	part(decor, "StepPost", Vector3.new(1.5, top - 1, 1.5), x, (top - 1) / 2, z, BLACK, Enum.Material.Metal)
end
-- Gaps are about 5.5 studs: a jump at walking speed clears about 7.5 while rising 2.
step(left + 12, -2, 6, 3)
step(left + 23, -5, 5, 5)
step(left + 33.5, -5, 5, 7)
step(left + 44, -5, 5, 9)
step(left + 54.5, -5, 5, 9)
step(left + 63, 2, 6, 11)
part(decor, "Beam", Vector3.new(1, 1, 18), left + 63, 10.5, 14, CORAL, Enum.Material.Metal)
step(left + 63, 26, 6, 11)
step(left + 53, 30, 4, 13)
step(left + 43.5, 29, 4, 15)
step(left + 34, 31, 4, 17)
step(left + 23, 28, 8, 17)

-- The idol is a Blender piece (blender/grand/course.py, file "Course") when the place has it in ServerStorage.MuseumKit
-- (Assets.LoadKit({ "Course" })); until then, plain parts.
local kitIdol = game:GetService("ServerStorage"):FindFirstChild("MuseumKit")
kitIdol = kitIdol and kitIdol:FindFirstChild("Idol")
local glow = Instance.new("PointLight")
glow.Color = Color3.fromRGB(255, 210, 110)
glow.Range = 18
if kitIdol then
	local base = ORIGIN * CFrame.new(left + 23, FLOOR + 17, 28) * CFrame.Angles(0, math.rad(-90), 0) -- faces the doorway end
	for _, original in kitIdol:GetChildren() do
		local piece = original:Clone()
		piece:SetAttribute("Material", nil)
		piece.Name = "Idol"
		piece.CFrame = base * (original :: BasePart).CFrame
		piece.Anchored = true
		piece.Parent = decor
		if piece.Color.R > 0.8 and piece.Color.B < 0.4 then
			glow.Parent = piece -- the gold body
		end
	end
else
	part(decor, "IdolPlinth", Vector3.new(2, 3, 2), left + 23, 18.5, 28, BLACK, Enum.Material.Marble)
	part(decor, "IdolBody", Vector3.new(1.8, 2.8, 1.2), left + 23, 21.4, 28, GOLD, Enum.Material.Metal)
	ball(decor, "IdolHead", 1.6, left + 23, 23.6, 28, GOLD, Enum.Material.Metal)
	glow.Parent = decor.IdolHead
end

local courseSign = part(decor, "CourseSign", Vector3.new(0.4, 4, 14), east + COURSE_LENGTH / 2 - 0.3, 20, WING_Z, BLACK)
local courseGui = surface(courseSign, Enum.NormalId.Left)
text(courseGui, "Title", "TRAINING COURSE", 0.08, 0.4, GOLD)
text(courseGui, "Blurb", "Climb to the golden idol", 0.56, 0.3, CREAM)

local template = workspace:FindFirstChild("SpawnLocation")
if template then
	template:Destroy() -- the default template's spawn, inside the museum
end
lobby.Parent = workspace

-- The grand finish (T169) ---------------------------------------------------------------------------------------
-- Built last, from the room's own numbers, and every piece that could land on something already in the hall is
-- skipped if it would (so the stations, shelves and signs keep their places).
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
overlap.FilterDescendantsInstances = { lobby }
local function free(x, y, z, size)
	local at = ORIGIN * CFrame.new(x, FLOOR + y, z)
	return #workspace:GetPartBoundsInBox(at, size, overlap) == 0
end
local function trim(name, size, x, y, z)
	return part(shell, name, size, x, y, z, GOLD, Enum.Material.Metal)
end
local function pillar(parent, name, diameter, height, x, y, z, color, material)
	local p = part(
		parent,
		name,
		Vector3.new(height, diameter, diameter),
		x,
		y,
		z,
		color,
		material,
		CFrame.Angles(0, 0, math.pi / 2)
	)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Marble walls, a gold cornice and a dark green marble dado with a gold rail
for _, wall in shell:GetChildren() do
	if wall.Name:sub(1, 4) == "Wall" then
		wall.Material, wall.Reflectance = Enum.Material.Marble, 0.03
	end
end
-- 0.04 thinner and lower than the ceiling beams so the gold and cream faces do not share a plane (z-fight)
trim("Cornice", Vector3.new(WIDTH, 1.24, 0.66), 0, HEIGHT - 0.62, -DEPTH / 2 + 0.33)
trim("Cornice", Vector3.new(WIDTH, 1.24, 0.66), 0, HEIGHT - 0.62, DEPTH / 2 - 0.33)
for _, x in { -WIDTH / 2 + 0.33, WIDTH / 2 - 0.33 } do
	trim("Cornice", Vector3.new(0.66, 1.24, DEPTH), x, HEIGHT - 0.62, 0)
end
local function dado(size: Vector3, x: number, z: number)
	part(shell, "Dado", size, x, 1.75, z, PANEL_GREEN, Enum.Material.Marble).Reflectance = 0.05
	local rail = size + Vector3.new(0.2, 0, 0.2)
	trim("DadoRail", Vector3.new(rail.X, 0.25, rail.Z), x, 3.6, z)
end
dado(Vector3.new(WIDTH, 3.5, 0.25), 0, -DEPTH / 2 + 0.125)
dado(Vector3.new(WIDTH, 3.5, 0.25), 0, DEPTH / 2 - 0.125)
for _, x in { -WIDTH / 2 + 0.125, WIDTH / 2 - 0.125 } do
	for _, run in { { -DEPTH / 2, DOOR_Z0 }, { DOOR_Z1, DEPTH / 2 } } do
		dado(Vector3.new(0.25, 3.5, run[2] - run[1]), x, (run[1] + run[2]) / 2)
	end
end

-- Gold frames round the two doorways
for _, side in { -1, 1 } do
	local x = side * (WIDTH / 2 - 0.3)
	for _, z in { DOOR_Z0 + 0.4, DOOR_Z1 - 0.4 } do
		trim("DoorPost", Vector3.new(0.6, DOOR_HEIGHT, 0.8), x, DOOR_HEIGHT / 2, z)
	end
	trim("DoorLintel", Vector3.new(0.6, 0.8, DOOR_Z1 - DOOR_Z0), x, DOOR_HEIGHT + 0.4, (DOOR_Z0 + DOOR_Z1) / 2)
end

-- Coffered ceiling: cream beams with a gold edge, between the light panels
for _, x in { -WIDTH / 2, -24, 0, 24, WIDTH / 2 } do
	part(shell, "CofferBeam", Vector3.new(1.4, 1.2, DEPTH), x, HEIGHT - 0.6, 0, PLASTER)
	trim("CofferEdge", Vector3.new(1.7, 0.2, DEPTH), x, HEIGHT - 1.3, 0)
end
for _, z in { -DEPTH / 2, -12, 12, DEPTH / 2 } do
	part(shell, "CofferBeam", Vector3.new(WIDTH, 1.2, 1.4), 0, HEIGHT - 0.6, z, PLASTER)
	trim("CofferEdge", Vector3.new(WIDTH, 0.2, 1.7), 0, HEIGHT - 1.3, z)
end

-- Columns with a base and a gold capital, in two rows
local COLUMN_X = { -20, 20 }
local COLUMN_Z = { -27, -9, 9, 27 }
for _, x in COLUMN_X do
	for _, z in COLUMN_Z do
		if free(x, HEIGHT / 2, z, Vector3.new(4.2, HEIGHT - 1, 4.2)) then
			local column = folder("Column")
			column.Parent = decor
			local base =
				part(column, "Plinth", Vector3.new(3.8, 1.2, 3.8), x, 0.6, z, MARBLE_WHITE, Enum.Material.Marble)
			base.Reflectance = 0.08
			trim("Torus", Vector3.new(3.2, 0.4, 3.2), x, 1.4, z).Parent = column
			pillar(column, "Shaft", 2.4, HEIGHT - 4, x, HEIGHT / 2, z, MARBLE_WHITE, Enum.Material.Marble).Reflectance =
				0.08
			trim("Torus", Vector3.new(3.2, 0.4, 3.2), x, HEIGHT - 2.6, z).Parent = column
			part(column, "Capital", Vector3.new(4, 1.4, 4), x, HEIGHT - 1.7, z, GOLD, Enum.Material.Metal)
		end
	end
end

-- A red velvet runner from the doors to the vote board, with a gold edge, and the old spawn rug made to match
rug.Color, rug.Material = VELVET, Enum.Material.Fabric
local function runner(z0: number, z1: number)
	local length, z = math.abs(z1 - z0), (z0 + z1) / 2
	local carpet = part(decor, "Runner", Vector3.new(8, 0.08, length), 0, 0.04, z, VELVET, Enum.Material.Fabric)
	carpet.CanCollide = false
	for _, dx in { -4.15, 4.15 } do
		local edge = part(decor, "RunnerEdge", Vector3.new(0.3, 0.12, length), dx, 0.06, z, GOLD, Enum.Material.Metal)
		edge.CanCollide = false
	end
end
runner(DEPTH / 2 - 2, 14)
runner(2, -DEPTH / 2 + 8)

-- Brass posts and velvet rope along the runner
local function post(x: number, z: number)
	pillar(decor, "StanchionBase", 1.2, 0.3, x, 0.15, z, GOLD, Enum.Material.Metal)
	pillar(decor, "StanchionPost", 0.35, 3, x, 1.8, z, GOLD, Enum.Material.Metal)
	local top = part(decor, "StanchionTop", Vector3.one * 0.6, x, 3.4, z, GOLD, Enum.Material.Metal)
	top.Shape = Enum.PartType.Ball
end
for _, run in { { DEPTH / 2 - 4, 16 }, { 0, -DEPTH / 2 + 10 } } do
	for _, dx in { -5.5, 5.5 } do
		local posts = {}
		for z = run[1], run[2], if run[1] > run[2] then -6 else 6 do
			table.insert(posts, z)
		end
		for i, z in posts do
			post(dx, z)
			if posts[i + 1] then
				local length = math.abs(posts[i + 1] - z)
				local middle = (z + posts[i + 1]) / 2
				local rope =
					part(decor, "Rope", Vector3.new(length, 0.18, 0.18), dx, 2.9, middle, VELVET, Enum.Material.Fabric)
				rope.Shape = Enum.PartType.Cylinder
				rope.CFrame = ORIGIN * CFrame.new(dx, FLOOR + 2.9, middle) * CFrame.Angles(0, math.pi / 2, 0)
				rope.CanCollide = false
			end
		end
	end
end

-- Chandeliers on the centre line and over each side aisle
local function chandelier(x: number, z: number)
	local group = folder("Chandelier")
	group.Parent = decor
	local top = HEIGHT - 1.2
	local y = top - 5
	part(group, "Chain", Vector3.new(0.25, 5, 0.25), x, top - 2.5, z, GOLD, Enum.Material.Metal)
	pillar(group, "RingLarge", 5.6, 0.4, x, y, z, GOLD, Enum.Material.Metal)
	pillar(group, "RingSmall", 3.2, 0.4, x, y + 1.6, z, GOLD, Enum.Material.Metal)
	part(group, "Spine", Vector3.new(0.4, 1.8, 0.4), x, y + 0.8, z, GOLD, Enum.Material.Metal)
	for i = 0, 7 do
		local angle = i * math.pi / 4
		local dx, dz = math.cos(angle) * 2.8, math.sin(angle) * 2.8
		part(group, "Candle", Vector3.new(0.3, 0.8, 0.3), x + dx, y + 0.6, z + dz, CREAM)
		local flame = part(
			group,
			"Flame",
			Vector3.one * 0.5,
			x + dx,
			y + 1.25,
			z + dz,
			Color3.fromRGB(255, 226, 160),
			Enum.Material.Neon
		)
		flame.Shape = Enum.PartType.Ball
	end
	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromRGB(255, 226, 170)
	lamp.Brightness = 0.8
	lamp.Range = 36
	lamp.Shadows = false
	lamp.Parent = group:FindFirstChild("RingSmall")
end
for _, spot in { { 0, -27 }, { 0, 24 }, { -32, 0 }, { 32, 0 } } do
	chandelier(spot[1], spot[2])
end

-- Wall sconces and big framed paintings, only where the wall is clear
local function sconce(x: number, z: number, facing: number, side: boolean)
	local depth = 0.5
	local size = if side then Vector3.new(depth, 1.4, 0.7) else Vector3.new(0.7, 1.4, depth)
	if not free(x, 8, z, size + Vector3.new(0.4, 0.4, 0.4)) then
		return
	end
	local group = folder("Sconce")
	group.Parent = decor
	local wallX, wallZ = if side then x - facing * 0.1 else x, if side then z else z - facing * 0.1
	part(group, "Bracket", size, wallX, 8, wallZ, GOLD, Enum.Material.Metal)
	local flameX, flameZ = if side then x + facing * 0.5 else x, if side then z else z + facing * 0.5
	local flame = part(
		group,
		"Flame",
		Vector3.new(0.5, 0.9, 0.5),
		flameX,
		8.9,
		flameZ,
		Color3.fromRGB(255, 214, 140),
		Enum.Material.Neon
	)
	flame.Shape = Enum.PartType.Ball
end
for _, x in { -14, 14, -30, 30 } do
	sconce(x, -DEPTH / 2 + 0.6, 1, false)
	sconce(x, DEPTH / 2 - 0.6, -1, false)
end
for _, z in { -32, 32 } do
	sconce(-WIDTH / 2 + 0.6, z, 1, true)
	sconce(WIDTH / 2 - 0.6, z, -1, true)
end

local PAINTINGS = {
	{ Color3.fromRGB(246, 196, 120), Color3.fromRGB(70, 96, 140), Color3.fromRGB(44, 62, 50) }, -- a sunset over hills
	{ Color3.fromRGB(150, 190, 220), Color3.fromRGB(232, 232, 236), Color3.fromRGB(60, 90, 70) }, -- a bright day
	{ Color3.fromRGB(40, 40, 90), Color3.fromRGB(220, 180, 90), Color3.fromRGB(20, 20, 40) }, -- a night scene
	{ Color3.fromRGB(190, 90, 70), Color3.fromRGB(244, 214, 160), Color3.fromRGB(90, 50, 50) }, -- a warm evening
}
local function painting(x: number, z: number, facing: number, kind: { Color3 })
	local width, height = 7, 5
	local size = Vector3.new(width + 1, height + 1, 0.8)
	if not free(x, 12, z + facing * 0.4, size) then
		return
	end
	local group = folder("Painting")
	group.Parent = decor
	part(group, "Frame", Vector3.new(width + 1, height + 1, 0.4), x, 12, z, GOLD, Enum.Material.Metal)
	local canvas = part(group, "Canvas", Vector3.new(width, height, 0.2), x, 12, z + facing * 0.25, kind[3])
	local gui = surface(canvas, if facing > 0 then Enum.NormalId.Back else Enum.NormalId.Front)
	gui.LightInfluence = 0.2
	local sky = Instance.new("Frame")
	sky.Size = UDim2.fromScale(1, 0.65)
	sky.BorderSizePixel = 0
	sky.BackgroundColor3 = Color3.new(1, 1, 1)
	sky.Parent = gui
	Instance.new("UIGradient", sky).Color = ColorSequence.new(kind[2], kind[1])
	local sun = Instance.new("Frame")
	sun.Position, sun.Size = UDim2.fromScale(0.62, 0.3), UDim2.fromScale(0.14, 0.2)
	sun.AnchorPoint = Vector2.new(0, 0.5)
	sun.BorderSizePixel = 0
	sun.BackgroundColor3 = Color3.fromRGB(255, 240, 200)
	sun.Parent = gui
	Instance.new("UICorner", sun).CornerRadius = UDim.new(0.5, 0)
	local hills = Instance.new("Frame")
	hills.Position, hills.Size = UDim2.fromScale(0, 0.62), UDim2.fromScale(1, 0.38)
	hills.BorderSizePixel = 0
	hills.BackgroundColor3 = kind[3]
	hills.Parent = gui
end
local index = 0
-- The south wall carries the gift shop sign and the how-to-play sign (x -22, 14 wide), so its paintings hang further out.
for _, wall in
	{
		{ -DEPTH / 2 + 0.5, 1, { -30, 30, -14, 14 } },
		{ DEPTH / 2 - 0.5, -1, { -40, 40 } },
	}
do
	for _, x in wall[3] do
		index += 1
		painting(x, wall[1], wall[2], PAINTINGS[(index - 1) % #PAINTINGS + 1])
	end
end
