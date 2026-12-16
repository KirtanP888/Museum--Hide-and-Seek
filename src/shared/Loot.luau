--!strict
-- Everything thieves can steal, what carrying it costs them, and how a round's money quota is picked.
-- Pure data and maths (no instances), so the server can place loot with it and a test can run `Loot.plan` many times.
-- Small things can be worth more than big ones: light and valuable but few, or heavy and plentiful.

-- A part of a loot model, built in code. Offset is from the model's middle.
export type PartSpec = {
	Name: string,
	Size: Vector3,
	Offset: Vector3,
	Color: Color3,
	Material: Enum.Material,
	Shape: Enum.PartType?,
}
-- Template names a model in ServerStorage.Artifacts; otherwise the model is built from Parts.
export type Item = { Name: string, Value: number, Weight: number, Template: string?, Parts: { PartSpec }? }
export type Plan = { Items: { Item }, Quota: number, Placed: number, Carryable: number, SpecialIndex: number? }

local GOLD = Color3.fromRGB(212, 160, 52)
local BONE = Color3.fromRGB(226, 216, 190)
local BRONZE = Color3.fromRGB(150, 98, 52)
local VELVET = Color3.fromRGB(92, 24, 44)
local DIAMOND = Color3.fromRGB(176, 214, 236)
local EMERALD = Color3.fromRGB(34, 170, 106)
local SAPPHIRE = Color3.fromRGB(44, 92, 220)

local function part(
	name: string,
	size: Vector3,
	offset: Vector3,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
)
	return { Name = name, Size = size, Offset = offset, Color = color, Material = material, Shape = shape }
end

-- Jewelry is built bead by bead on a velvet cushion.
local function bead(size: number, x: number, y: number, z: number, color: Color3, material: Enum.Material)
	return part("Bead", Vector3.one * size, Vector3.new(x, y, z), color, material, Enum.PartType.Ball)
end

local function cushion()
	return part("Cushion", Vector3.new(1.8, 0.25, 1.8), Vector3.new(0, -0.5, 0), VELVET, Enum.Material.Fabric)
end

local function necklace(): { PartSpec }
	local parts = { cushion() }
	for i = 0, 15 do -- a loop of gold beads lying on the cushion
		local turn = i / 16 * 2 * math.pi
		table.insert(parts, bead(0.24, math.sin(turn) * 0.65, -0.27, math.cos(turn) * 0.65, GOLD, Enum.Material.Metal))
	end
	table.insert(parts, bead(0.55, 0, -0.18, -0.62, EMERALD, Enum.Material.Neon))
	return parts
end

local function ring(): { PartSpec }
	local parts = { cushion() }
	for i = 0, 15 do -- a band of gold beads standing up out of the cushion
		local turn = i / 16 * 2 * math.pi
		table.insert(parts, bead(0.22, math.sin(turn) * 0.45, math.cos(turn) * 0.45, 0, GOLD, Enum.Material.Metal))
	end
	table.insert(parts, bead(0.45, 0, 0.62, 0, SAPPHIRE, Enum.Material.Neon))
	return parts
end

local function tiara(): { PartSpec }
	local parts = { cushion() }
	for i = -4, 4 do -- an arc with taller points towards the middle, a diamond on each other one
		local turn = i / 4 * math.rad(75)
		local x, z = math.sin(turn) * 0.75, 0.35 - math.cos(turn) * 0.75
		local height = 0.3 + (4 - math.abs(i)) * 0.13
		table.insert(
			parts,
			part(
				"Point",
				Vector3.new(0.18, height, 0.18),
				Vector3.new(x, height / 2 - 0.37, z),
				GOLD,
				Enum.Material.Metal
			)
		)
		if i % 2 == 0 then
			table.insert(parts, bead(0.3, x, height - 0.29, z, DIAMOND, Enum.Material.Neon))
		end
		table.insert(parts, bead(0.26, x, -0.3, z, GOLD, Enum.Material.Metal))
	end
	return parts
end

