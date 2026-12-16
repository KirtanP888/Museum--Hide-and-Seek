--!strict
-- What each flashlight looks like. GuardGear builds the stock torch from Body, FlashlightService dresses a guard's clone
-- in their equipped skin, and the shop draws the same parts (Previews). Looks only: the beam's range, angle and catch
-- rules are FlashlightService's and no skin touches them.
-- Offsets are from the middle of the handle, with the beam leaving along -Z.

local FlashlightSkin = {}

export type Piece = { size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType? }
type Role = "shell" | "trim" | "wrap" | "accent" | "lens"
type Paint = { color: Color3, material: Enum.Material }
type Skin = {
	paint: { [Role]: Paint },
	extras: (pieces: { Piece }) -> (),
	glow: Color3, -- a small light at the lens
	spark: Color3, -- motes drifting off the lens
	cone: Color3, -- the far end of the faint beam cone, shaded from the beam's own tint
}

local METAL = Enum.Material.Metal
local MATTE = Enum.Material.SmoothPlastic
local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local WOOD = Enum.Material.Wood
local FABRIC = Enum.Material.Fabric
local rgb = Color3.fromRGB
local v = Vector3.new

local function paint(color: Color3, material: Enum.Material): Paint
	return { color = color, material = material }
end

local STOCK: { [Role]: Paint } = {
	shell = paint(rgb(35, 48, 65), METAL),
	trim = paint(rgb(104, 132, 155), METAL),
	wrap = paint(rgb(15, 22, 34), METAL),
	accent = paint(rgb(255, 163, 47), METAL),
	lens = paint(rgb(213, 253, 255), NEON),
}

local function body(name: string, z: number, width: number, diameter: number, role: Role)
	return { name = name, z = z, width = width, diameter = diameter, role = role }
end

-- The bands round the handle, tail to lens. The handle shows between the grips.
FlashlightSkin.Body = {
	body("Tail", 0.68, 0.16, 0.6, "shell"),
	body("Seal", 0.58, 0.06, 0.61, "accent"),
	body("Grip", 0.43, 0.065, 0.57, "wrap"),
	body("Grip", 0.25, 0.065, 0.57, "wrap"),
	body("Grip", 0.07, 0.065, 0.57, "wrap"),
	body("Grip", -0.11, 0.065, 0.57, "wrap"),
	body("Collar", -0.46, 0.27, 0.62, "shell"),
	body("Rim", -0.61, 0.09, 0.71, "trim"),
	body("Head", -0.84, 0.38, 0.84, "shell"),
	body("Stripe", -0.76, 0.11, 0.86, "accent"),
	body("Bezel", -1.04, 0.12, 0.93, "trim"),
	body("Gasket", -1.11, 0.04, 0.81, "wrap"),
	body("Lens", -1.14, 0.04, 0.69, "lens"),
}

local function add(pieces: { Piece }, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material)
	table.insert(pieces, { size = size, offset = offset, color = color, material = material })
end

-- A cylinder lying along the torch.
local function band(
	pieces: { Piece },
	at: Vector3,
	width: number,
	diameter: number,
	color: Color3,
	material: Enum.Material
)
	table.insert(pieces, {
		size = v(width, diameter, diameter),
		offset = CFrame.new(at) * CFrame.Angles(0, math.pi / 2, 0),
		color = color,
		material = material,
		shape = Enum.PartType.Cylinder,
	})
end

local function ball(pieces: { Piece }, at: Vector3, diameter: number, color: Color3, material: Enum.Material)
	table.insert(pieces, {
		size = Vector3.one * diameter,
		offset = CFrame.new(at),
		color = color,
		material = material,
		shape = Enum.PartType.Ball,
	})
end

-- The same block repeated round the torch. Each is `radius` out from the axis; `turn` (radians) starts the ring.
local function ring(
	pieces: { Piece },
	count: number,
	radius: number,
	z: number,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	turn: number?
)
	for i = 1, count do
		local around = CFrame.Angles(0, 0, (turn or 0) + i * 2 * math.pi / count)
		add(pieces, size, around * CFrame.new(0, radius, z), color, material)
	end
end

