--!strict
-- The small 3D picture beside each shop entry: a ViewportFrame holding a model built from parts here. Outfits show the
-- thief figure in the item's colour, flashlights their casing and beam, ghost flair its mist, and each pass and Gem
-- pack a simple object.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticCatalogue = require(ReplicatedStorage:WaitForChild("CosmeticCatalogue"))
local FlashlightSkin = require(ReplicatedStorage:WaitForChild("FlashlightSkin"))
local HatModel = require(ReplicatedStorage:WaitForChild("HatModel"))
local HeliModel = require(ReplicatedStorage:WaitForChild("HeliModel"))

local GOLD = Color3.fromRGB(212, 160, 52)
local RUBY = Color3.fromRGB(190, 40, 60)
local WOOD = Color3.fromRGB(108, 68, 40)
local SACK = Color3.fromRGB(156, 122, 78)
local GEM = Color3.fromRGB(70, 190, 255)
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder's axis is X: this stands it up
local FIELD_OF_VIEW = 30

local Previews = {}

local function add(
	model: Model,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.Parent = model
	return part
end

-- A cut gem standing on its point at (x, z): a short pyramid on top of a tall upside-down one, four corner wedges each.
local function gem(model: Model, x: number, y: number, z: number, width: number)
	local half = width / 2
	for _, side in { { width * 0.35, CFrame.identity }, { width * 0.65, CFrame.Angles(math.pi, 0, 0) } } do
		local height, flip = side[1] :: number, side[2] :: CFrame
		for quarter = 0, 3 do
			local wedge = Instance.new("CornerWedgePart")
			wedge.Size = Vector3.new(half, height, half)
			-- A corner wedge's point is above its (+X, -Z) corner, which this puts on the gem's axis
			wedge.CFrame = CFrame.new(x, y + width * 0.65, z)
				* flip
				* CFrame.Angles(0, quarter * math.pi / 2, 0)
				* CFrame.new(-half / 2, height / 2, half / 2)
			wedge.Color = GEM
			wedge.Material = Enum.Material.SmoothPlastic
			wedge.Anchored = true
			wedge.Parent = model
		end
	end
end

local function flashlight(model: Model, item: CosmeticCatalogue.Item)
	local turn = CFrame.Angles(0, -math.pi / 2, 0) -- the torch is built along -Z and shown pointing +X
	local look = FlashlightSkin.Paint(item.Id, item.Color)
	local function band(z: number, width: number, diameter: number, color: Color3, material: Enum.Material): Part
		local cf = turn * CFrame.new(0, 0, z) * CFrame.Angles(0, math.pi / 2, 0)
		return add(model, Vector3.new(width, diameter, diameter), cf, color, material, Enum.PartType.Cylinder)
	end
	add(model, Vector3.new(0.4, 0.4, 1.4), turn, item.Handle or item.Color, look.shell.material)
	for _, info in FlashlightSkin.Body do
		band(info.z, info.width, info.diameter, look[info.role].color, look[info.role].material)
	end
	for _, piece in FlashlightSkin.Pieces(item.Id) do
		local part = FlashlightSkin.Part(piece)
		part.CFrame = turn * piece.offset
		part.Anchored = true
		part.Parent = model
	end
	for i = 1, 2 do
		band(-1.2 - i * 0.3, 0.3, 0.7 + i * 0.25, item.Color, Enum.Material.Neon).Transparency = 0.5 + i * 0.18
	end
end

local function mist(model: Model, color: Color3)
	local puffs = {
		{ 0, 0, 0, 1.7 },
		{ -0.9, -0.3, 0.2, 1.1 },
		{ 0.95, -0.25, -0.1, 1.2 },
		{ 0.35, 0.85, 0.15, 1 },
		{ -0.5, 0.75, -0.3, 0.8 },
		{ 1.3, 0.7, 0.2, 0.45 },
		{ -1.35, 0.6, 0, 0.35 },
		{ 0.1, 1.55, 0, 0.3 },
	}
	for _, p in puffs do
		local puff =
			add(model, Vector3.one * p[4], CFrame.new(p[1], p[2], p[3]), color, Enum.Material.Neon, Enum.PartType.Ball)
		puff.Transparency = if p[4] > 0.6 then 0.55 else 0.15
	end
end

local function crown(model: Model)
	add(model, Vector3.new(2.2, 0.5, 2.2), CFrame.new(), GOLD, Enum.Material.Metal)
	for _, x in { -0.9, 0, 0.9 } do
		for _, z in { -0.9, 0.9 } do
			add(model, Vector3.new(0.3, 0.9, 0.3), CFrame.new(x, 0.65, z), GOLD, Enum.Material.Metal)
			add(model, Vector3.one * 0.4, CFrame.new(x, 1.25, z), RUBY, Enum.Material.Glass, Enum.PartType.Ball)
		end
	end
	add(model, Vector3.one * 0.5, CFrame.new(0, 0, -1.15), RUBY, Enum.Material.Glass, Enum.PartType.Ball)
end

local packs: { [string]: (Model) -> () } = {
	Small = function(model)
		gem(model, -0.7, 0, 0, 1.2)
		gem(model, 0.6, 0, -0.3, 1)
		gem(model, 0.1, 0, 0.8, 0.8)
	end,
	Medium = function(model)
		add(model, Vector3.one * 2, CFrame.new(0, 1, 0), SACK, Enum.Material.Fabric, Enum.PartType.Ball)
		add(
			model,
			Vector3.new(0.6, 0.8, 0.8),
			CFrame.new(0, 2.15, 0) * UPRIGHT,
			SACK,
			Enum.Material.Fabric,
			Enum.PartType.Cylinder
		)
		add(
			model,
			Vector3.new(0.15, 0.95, 0.95),
			CFrame.new(0, 2, 0) * UPRIGHT,
			RUBY,
			Enum.Material.Fabric,
			Enum.PartType.Cylinder
		)
		gem(model, 1.4, 0, -0.6, 1)
		gem(model, -1.3, 0, -0.8, 0.85)
		gem(model, 0.2, 0, -1.4, 0.7)
	end,
	Large = function(model)
		add(model, Vector3.new(3, 1.3, 1.8), CFrame.new(0, 0.65, 0), WOOD, Enum.Material.Wood)
		-- The lid stands open behind the gems
		add(
			model,
			Vector3.new(3, 1.5, 0.3),
			CFrame.new(0, 1.85, 1.15) * CFrame.Angles(math.rad(20), 0, 0),
			WOOD,
			Enum.Material.Wood
		)
		for _, x in { -1.1, 1.1 } do
			add(model, Vector3.new(0.25, 1.35, 1.85), CFrame.new(x, 0.65, 0), GOLD, Enum.Material.Metal)
		end
		for x = -2, 2 do
			gem(model, x * 0.55, 1.05 + (2 - math.abs(x)) * 0.18, 0, 0.75)
			gem(model, x * 0.45, 1.05, -0.45, 0.6)
		end
	end,
}

-- A frame showing `model`, seen from `from` (a direction) and filled by it.
local function frame(model: Model, from: Vector3): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.BackgroundColor3 = Color3.fromRGB(92, 104, 132) -- light enough for the black tuxedo
	view.BorderSizePixel = 0
	view.Ambient = Color3.fromRGB(150, 150, 160)
	view.LightColor = Color3.new(1, 1, 1)
	view.LightDirection = -from
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = FIELD_OF_VIEW
	local middle, size = model:GetBoundingBox()
	-- Far enough that the longest side fills most of the square
	local reach = math.max(size.X, size.Y, size.Z) * 0.62 / math.tan(math.rad(FIELD_OF_VIEW / 2))
	camera.CFrame = CFrame.lookAt(middle.Position + from.Unit * reach, middle.Position)
	camera.Parent = view
	view.CurrentCamera = camera
	model.Parent = view
	return view
end

local CHESTS = {
	Bronze = { body = WOOD, band = Color3.fromRGB(150, 98, 56) },
	Silver = { body = Color3.fromRGB(70, 74, 82), band = Color3.fromRGB(196, 200, 208) },
	Gold = { body = Color3.fromRGB(96, 30, 34), band = GOLD },
	Royal = { body = Color3.fromRGB(30, 40, 90), band = GOLD },
} :: { [string]: { body: Color3, band: Color3 } }

-- A banded museum crate with a lock plate, in the chest's own colours.
function Previews.Chest(id: string): ViewportFrame
	local look = CHESTS[id] or CHESTS.Bronze
	local model = Instance.new("Model")
	add(model, Vector3.new(3, 1.4, 2), CFrame.new(0, 0.7, 0), look.body, Enum.Material.Wood)
	add(model, Vector3.new(3.1, 0.55, 2.1), CFrame.new(0, 1.68, 0), look.body, Enum.Material.Wood)
	for _, x in { -1.1, 1.1 } do
		add(model, Vector3.new(0.3, 2, 2.16), CFrame.new(x, 0.98, 0), look.band, Enum.Material.Metal)
	end
	add(model, Vector3.new(0.55, 0.65, 0.12), CFrame.new(0, 1.3, -1.08), look.band, Enum.Material.Metal)
	add(model, Vector3.new(0.14, 0.26, 0.05), CFrame.new(0, 1.26, -1.15), Color3.fromRGB(30, 26, 20))
	if id == "Royal" then
		add(model, Vector3.one * 0.5, CFrame.new(0, 2.15, 0), RUBY, Enum.Material.Glass, Enum.PartType.Ball)
	end
	return frame(model, Vector3.new(0.5, 0.45, -1))
end

function Previews.Item(item: CosmeticCatalogue.Item): ViewportFrame
	if item.Category == "Hat" then
		local hat = Instance.new("Model")
		add(hat, Vector3.one * 1.2, CFrame.new(0, -0.6, 0), Color3.fromRGB(150, 154, 162))
		for _, piece in HatModel.Pieces(item.Shape or "None", item.Color) do
			local part = HatModel.Part(piece)
			part.CFrame = piece.offset
			part.Anchored = true
			part.Parent = hat
		end
		return frame(hat, Vector3.new(0.45, 0.35, -1))
	elseif item.Category == "Trail" then
		local ribbon = Instance.new("Model")
		local fade = item.Handle or item.Color
		for i = 0, 7 do
			local height = 1.5 - i * 0.14
			local piece = add(
				ribbon,
				Vector3.new(0.42, height, 0.1),
				CFrame.new(i * 0.42, math.sin(i * 0.8) * 0.4, 0),
				item.Color:Lerp(fade, i / 7)
			)
			piece.Transparency = if item.Default then 0.8 else i * 0.07
		end
		return frame(ribbon, Vector3.new(0, 0.1, 1))
	elseif item.Category == "Outfit" or item.Category == "Emote" then
		local figure = HeliModel.Figure(item.Color)
		figure.Pose(CFrame.new(), 0, 0, 0)
		return frame(figure.Model, Vector3.new(0.45, 0.2, -1))
	end
	local model = Instance.new("Model")
	if item.Category == "Flashlight" then
		flashlight(model, item)
		return frame(model, Vector3.new(0.75, 0.45, 1))
	end
	mist(model, item.Color)
	return frame(model, Vector3.new(0, 0.15, 1))
end

function Previews.Pass(key: string): ViewportFrame
	local model = Instance.new("Model")
	if key == "VIP" then
		crown(model)
	elseif key == "RoleGuarantee" then -- a brass torch and a sack: guard or thief
		add(
			model,
			Vector3.new(1.6, 0.5, 0.5),
			CFrame.new(-0.8, 0.9, 0),
			GOLD,
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
		add(model, Vector3.one * 1.4, CFrame.new(1, 0.6, 0), SACK, Enum.Material.Fabric, Enum.PartType.Ball)
	else -- 2x Gems: two big ones
		gem(model, -0.8, 0, 0, 1.5)
		gem(model, 0.8, 0, 0, 1.5)
	end
	return frame(model, Vector3.new(0.35, 0.5, -1))
end

function Previews.Pack(key: string): ViewportFrame
	local model = Instance.new("Model")
	local build = packs[key] or packs.Large -- the bigger packs are drawn like the Chest of Gems
	build(model)
	return frame(model, Vector3.new(0.35, 0.55, -1))
end

return Previews