-- The special piece sits on a velvet cushion, with a ring of gold points around a luminous stone.
local function midnightCrown(): { PartSpec }
	local parts = { cushion() }
	local ice = Color3.fromRGB(72, 243, 255)
	table.insert(parts, bead(1.12, 0, 0.18, 0, ice, Enum.Material.Neon))
	for i = 0, 11 do
		local angle = i * math.pi / 6
		local x, z = math.sin(angle) * 0.72, math.cos(angle) * 0.72
		local h = if i % 2 == 0 then 0.9 else 0.48
		local size = Vector3.new(0.24, h, 0.24)
		table.insert(parts, part("Point", size, Vector3.new(x, h / 2 - 0.37, z), GOLD, Enum.Material.Metal))
		table.insert(parts, bead(0.25, x, h - 0.32, z, ice, Enum.Material.Neon))
		table.insert(parts, bead(0.4, x, -0.2, z, GOLD, Enum.Material.Metal))
	end
	return parts
end

-- The pieces only the upper floor holds.
local function starSapphire(): { PartSpec }
	local parts = { cushion(), bead(0.85, 0, 0.05, 0, SAPPHIRE, Enum.Material.Neon) }
	for i = 0, 9 do
		local turn = i / 10 * 2 * math.pi
		table.insert(parts, bead(0.24, math.sin(turn) * 0.6, -0.27, math.cos(turn) * 0.6, GOLD, Enum.Material.Metal))
	end
	return parts
end

local function imperialEgg(): { PartSpec }
	local red = Color3.fromRGB(170, 24, 52)
	local parts = {
		cushion(),
		bead(1.05, 0, 0.18, 0, red, Enum.Material.Glass),
		bead(0.75, 0, 0.62, 0, red, Enum.Material.Glass),
		bead(0.22, 0, 1.06, 0, DIAMOND, Enum.Material.Neon),
		bead(0.5, 0, -0.34, 0, GOLD, Enum.Material.Metal),
	}
	for i = 0, 11 do -- a gold band round its middle
		local turn = i / 12 * 2 * math.pi
		table.insert(parts, bead(0.17, math.sin(turn) * 0.52, 0.18, math.cos(turn) * 0.52, GOLD, Enum.Material.Metal))
	end
	return parts
end

local function sunMask(): { PartSpec }
	local parts = {
		cushion(),
		part("Face", Vector3.new(1, 1.2, 0.3), Vector3.new(0, 0.35, 0), GOLD, Enum.Material.Metal),
		bead(0.24, -0.22, 0.52, -0.16, EMERALD, Enum.Material.Neon),
		bead(0.24, 0.22, 0.52, -0.16, EMERALD, Enum.Material.Neon),
	}
	for i = 0, 11 do -- rays
		local turn = i / 12 * 2 * math.pi
		local x, y = math.sin(turn) * 0.85, 0.35 + math.cos(turn) * 0.85
		if y > -0.3 then
			table.insert(parts, bead(0.3, x, y, 0.05, Color3.fromRGB(255, 190, 70), Enum.Material.Neon))
		end
	end
	return parts
end

local Loot = {}

-- Carrying ----------------------------------------------------------------------
Loot.MAX_CARRY = 10 -- total weight one thief can carry
Loot.SPRINT_LIMIT = 6 -- no sprinting above this weight
Loot.SLOW_PER_WEIGHT = 0.035 -- walk speed lost per unit of weight (a full load walks at 65%)
Loot.BULK_PER_WEIGHT = 5 -- blend score a posed thief can reach is 100 minus this per unit of weight
Loot.BEAM_WIDEN_PER_WEIGHT = 1.5 -- degrees a flashlight beam reaches further around a loaded thief, per unit of weight

-- Quota -------------------------------------------------------------------------
Loot.LOOT_BASE, Loot.LOOT_PER_THIEF = 6, 2 -- pieces placed per round (as many as there are spaced spots for)
Loot.QUOTA_BASE, Loot.QUOTA_PER_THIEF = 1000, 2000 -- money wanted: a lone thief 3,000, two 5,000, four 9,000
Loot.QUOTA_OF_PLACED = 0.65 -- the quota is never more than this share of the money placed
Loot.TRIPS_PER_THIEF = 2 -- full loads each thief is expected to manage in a round; the quota fits in them
Loot.ROUND_TO = 50
-- One room counts for at most this share of the quota (T182), so a thief cannot go to one room, fill a bag and leave: the
-- room's loot and its props together are worth more than that, but the rest is left in the bag. The Midnight Crown is exempt.
Loot.ROOM_SHARE = 0.75

