--!strict
-- Turns the uploaded Blender files into ServerStorage.MuseumKit (pieces to copy) and the exhibits.

local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")

local AssetIds = require(script.Parent.AssetIds) :: { [string]: number }
local Kit = require(script.Parent.Kit)

type Entry = {
	part: string,
	material: string,
	center: { number },
	size: { number },
	facing: number?,
	spin: { center: { number }, axis: { number }, speed: number, swing: boolean? }?,
}

local FOLIAGE = {
	Leaf = true,
	LeafDark = true,
	LeafLight = true,
	Blossom = true,
	Foam = true,
	Water = true,
	Rope = true,
	LavaGlow = true,
}
local OPEN_SURFACES = { GlassSky = true, Canvas = true, VelvetRed = true, Moss = true, Rock = true, RockDark = true }

-- How players collide with the museum's own pieces. Anything else is wrapped in its convex hull.
local PRECISE = {
	"ArchHead",
	"Atrium_Platform",
	"Atrium_Balcony",
	"Atrium_Entablature",
	"Atrium_Drum",
	"Atrium_Landing",
	"Ring_Walk",
	"Fountain",
	"Bed",
	"Desk",
	"CafeTable",
	"Armour",
}
local BOX = { "Case_", "Balustrade", "RailingGlass", "RailingIron", "Bookcase", "StoreShelf", "Crate" }
local NONE = {
	"ArchTrim",
	"DoorTrim",
	"Cornice",
	"Rail$",
	"Baseboard",
	"PanelFrame",
	"Coffer",
	"Vault",
	"Truss",
	"North_Ceiling",
	"Atrium_Dome",
	"Atrium_Oculus",
	"Atrium_Floor",
	"Atrium_Stair",
	"Atrium_Rail",
	"Spiral",
	"Ring_Rail",
	"Banner",
	"Chandelier",
	"Lantern",
	"Sconce",
	"Spot",
	"Frame_",
	"ShieldTrophy",
	"Fern",
	"BroadLeaf",
	"Curtain",
	"^Rope",
	"Modern_Mobile",
}
local SMALL = {
	"Cornice",
	"Trim",
	"Sconce",
	"Spot",
	"Frame_",
	"Rail$",
	"Lantern",
	"PanelFrame",
	"Coffer",
	"Lectern",
	"Rope",
	"Stanchion",
	"Curtain",
	"Chandelier",
	"Balustrade",
	"Railing",
	"Ring_Rail",
	"Palm",
	"Fern",
	"BroadLeaf",
	"Bookcase",
	"StoreShelf",
	"Case_",
	"Globe",
	"Armour",
	"Chair",
	"Crate",
	"Banner",
	"Atrium_Floor",
	"Atrium_Rail",
	"CafeTable",
	"Topiary",
	"ShieldTrophy",
} -- cast no shadow: too small or too detailed to be worth it
local ORNATE = { "Atrium_", "Vault", "Column_", "Plinth" } -- their gilding lies flat on something that casts one
local GILT = { Brass = true, BrassDark = true, Gold = true }

local function matches(name: string, patterns: { string }): boolean
	for _, pattern in patterns do
		if name:find(pattern) then
			return true
		end
	end
	return false
end

-- Roblox imports a GLB file turned half way round.
local HALF_TURN = CFrame.Angles(0, math.pi, 0)

local Assets = {}

local function toVector(list: { number }): Vector3
	return Vector3.new(list[1], list[2], list[3])
end

-- The file's meshes, by the name they had in Blender.
local function loadMeshes(file: string): { [string]: MeshPart }
	local loaded = AssetService:LoadAssetAsync(AssetIds[file])
	local meshes = {}
	for _, item in loaded:GetDescendants() do
		if item:IsA("MeshPart") then
			meshes[item.Name] = item
		end
	end
	return meshes
end