local brass, copper = rgb(196, 152, 72), rgb(168, 98, 58)
local violet, plum = rgb(176, 120, 255), rgb(46, 30, 78)
local olive, forest, nightGreen = rgb(62, 78, 46), rgb(20, 54, 36), rgb(120, 255, 160)
local sunGold, ember = rgb(232, 186, 78), rgb(255, 128, 40)
local navy, teal, dusk = rgb(24, 46, 76), rgb(96, 235, 214), rgb(164, 108, 255)
local regal, ruby, rose = rgb(236, 196, 84), rgb(204, 24, 66), rgb(255, 120, 160)
local crimson, moonRed = rgb(235, 50, 60), rgb(70, 12, 20)
local ice, frost = rgb(170, 235, 255), rgb(60, 110, 160)
local nova, novaGold = rgb(255, 246, 214), rgb(255, 196, 80)

local SKINS: { [string]: Skin } = {
	-- A lamp from a night watchman: brass, a wooden grip and a wire guard over the glass
	BrassVintage = {
		paint = {
			shell = paint(brass, METAL),
			trim = paint(copper, METAL),
			wrap = paint(rgb(104, 62, 34), WOOD),
			accent = paint(copper, METAL),
		},
		extras = function(pieces)
			ring(pieces, 4, 0.49, -1.0, v(0.05, 0.05, 0.6), brass, METAL, math.pi / 4)
			add(pieces, v(0.98, 0.04, 0.04), CFrame.new(0, 0, -1.29), brass, METAL)
			add(pieces, v(0.04, 0.98, 0.04), CFrame.new(0, 0, -1.29), brass, METAL)
			ring(pieces, 8, 0.31, -0.46, Vector3.one * 0.07, copper, METAL)
			band(pieces, v(0, 0, 0.82), 0.12, 0.36, brass, METAL)
		end,
		glow = rgb(255, 196, 110),
		spark = rgb(255, 214, 150),
		cone = rgb(255, 160, 70),
	},
	-- A lab lamp: two ultraviolet tubes along the body and four emitters round the lens
	UVViolet = {
		paint = {
			shell = paint(plum, MATTE),
			trim = paint(rgb(98, 72, 150), METAL),
			wrap = paint(rgb(22, 14, 40), FABRIC),
			accent = paint(violet, NEON),
		},
		extras = function(pieces)
			for _, side in { -1, 1 } do
				band(pieces, v(0.4 * side, 0, 0.05), 0.9, 0.12, violet, NEON)
				for _, z in { -0.44, 0.54 } do
					add(pieces, v(0.2, 0.18, 0.1), CFrame.new(0.36 * side, 0, z), plum, METAL)
				end
			end
			ring(pieces, 4, 0.44, -1.22, v(0.08, 0.1, 0.24), violet, NEON, math.pi / 4)
		end,
		glow = violet,
		spark = rgb(200, 160, 255),
		cone = rgb(100, 40, 230),
	},
	-- Field kit: matte olive, a sight on top and a battery pack on the side
	EmeraldNightVision = {
		paint = {
			shell = paint(forest, MATTE),
			trim = paint(olive, MATTE),
			wrap = paint(rgb(14, 24, 16), FABRIC),
			accent = paint(nightGreen, NEON),
		},
		extras = function(pieces)
			for _, z in { -0.55, 0.05 } do
				add(pieces, v(0.14, 0.2, 0.1), CFrame.new(0, 0.38, z), olive, METAL)
			end
			band(pieces, v(0, 0.55, -0.25), 0.82, 0.26, forest, METAL)
			band(pieces, v(0, 0.55, -0.68), 0.08, 0.32, olive, METAL)
			band(pieces, v(0, 0.55, -0.73), 0.03, 0.23, nightGreen, NEON)
			band(pieces, v(0, 0.55, 0.19), 0.08, 0.3, rgb(14, 24, 16), FABRIC)
			add(pieces, v(0.18, 0.3, 0.55), CFrame.new(-0.38, 0, 0.2), olive, MATTE)
			add(pieces, v(0.03, 0.08, 0.08), CFrame.new(-0.48, 0.05, 0.05), nightGreen, NEON)
		end,
		glow = nightGreen,
		spark = nightGreen,
		cone = rgb(30, 200, 110),
	},
	-- A sunburst round the head and a little sun in the tail
	SolarGold = {
		paint = {
			shell = paint(sunGold, METAL),
			trim = paint(rgb(255, 224, 140), METAL),
			wrap = paint(rgb(120, 78, 30), METAL),
			accent = paint(ember, NEON),
		},
		extras = function(pieces)
			ring(pieces, 8, 0.58, -0.98, v(0.1, 0.3, 0.1), sunGold, METAL)
			ring(pieces, 8, 0.52, -0.98, v(0.07, 0.16, 0.07), ember, NEON, math.pi / 8)
			ball(pieces, v(0, 0, 0.8), 0.24, rgb(255, 176, 56), NEON)
			ring(pieces, 6, 0.18, 0.77, v(0.05, 0.1, 0.05), sunGold, METAL)
		end,
		glow = rgb(255, 190, 70),
		spark = rgb(255, 210, 96),
		cone = ember,
	},
	-- Northern lights: glass fins and a crystal tail, teal turning to violet
	AuroraBeam = {
		paint = {
			shell = paint(navy, METAL),
			trim = paint(rgb(70, 130, 170), METAL),
			wrap = paint(rgb(14, 24, 44), METAL),
			accent = paint(teal, NEON),
		},
		extras = function(pieces)
			for i, color in { teal, dusk, rgb(120, 180, 255) } do
				local around = CFrame.Angles(0, 0, i * 2 * math.pi / 3)
				add(pieces, v(0.03, 0.16, 0.42), around * CFrame.new(0, 0.36, 0.3), color, GLASS)
			end
			band(pieces, v(0, 0, -0.29), 0.06, 0.66, dusk, NEON)
			band(pieces, v(0, 0, -0.63), 0.05, 0.76, dusk, NEON)
			for i, color in { teal, dusk } do
				local turn = CFrame.Angles(math.pi / 4, i * math.pi / 4, math.pi / 4)
				add(pieces, Vector3.one * (0.24 - i * 0.05), CFrame.new(0, 0, 0.72 + i * 0.09) * turn, color, GLASS)
			end
		end,
		glow = teal,
		spark = rgb(150, 220, 255),
		cone = dusk,
	},
	-- A red moon in the tail and spikes round the lens
	BloodMoon = {
		paint = {
			shell = paint(moonRed, METAL),
			trim = paint(rgb(120, 30, 40), METAL),
			wrap = paint(rgb(20, 6, 10), FABRIC),
			accent = paint(crimson, NEON),
		},
		extras = function(pieces)
			ring(pieces, 6, 0.5, -1.0, v(0.08, 0.24, 0.08), crimson, NEON, math.pi / 6)
			ring(pieces, 6, 0.44, -1.2, v(0.1, 0.1, 0.22), moonRed, METAL)
			ball(pieces, v(0, 0, 0.86), 0.3, crimson, GLASS)
			band(pieces, v(0, 0, 0.78), 0.06, 0.4, moonRed, METAL)
		end,
		glow = crimson,
		spark = rgb(255, 120, 120),
		cone = rgb(200, 20, 40),
	},
	-- Frost: glass shards round the head and an ice crystal tail
	CryoBeam = {
		paint = {
			shell = paint(frost, METAL),
			trim = paint(ice, METAL),
			wrap = paint(rgb(20, 40, 64), METAL),
			accent = paint(ice, NEON),
		},
		extras = function(pieces)
			ring(pieces, 8, 0.52, -0.98, v(0.1, 0.34, 0.1), ice, GLASS)
			ring(pieces, 8, 0.46, -1.2, v(0.07, 0.2, 0.18), rgb(230, 250, 255), GLASS, math.pi / 8)
			for i, size in { 0.3, 0.2 } do
				local turn = CFrame.Angles(math.pi / 4, i * math.pi / 4, math.pi / 4)
				add(pieces, Vector3.one * size, CFrame.new(0, 0, 0.72 + i * 0.1) * turn, ice, GLASS)
			end
		end,
		glow = ice,
		spark = rgb(220, 248, 255),
		cone = rgb(90, 170, 255),
	},
	-- A star: a ring of rays round the head, a burning core in the tail
	Supernova = {
		paint = {
			shell = paint(nova, METAL),
			trim = paint(novaGold, METAL),
			wrap = paint(rgb(120, 80, 30), METAL),
			accent = paint(novaGold, NEON),
		},
		extras = function(pieces)
			ring(pieces, 12, 0.6, -0.98, v(0.08, 0.34, 0.08), novaGold, NEON)
			ring(pieces, 12, 0.52, -0.98, v(0.06, 0.18, 0.06), nova, NEON, math.pi / 12)
			ball(pieces, v(0, 0, 0.84), 0.34, nova, NEON)
			ring(pieces, 8, 0.28, 0.84, v(0.05, 0.22, 0.05), novaGold, NEON)
		end,
		glow = nova,
		spark = novaGold,
		cone = rgb(255, 170, 60),
	},
	-- Fit for the treasury: a crown round the lens, rubies on the collar and one in the tail
	CrownJewel = {
		paint = {
			shell = paint(regal, METAL),
			trim = paint(rgb(255, 228, 150), METAL),
			wrap = paint(rgb(110, 20, 46), FABRIC),
			accent = paint(ruby, GLASS),
		},
		extras = function(pieces)
			ring(pieces, 6, 0.44, -1.22, v(0.16, 0.08, 0.24), regal, METAL)
			for i = 1, 6 do
				local around = CFrame.Angles(0, 0, i * math.pi / 3)
				ball(pieces, (around * CFrame.new(0, 0.45, -1.37)).Position, 0.12, ruby, GLASS)
				ball(pieces, (around * CFrame.new(0, 0.33, -0.46)).Position, 0.15, ruby, GLASS)
			end
			band(pieces, v(0, 0, 0.78), 0.08, 0.34, regal, METAL)
			ball(pieces, v(0, 0, 0.86), 0.26, ruby, GLASS)
		end,
		glow = rose,
		spark = rgb(255, 190, 210),
		cone = rgb(255, 190, 90),
	},
}