local SPECIAL_ONE_IN = 10

-- Called once per round by MuseumSetup. Studio overrides never come from a client.
function Loot.rollSpecial(rng: Random): boolean
	return rng:NextInteger(1, SPECIAL_ONE_IN) == 1
end

Loot.Items = {
	{
		Name = "Blue Diamond",
		Value = 1500,
		Weight = 1,
		Parts = {
			part(
				"Stone",
				Vector3.new(0.7, 0.7, 0.7),
				Vector3.new(0, 0.1, 0),
				Color3.fromRGB(110, 180, 255),
				Enum.Material.Glass
			),
			part("Setting", Vector3.new(0.9, 0.2, 0.9), Vector3.new(0, -0.35, 0), GOLD, Enum.Material.Metal),
		},
	},
	{
		Name = "Ancient Scroll",
		Value = 500,
		Weight = 1,
		Parts = {
			part(
				"Roll",
				Vector3.new(1.4, 0.4, 0.4),
				Vector3.zero,
				Color3.fromRGB(222, 200, 150),
				Enum.Material.Fabric,
				Enum.PartType.Cylinder
			),
			part(
				"Tie",
				Vector3.new(0.12, 0.45, 0.45),
				Vector3.zero,
				Color3.fromRGB(150, 40, 40),
				Enum.Material.Fabric,
				Enum.PartType.Cylinder
			),
		},
	},
	{
		Name = "Painted Mask",
		Value = 1000,
		Weight = 2,
		Parts = {
			part("Face", Vector3.new(1, 1.3, 0.25), Vector3.zero, Color3.fromRGB(40, 120, 130), Enum.Material.Wood),
			part("Brow", Vector3.new(1.1, 0.2, 0.3), Vector3.new(0, 0.3, 0), GOLD, Enum.Material.Metal),
		},
	},
	{
		Name = "Gold Coin Hoard",
		Value = 900,
		Weight = 2,
		Parts = {
			part("Pile", Vector3.new(0.5, 1.2, 1.2), Vector3.zero, GOLD, Enum.Material.Metal, Enum.PartType.Cylinder),
			part(
				"Top",
				Vector3.new(0.4, 0.8, 0.8),
				Vector3.new(0, 0.4, 0),
				GOLD,
				Enum.Material.Metal,
				Enum.PartType.Cylinder
			),
		},
	},
	{ Name = "Ruby Crown", Value = 1800, Weight = 3, Template = "Ruby Crown" },
	{ Name = "Sapphire Ring", Value = 1600, Weight = 1, Parts = ring() },
	{ Name = "Emerald Necklace", Value = 2000, Weight = 2, Parts = necklace() },
	{ Name = "Diamond Tiara", Value = 2200, Weight = 3, Parts = tiara() },
	{
		Name = "Statue's Gold Hand",
		Value = 1200,
		Weight = 3,
		Parts = {
			part("Palm", Vector3.new(0.7, 0.9, 0.3), Vector3.zero, GOLD, Enum.Material.Metal),
			part("Fingers", Vector3.new(0.7, 0.6, 0.25), Vector3.new(0, 0.7, 0), GOLD, Enum.Material.Metal),
			part("Thumb", Vector3.new(0.2, 0.45, 0.25), Vector3.new(0.45, 0.15, 0), GOLD, Enum.Material.Metal),
		},
	},
	{
		Name = "Bronze Helmet",
		Value = 800,
		Weight = 4,
		Parts = {
			part(
				"Dome",
				Vector3.new(1.3, 1.3, 1.3),
				Vector3.new(0, 0.1, 0),
				BRONZE,
				Enum.Material.Metal,
				Enum.PartType.Ball
			),
			part(
				"Rim",
				Vector3.new(0.15, 1.5, 1.5),
				Vector3.new(0, -0.35, 0),
				BRONZE,
				Enum.Material.Metal,
				Enum.PartType.Cylinder
			),
		},
	},
	{ Name = "Jade Vase", Value = 1400, Weight = 5, Template = "Jade Vase" },
	{
		Name = "Dinosaur Bone",
		Value = 600,
		Weight = 5,
		Parts = {
			part(
				"Shaft",
				Vector3.new(2.2, 0.45, 0.45),
				Vector3.zero,
				BONE,
				Enum.Material.Limestone,
				Enum.PartType.Cylinder
			),
			part(
				"KnobL",
				Vector3.new(0.75, 0.75, 0.75),
				Vector3.new(-1.1, 0, 0),
				BONE,
				Enum.Material.Limestone,
				Enum.PartType.Ball
			),
			part(
				"KnobR",
				Vector3.new(0.75, 0.75, 0.75),
				Vector3.new(1.1, 0, 0),
				BONE,
				Enum.Material.Limestone,
				Enum.PartType.Ball
			),
		},
	},
	{ Name = "Golden Idol", Value = 2500, Weight = 6, Template = "Golden Idol" },
} :: { Item }