local function collide(part: MeshPart, piece: string, entry: Entry, isExhibit: boolean)
	local fidelity: Enum.CollisionFidelity? = Enum.CollisionFidelity.Hull
	-- The ring walkway's hanger rods: the collision shape made for them walls off the walkway itself.
	local hangers = piece == "Ring_Walk" and entry.material == "Steel"
	local loose = hangers or FOLIAGE[entry.material] or entry.spin or (not isExhibit and matches(piece, NONE))
	if loose then
		fidelity = nil
	elseif isExhibit then
		if not entry.facing then
			fidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
		end
	elseif matches(piece, PRECISE) then
		fidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
	elseif matches(piece, BOX) then
		fidelity = Enum.CollisionFidelity.Box
	end
	part.CollisionFidelity = fidelity or Enum.CollisionFidelity.Box
	part.CanCollide = fidelity ~= nil
	part.CanQuery = fidelity ~= nil
	part.CanTouch = false
	if entry.material:find("^Glass") or piece:find("^Balustrade") or piece:find("^Railing") then
		part.CollisionGroup = "SeeThrough"
	end
end

-- Builds one piece from its record, at the world's origin.
local function assemble(
	piece: string,
	entries: { [string]: Entry },
	meshes: { [string]: MeshPart },
	isExhibit: boolean
): { MeshPart }
	local parts, props = {}, {}
	for name, entry in entries do
		local mesh = meshes[name]
		assert(mesh, `{name} is missing from the uploaded file`)
		local size = toVector(entry.size)
		assert((mesh.Size - size).Magnitude < 0.05 * size.Magnitude + 0.05, `{name} is {mesh.Size}, not {size}`)
		mesh.Parent = nil
		mesh.Name = entry.part
		mesh.Anchored = true
		mesh.CFrame = CFrame.new(toVector(entry.center)) * HALF_TURN
		mesh.PivotOffset = CFrame.identity
		Kit.paint(mesh, entry.material)
		mesh:SetAttribute("Material", entry.material)
		mesh.DoubleSided = OPEN_SURFACES[entry.material] == true or piece:find("Atrium_Dome") ~= nil
		if matches(piece, SMALL) or (GILT[entry.material] and matches(piece, ORNATE)) then
			mesh.CastShadow = false
		end
		collide(mesh, piece, entry, isExhibit)
		local spin = entry.spin
		if spin then
			mesh:SetAttribute("SpinCenter", toVector(spin.center))
			mesh:SetAttribute("SpinRest", mesh.CFrame)
			mesh:SetAttribute("SpinAxis", toVector(spin.axis).Unit)
			mesh:SetAttribute("SpinSpeed", spin.speed)
			mesh:SetAttribute("SpinSwing", spin.swing)
		end
		if entry.facing then -- a prop's largest mesh carries its prompt
			local rival = props[entry.part]
			if not rival or rival.Size.Magnitude < mesh.Size.Magnitude then
				if rival then
					rival:SetAttribute("Facing", nil)
				end
				props[entry.part] = mesh
				mesh:SetAttribute("Facing", (entry.facing + 180) % 360) -- it is measured from the part
				if not isExhibit then -- which kit piece this is: ThiefController tells figures from furniture by it
					mesh:SetAttribute("Piece", piece)
				end
				if piece:find("^Statue_") then -- ThiefController gives a thief this statue's pose
					mesh:SetAttribute("Statue", piece:sub(#"Statue_" + 1))
				end
			end
		end
		table.insert(parts, mesh)
	end
	return parts
end

local function getManifest(file: string): { [string]: { [string]: Entry } }
	return HttpService:JSONDecode(HttpService:JSONEncode(require(script.Parent.manifest[file])))
end

-- Fills ServerStorage.MuseumKit from the shared files.
function Assets.LoadKit(files: { string })
	local kit = ServerStorage:FindFirstChild("MuseumKit") or Instance.new("Folder")
	kit.Name = "MuseumKit"
	kit.Parent = ServerStorage
	for _, file in files do
		local meshes = loadMeshes(file)
		for piece, entries in getManifest(file) do
			local old = kit:FindFirstChild(piece)
			if old then
				old:Destroy()
			end
			local folder = Instance.new("Folder")
			folder.Name = piece
			for _, part in assemble(piece, entries, meshes, false) do
				part.Parent = folder
			end
			folder.Parent = kit
			task.wait()
		end
	end
end

-- One exhibit as a Model whose pivot is the middle of its stage.
function Assets.LoadExhibit(file: string): Model
	local model = Instance.new("Model")
	model.Name = file
	model.WorldPivot = CFrame.identity
	for piece, entries in getManifest(file) do
		for _, part in assemble(piece, entries, loadMeshes(file), true) do
			part:SetAttribute("Material", nil)
			part.Parent = model
		end
	end
	return model
end

return Assets
