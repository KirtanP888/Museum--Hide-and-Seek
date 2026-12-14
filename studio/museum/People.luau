--!strict
-- Every statue in the museum is a marble Roblox person, built from blocks and posed with the same joints a thief copies
-- (`Poses`), so a thief who takes its place looks like the statue. Used by `Furnish`, never by hand in Studio.
-- The model holds one invisible `Hitbox` as tall as the person. It carries what the game reads from a statue: the `Statue`
-- and `Piece` attributes, `Facing`, and the collision. A takeover hides every part standing inside the hitbox's footprint.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local Poses = require(ReplicatedStorage.Poses)

local MARBLE = Color3.fromRGB(224, 221, 212)
local HEIGHT = 6.3 -- studs from the feet to the top of the head, at scale 1

local People = {}

local function jointsFor(name: string): { [string]: CFrame }
	for _, pose in Poses do
		if pose.Statue == name then
			return pose.Joints
		end
	end
	return {}
end

-- `base` is the middle of the plinth's top, in the museum's own space, with the turn from `Furnish`
-- (a piece's front looks along +Z). Returns the model.
function People.Statue(parent: Instance, name: string, base: CFrame, scale: number?): Model
	local k = scale or 1
	local joints = jointsFor(name)
	local model = Instance.new("Model")
	model.Name = `Statue_{name}`

	-- A character's front is -Z, a piece's is +Z
	local origin = MuseumPlan.Origin * base * CFrame.Angles(0, math.pi, 0)

	local function limb(from: CFrame, joint: string, anchor: Vector3, partName: string, size: Vector3, offset: Vector3)
		local part = Instance.new("Part")
		part.Name = partName
		part.Size = size * k
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Material = Enum.Material.Marble
		part.Color = MARBLE
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		local pivot = from * CFrame.new(anchor * k) * (joints[joint] or CFrame.identity)
		part.CFrame = pivot * CFrame.new(offset * k)
		part.Parent = model
		return pivot * CFrame.new(offset * k)
	end

	local hips = limb(origin, "Root", Vector3.new(0, 3.1, 0), "Hips", Vector3.new(2, 0.6, 1), Vector3.zero)
	local chest = limb(hips, "Waist", Vector3.new(0, 0.3, 0), "Chest", Vector3.new(2, 1.6, 1), Vector3.new(0, 0.8, 0))
	limb(chest, "Neck", Vector3.new(0, 0.8, 0), "Head", Vector3.one * 1.2, Vector3.new(0, 0.6, 0))
	for side, prefix in { [-1] = "Left", [1] = "Right" } do
		local arm = Vector3.new(0.75, 1.3, 0.75)
		local upper =
			limb(chest, `{prefix}Shoulder`, Vector3.new(side * 1.4, 0.55, 0), "Arm", arm, Vector3.new(0, -0.55, 0))
		limb(upper, `{prefix}Elbow`, Vector3.new(0, -0.65, 0), "Forearm", arm, Vector3.new(0, -0.65, 0))
		local leg = Vector3.new(0.9, 1.4, 0.9)
		local thigh = limb(hips, `{prefix}Hip`, Vector3.new(side * 0.5, -0.3, 0), "Thigh", leg, Vector3.new(0, -0.7, 0))
		limb(thigh, `{prefix}Knee`, Vector3.new(0, -0.7, 0), "Shin", leg, Vector3.new(0, -0.7, 0))
	end
	if joints.Root then -- a seated pose needs something to sit on
		local seat = Instance.new("Part")
		seat.Name = "Seat"
		seat.Size = Vector3.new(2.4, 1.6, 2) * k
		seat.Anchored = true
		seat.CanCollide = false
		seat.CanQuery = false
		seat.CanTouch = false
		seat.Material = Enum.Material.Marble
		seat.Color = MARBLE
		seat.CFrame = origin * CFrame.new(0, 0.8 * k, 0) -- under the hips (T112); it was 1.1 studs behind them
		seat.Parent = model
	end

	-- What the game reads: invisible, the person's height, solid, and the one part with the statue's attributes
	local hitbox = Instance.new("Part")
	hitbox.Name = "Hitbox"
	hitbox.Size = Vector3.new(3.8, HEIGHT, 2.2) * k
	hitbox.CFrame = origin * CFrame.new(0, HEIGHT * k / 2, 0)
	hitbox.Anchored = true
	hitbox.Transparency = 1
	hitbox.CanTouch = false
	hitbox.CastShadow = false
	hitbox.Material = Enum.Material.Marble -- a thief who takes over blends in with these
	hitbox.Color = MARBLE
	hitbox:SetAttribute("Facing", 0) -- measured from the part, whose own -Z is the figure's front (origin is already turned)
	hitbox:SetAttribute("Piece", `Statue_{name}`)
	hitbox:SetAttribute("Statue", name)
	hitbox.Parent = model
	model.PrimaryPart = hitbox

	model.Parent = parent
	return model
end

return People