local function named(name: string): Item
	for _, item in Loot.Items do
		if item.Name == name then
			return item
		end
	end
	error(`No loot called {name}`)
end

-- Upstairs stands hold the better pieces: the climb, and the way back down past the guards, pay for themselves.
-- No single piece is worth a lone thief's quota.
Loot.Upstairs = {
	named("Emerald Necklace"),
	named("Diamond Tiara"),
	named("Golden Idol"),
	{ Name = "Star Sapphire", Value = 2000, Weight = 2, Parts = starSapphire() },
	{ Name = "Imperial Egg", Value = 2250, Weight = 4, Parts = imperialEgg() },
} :: { Item }
-- Now and then an upstairs stand holds this instead: too heavy to sprint with.
Loot.RARE_ONE_IN = 8
Loot.Rare = { Name = "Sun King's Mask", Value = 2250, Weight = 7, Parts = sunMask() } :: Item

-- The most one room may add to the money escaped in a round with this quota.
function Loot.roomCap(quota: number): number
	return math.max(Loot.ROUND_TO, quota * Loot.ROOM_SHARE // Loot.ROUND_TO * Loot.ROUND_TO)
end

-- How much of `value` still counts when `already` has been counted from a room whose cap is `cap`.
function Loot.countedFromRoom(already: number, value: number, cap: number): number
	return math.clamp(cap - already, 0, value)
end

-- Most money that `thieves` thieves can carry out in their trips, packing the most valuable per unit of weight first.
-- A greedy packing, so a real round can always do at least this well.
function Loot.carryable(items: { Item }, thieves: number): number
	local sorted = table.clone(items)
	table.sort(sorted, function(a, b)
		return a.Value / a.Weight > b.Value / b.Weight
	end)
	local loads = {}
	for i = 1, math.max(thieves, 1) * Loot.TRIPS_PER_THIEF do
		loads[i] = 0
	end
	local total = 0
	for _, item in sorted do
		for i, load in loads do
			if load + item.Weight <= Loot.MAX_CARRY then
				loads[i] = load + item.Weight
				total += item.Value
				break
			end
		end
	end
	return total
end

local function sum(items: { Item }): number
	local total = 0
	for _, item in items do
		total += item.Value
	end
	return total
end

-- Picks `spotCount` pieces of loot and the quota for a round with `thieves` thieves. The quota is the smaller of what the
-- player count asks for, a share of the money placed, and what the thieves can carry out, so it can always be reached.
-- If the placed loot is worth too little for the player count, the cheapest ground-floor pieces are swapped for dearer
-- ones first. `upstairs[i]` is true where the i-th stand is on the upper floor. `Items[i]` belongs on the i-th stand.
function Loot.plan(spotCount: number, thieves: number, rng: Random, special: boolean?, upstairs: { boolean }?): Plan
	-- Reserve a stand before pricing the ordinary loot. Losing the crown must never strand the thieves.
	local ordinary = if special then spotCount - 1 else spotCount
	local index: number? = if special then rng:NextInteger(1, spotCount) else nil
	local items = {}
	local ground = {} -- which of `items` stand on the ground floor
	for i = 1, ordinary do
		local spot = if index and i >= index then i + 1 else i
		if upstairs and upstairs[spot] then
			items[i] = if rng:NextInteger(1, Loot.RARE_ONE_IN) == 1
				then Loot.Rare
				else Loot.Upstairs[rng:NextInteger(1, #Loot.Upstairs)]
		else
			items[i] = Loot.Items[rng:NextInteger(1, #Loot.Items)]
			table.insert(ground, i)
		end
	end
	local wanted = Loot.QUOTA_BASE + Loot.QUOTA_PER_THIEF * math.max(thieves, 1)
	local best = Loot.Items[1]
	for _, item in Loot.Items do
		if item.Value > best.Value then
			best = item
		end
	end
	while sum(items) * Loot.QUOTA_OF_PLACED < wanted do
		local cheapest: number? = nil
		for _, i in ground do
			if not cheapest or items[i].Value < items[cheapest].Value then
				cheapest = i
			end
		end
		if not cheapest or items[cheapest] == best then
			break -- every piece is already the best there is
		end
		local dearer = {}
		for _, item in Loot.Items do
			if item.Value > items[cheapest].Value then
				table.insert(dearer, item)
			end
		end
		items[cheapest] = dearer[rng:NextInteger(1, #dearer)]
	end
	local placed, carryable = sum(items), Loot.carryable(items, thieves)
	local quota = math.min(wanted, placed * Loot.QUOTA_OF_PLACED, carryable)
	quota = math.max(Loot.ROUND_TO, quota // Loot.ROUND_TO * Loot.ROUND_TO)
	if index then
		local crown = { Name = "Midnight Crown", Value = quota, Weight = 7, Parts = midnightCrown() }
		table.insert(items, index, crown)
		placed += quota
		carryable = Loot.carryable(items, thieves)
	end
	return { Items = items, Quota = quota, Placed = placed, Carryable = carryable, SpecialIndex = index }
end

-- What an ordinary museum piece is worth, by what it is: its kit piece ("Chair") or its exhibit name ("Specimen2").
-- A wall painting is a prize in its own right. Gems and other treasures are worth much more than furniture; anything
-- else goes by how heavy it is.
Loot.PAINTING_VALUE = 1000
Loot.FURNITURE_VALUE = 20
Loot.DECOR_VALUE = { 40, 60, 80, 100 } -- anything in neither list, of weight 1, 2, 3, 4
Loot.TREASURES = {
	Specimen = 400, -- gems
	Jaguar = 300,
	Stela = 250,
	SeaChest = 250,
	Astrolabe = 250,
	Skull = 200,
	Chest = 200,
	Globe = 200,
	Lion = 150,
	Cannon = 150,
	Microscope = 150,
	Modern = 150, -- modern art
}
Loot.FURNITURE =
	{ "Chair", "Bench", "Crate", "Plinth", "Barrel", "Churns", "Luggage", "Trunk", "Easel", "Samples", "Topiary" }

-- A kind without its number or variant: "Modern_Stack" is "Modern", "Specimen2" is "Specimen".
function Loot.propKind(name: string): string
	return (name:gsub("_.*$", ""):gsub("%d+$", ""))
end

function Loot.propValue(name: string, weight: number): number
	local kind = Loot.propKind(name)
	if kind == "Painting" then
		return Loot.PAINTING_VALUE
	elseif table.find(Loot.FURNITURE, kind) then
		return Loot.FURNITURE_VALUE
	end
	return Loot.TREASURES[kind] or Loot.DECOR_VALUE[weight]
end

-- What weight does to a thief: walk speed factor, whether they may sprint, and the best blend score they can reach.
function Loot.speedFactor(weight: number): number
	return 1 - Loot.SLOW_PER_WEIGHT * weight
end
function Loot.canSprint(weight: number): boolean
	return weight <= Loot.SPRINT_LIMIT
end
function Loot.blendCap(weight: number): number
	return 100 - Loot.BULK_PER_WEIGHT * weight
end

-- "$ 12,500"
function Loot.money(amount: number): string
	local digits = tostring(math.floor(amount))
	local formatted = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return "$ " .. formatted:gsub("^,", "")
end

return Loot
