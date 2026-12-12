--!strict
-- Places parts and Blender pieces. Everything is in museum coordinates (MuseumPlan.Origin is the middle of the atrium floor).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local Palette = require(script.Parent.Palette) :: { [string]: { [string]: any } }

export type Theme = { [string]: any } -- Wall, Trim and Accent: a Color3, the name of a Palette material, or properties

local Kit = {}

local FILL_LIGHT_GAIN = 0.48
local SMALL_DECOR = 1.5 -- studs: a block with no side longer than this casts no shadow
local SPOTLIGHT_GAIN = 0.68 -- keep focused lighting on exhibits above the room fill

-- Gives a part a material from the palette. A room's theme can replace Wall, Trim and Accent.
function Kit.paint(part: BasePart, material: string, theme: Theme?)
	local chosen = theme and theme[material]
	if typeof(chosen) == "string" then
		material = chosen
	end
	local properties = if typeof(chosen) == "table"
		then chosen
		else Palette[material] or error(`No palette material {material}`)
	for property, value in properties do
		(part :: any)[property] = value
	end
	if typeof(chosen) == "Color3" then
		part.Color = chosen
	end
end

type Options = { [string]: any }

-- A plain block. options: any Part properties, plus Theme.
function Kit.block(parent: Instance, material: string, size: Vector3, cframe: CFrame, options: Options?): Part
	local part = Instance.new((options and options.Wedge and "WedgePart" or "Part") :: any) :: Part
	part.Name = material
	part.Anchored = true
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = MuseumPlan.Origin * cframe
	part.CanTouch = false -- nothing listens for the museum's parts being touched
	part.CastShadow = math.max(size.X, size.Y, size.Z) >= SMALL_DECOR -- small decor isn't worth a shadow
	Kit.paint(part, material, options and options.Theme)
	for key, value in options or {} do
		if key ~= "Theme" and key ~= "Wedge" then
			(part :: any)[key] = value
		end
	end
	part.Parent = parent
	return part
end

-- A block between two corners.
function Kit.span(parent: Instance, material: string, a: Vector3, b: Vector3, options: Options?): Part
	local low, high = a:Min(b), a:Max(b)
	return Kit.block(parent, material, high - low, CFrame.new((low + high) / 2), options)
end

-- Invisible and solid: the collision of stairs and railings.
function Kit.barrier(parent: Instance, size: Vector3, cframe: CFrame, seeThrough: boolean?): Part
	local part = Instance.new("Part")
	part.Name = "Collision"
	part.Anchored = true
	part.Transparency = 1
	part.CastShadow = false
	part.CanTouch = false
	part.Size = size
	part.CFrame = MuseumPlan.Origin * cframe
	if seeThrough then
		part.CollisionGroup = "SeeThrough"
	end
	part.Parent = parent
	return part
end

-- Copies a Blender piece. stretch scales it along its own axes. Returns its parts.
function Kit.put(parent: Instance, piece: string, cframe: CFrame, theme: Theme?, stretch: Vector3?): { BasePart }
	local template = ServerStorage.MuseumKit:FindFirstChild(piece)
	assert(template, `No piece called {piece}`)
	local scale = stretch or Vector3.one
	local parts = {}
	for _, original in template:GetChildren() do
		local part = original:Clone() :: BasePart
		local offset = (original :: BasePart).CFrame
		part.Size = original.Size * scale
		part.CFrame = MuseumPlan.Origin * cframe * CFrame.new(offset.Position * scale) * offset.Rotation
		local material = original:GetAttribute("Material") :: string
		if theme and theme[material] then
			Kit.paint(part, material, theme)
		end
		part:SetAttribute("Material", nil)
		part.Parent = parent
		table.insert(parts, part)
	end
	return parts
end

-- Text on a thin board. Returns the label.
function Kit.sign(parent: Instance, cframe: CFrame, size: Vector2, text: string, options: Options?): TextLabel
	local o: Options = options or {}
	local board = Kit.block(
		parent,
		o.Board or "Brass",
		Vector3.new(size.X, size.Y, 0.2),
		cframe,
		{ CanCollide = false, CastShadow = false }
	)
	board.Name = "Sign"
	board.Transparency = o.Transparency or board.Transparency
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- towards +Z, like the front of every piece
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = o.LightInfluence or 0.5
	gui.MaxDistance = 220
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.92, o.Fill or 0.7)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
	label.Text = text
	label.TextColor3 = o.TextColor or Color3.fromRGB(38, 28, 16)
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = board
	return label
end

-- A light in an invisible holder. kind: PointLight, SpotLight or SurfaceLight.
function Kit.light(parent: Instance, kind: string, cframe: CFrame, properties: Options): Light
	local holder = Instance.new("Part")
	holder.Name = "Light"
	holder.Anchored = true
	holder.CanCollide, holder.CanQuery, holder.CanTouch = false, false, false
	holder.CastShadow = false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.4, 0.4, 0.4)
	holder.CFrame = MuseumPlan.Origin * cframe
	local light = Instance.new(kind :: any) :: Light
	for key, value in properties do
		(light :: any)[key] = value
	end
	light.Brightness *= if kind == "SpotLight" then SPOTLIGHT_GAIN else FILL_LIGHT_GAIN
	light.Parent = holder
	holder.Parent = parent
	return light
end

-- A spotlight at `from` aimed at `to`.
function Kit.spot(parent: Instance, from: Vector3, to: Vector3, properties: Options): Light
	local options = table.clone(properties)
	options.Face = Enum.NormalId.Front
	return Kit.light(parent, "SpotLight", CFrame.lookAt(from, to), options)
end

-- A frame at `position` whose front (+Z) looks along `direction`.
function Kit.face(position: Vector3, direction: Vector3): CFrame
	return CFrame.lookAt(position, position - direction)
end

function Kit.model(parent: Instance, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

return Kit
