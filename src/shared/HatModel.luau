--!strict
-- The lobby hats, built from parts. Offsets are from the top of the head; the server welds them on (LobbyCosmetics) and
-- the shop draws the same ones (Previews).

local HatModel = {}

local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder's axis is X: this stands it up
local DARK = Color3.fromRGB(32, 32, 38)

export type Piece = {
	size: Vector3,
	offset: CFrame,
	color: Color3,
	shape: Enum.PartType?,
	metal: boolean?,
	glow: boolean?,
}

local function disc(width: number, height: number, y: number, color: Color3, metal: boolean?): Piece
	return {
		size = Vector3.new(height, width, width),
		offset = CFrame.new(0, y, 0) * UPRIGHT,
		color = color,
		shape = Enum.PartType.Cylinder,
		metal = metal,
	}
end

local function ring(
	pieces: { Piece },
	count: number,
	radius: number,
	y: number,
	size: Vector3,
	color: Color3,
	glow: boolean?
)
	for i = 1, count do
		local turn = CFrame.Angles(0, i * 2 * math.pi / count, 0)
		table.insert(
			pieces,
			{ size = size, offset = turn * CFrame.new(0, y, -radius), color = color, metal = true, glow = glow }
		)
	end
end

function HatModel.Pieces(shape: string, color: Color3): { Piece }
	local pieces: { Piece } = {}
	if shape == "Beret" then
		table.insert(pieces, disc(1.5, 0.28, 0.05, color))
		table.insert(pieces, disc(0.18, 0.2, 0.26, color))
	elseif shape == "Top" then
		table.insert(pieces, disc(1.6, 0.12, 0, color))
		table.insert(pieces, disc(1, 1, 0.55, color))
		table.insert(pieces, disc(1.04, 0.18, 0.18, Color3.fromRGB(150, 40, 52)))
	elseif shape == "Cap" then
		table.insert(pieces, disc(1.25, 0.45, 0.1, color))
		table.insert(pieces, { size = Vector3.new(0.8, 0.1, 0.55), offset = CFrame.new(0, -0.05, -0.75), color = DARK })
	elseif shape == "Pith" then
		table.insert(pieces, disc(1.8, 0.14, -0.02, color))
		table.insert(pieces, disc(1.25, 0.45, 0.24, color))
		table.insert(pieces, disc(0.8, 0.24, 0.55, color))
	elseif shape == "Band" then
		table.insert(pieces, disc(1.28, 0.24, -0.1, color, true))
		table.insert(pieces, {
			size = Vector3.new(0.18, 0.5, 0.18),
			offset = CFrame.new(0, 0.18, -0.6),
			color = Color3.fromRGB(46, 90, 190),
			metal = true,
		})
	elseif shape == "Wizard" then
		table.insert(pieces, disc(1.8, 0.12, 0, color))
		table.insert(pieces, disc(1.2, 0.4, 0.25, color))
		table.insert(pieces, disc(0.8, 0.4, 0.62, color))
		table.insert(pieces, disc(0.4, 0.4, 0.98, color))
		table.insert(pieces, disc(1.22, 0.1, 0.1, Color3.fromRGB(255, 214, 110), true))
	elseif shape == "Halo" then
		ring(pieces, 14, 0.62, 0.95, Vector3.new(0.3, 0.1, 0.16), color, true)
	elseif shape == "Laurel" then
		ring(pieces, 12, 0.62, -0.05, Vector3.new(0.36, 0.14, 0.12), color)
	elseif shape == "Crown" then
		ring(pieces, 10, 0.55, 0.05, Vector3.new(0.38, 0.3, 0.1), color)
		ring(pieces, 5, 0.55, 0.36, Vector3.new(0.14, 0.34, 0.1), color)
	end
	return pieces
end

-- One part, ready to be placed or welded.
function HatModel.Part(piece: Piece): Part
	local part = Instance.new("Part")
	part.Shape = piece.shape or Enum.PartType.Block
	part.Size = piece.size
	part.Color = piece.color
	part.Material = if piece.glow
		then Enum.Material.Neon
		elseif piece.metal then Enum.Material.Metal
		else Enum.Material.Fabric
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	return part
end

return HatModel