-- The colour and material of each role on this skin. Unknown ids and the standard torch keep the stock paint, and every
-- skin's lens shines in the beam's own tint.
function FlashlightSkin.Paint(id: string, tint: Color3): { [Role]: Paint }
	local skin = SKINS[id]
	if not skin then
		return STOCK
	end
	local result = table.clone(skin.paint)
	result.lens = paint(tint, NEON)
	return result
end

-- The parts a skin adds to the stock torch.
function FlashlightSkin.Pieces(id: string): { Piece }
	local pieces: { Piece } = {}
	local skin = SKINS[id]
	if skin then
		skin.extras(pieces)
	end
	return pieces
end

-- The far colour of the beam cone, or nil for a plain one.
function FlashlightSkin.ConeEnd(id: string): Color3?
	local skin = SKINS[id]
	return skin and skin.cone
end

-- One part of a skin, ready to be placed or welded. Like the stock details it weighs nothing and blocks nothing.
function FlashlightSkin.Part(piece: Piece): Part
	local part = Instance.new("Part")
	part.Name = "Trim"
	part.Shape = piece.shape or Enum.PartType.Block
	part.Size = piece.size
	part.Color = piece.color
	part.Material = piece.material
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	return part
end

-- Repaints a stock torch and adds the skin's parts, glow and motes.
function FlashlightSkin.Dress(handle: BasePart, id: string, tint: Color3)
	local skin = SKINS[id]
	if not skin then
		return
	end
	local look = FlashlightSkin.Paint(id, tint)
	for _, info in FlashlightSkin.Body do
		for _, part in handle:GetChildren() do
			if part:IsA("BasePart") and part.Name == info.name then
				part.Color = look[info.role].color
				part.Material = look[info.role].material
			end
		end
	end
	handle.Material = look.shell.material
	for _, piece in FlashlightSkin.Pieces(id) do
		local part = FlashlightSkin.Part(piece)
		part.CFrame = handle.CFrame * piece.offset
		local weld = Instance.new("Weld")
		weld.C0 = piece.offset
		weld.Part0 = handle
		weld.Part1 = part
		weld.Parent = part
		part.Parent = handle
	end

	local lens = handle:FindFirstChild("Lens") :: BasePart
	local light = Instance.new("PointLight")
	light.Color = skin.glow
	light.Range = 5
	light.Brightness = 0.7
	light.Shadows = false
	light.Parent = lens

	local motes = Instance.new("ParticleEmitter")
	motes.Color = ColorSequence.new(skin.spark, skin.cone)
	motes.LightEmission = 1
	motes.LightInfluence = 0
	motes.Size = NumberSequence.new(0.14, 0)
	motes.Lifetime = NumberRange.new(0.5, 0.9)
	motes.Speed = NumberRange.new(0.3, 0.8)
	motes.SpreadAngle = Vector2.new(180, 180)
	motes.Rate = 6
	motes.LockedToPart = true -- so a running guard does not trail them across their own view
	motes.Parent = lens
end

return FlashlightSkin
