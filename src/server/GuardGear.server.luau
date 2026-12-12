--!strict
-- Build once on the templates. Cloning a tool then includes its welds, even for a practice guard.
local ServerStorage = game:GetService("ServerStorage")

local shell = Color3.fromRGB(35, 48, 65)
local trim = Color3.fromRGB(104, 132, 155)
local rubber = Color3.fromRGB(15, 22, 34)
local glass = Color3.fromRGB(8, 41, 57)
local gold = Color3.fromRGB(255, 163, 47)
local cyan = Color3.fromRGB(69, 235, 254)
local ice = Color3.fromRGB(213, 253, 255)
local grid = Color3.fromRGB(28, 111, 137)
local metal = Enum.Material.Metal
local matte = Enum.Material.SmoothPlastic
local glow = Enum.Material.Neon
local v = Vector3.new
local at = CFrame.new

local function detail(
	handle: BasePart,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material,
	round: boolean?
)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = if round then Enum.PartType.Cylinder else Enum.PartType.Block
	part.Size = size
	part.Color = color
	part.Material = material
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	part.CFrame = handle.CFrame * offset
	local weld = Instance.new("Weld")
	weld.C0 = offset
	weld.Part0 = handle
	weld.Part1 = part
	weld.Parent = part
	part.Parent = handle
end

local function flashlight(handle: BasePart)
	-- Leave the middle exposed so the equipped handle skin is still visible.
	local function band(name: string, z: number, width: number, diameter: number, color: Color3, lit: boolean?)
		local cf = at(0, 0, z) * CFrame.Angles(0, math.pi / 2, 0)
		detail(handle, name, v(width, diameter, diameter), cf, color, if lit then glow else metal, true)
	end
	band("Tail", 0.68, 0.16, 0.6, shell)
	band("Seal", 0.58, 0.06, 0.61, gold)
	for i = 0, 3 do
		band("Grip", 0.43 - i * 0.18, 0.065, 0.57, rubber)
	end
	band("Collar", -0.46, 0.27, 0.62, shell)
	band("Rim", -0.61, 0.09, 0.71, trim)
	band("Head", -0.84, 0.38, 0.84, shell)
	band("Stripe", -0.76, 0.11, 0.86, gold)
	band("Bezel", -1.04, 0.12, 0.93, trim)
	band("Gasket", -1.11, 0.04, 0.81, rubber)
	band("Lens", -1.14, 0.04, 0.69, ice, true)
	detail(handle, "Switch", v(0.2, 0.08, 0.19), at(0, 0.32, -0.44), gold, matte)
end

local function tablet(tool: Tool, handle: BasePart)
	tool.Grip = at(0, -0.51, 0) * CFrame.Angles(math.rad(12), 0, 0)
	detail(handle, "Display", v(1.57, 1.02, 0.04), at(0, 0, 0.07), glass, matte)
	for _, side in { -1, 1 } do
		detail(handle, "Rail", v(0.1, 1.23, 0.17), at(0.87 * side, 0, 0), trim, metal)
		for _, edge in { -1, 1 } do
			detail(handle, "Bumper", v(0.22, 0.2, 0.22), at(0.83 * side, 0.56 * edge, 0), shell, matte)
		end
	end
	-- A tiny floor plan on the screen and a status strip on the back.
	detail(handle, "Header", v(1.38, 0.055, 0.02), at(0, 0.4, 0.1), cyan, glow)
	for _, x in { -0.61, -0.19, 0.23, 0.61 } do
		detail(handle, "Wall", v(0.045, 0.65, 0.02), at(x, -0.06, 0.1), grid, matte)
	end
	for _, y in { -0.36, 0, 0.24 } do
		detail(handle, "Hall", v(1.26, 0.045, 0.02), at(0, y, 0.105), grid, matte)
	end
	detail(handle, "Route", v(0.46, 0.055, 0.025), at(-0.16, -0.16, 0.12), cyan, glow)
	detail(handle, "Route", v(0.055, 0.32, 0.025), at(0.06, -0.025, 0.12), cyan, glow)
	detail(handle, "Ping", v(0.16, 0.16, 0.04), at(0.06, 0.14, 0.15) * CFrame.Angles(0, 0, 0.78), gold, glow)
	detail(handle, "Back", v(1.46, 0.86, 0.06), at(0, 0, -0.08), shell, metal)
	detail(handle, "Power", v(0.48, 0.055, 0.03), at(0, 0.22, -0.12), cyan, glow)
end

local function sensor(handle: BasePart)
	handle.Transparency = 1
	local function disk(name: string, y: number, height: number, diameter: number, color: Color3, mat: Enum.Material)
		local cf = at(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2)
		detail(handle, name, v(height, diameter, diameter), cf, color, mat, true)
	end
	disk("Foot", -0.19, 0.12, 1.08, rubber, matte)
	disk("Signal", -0.115, 0.055, 1.1, cyan, glow)
	disk("Housing", 0.035, 0.26, 1.16, shell, metal)
	disk("Rim", 0.17, 0.08, 1.12, trim, metal)
	disk("Scope", 0.21, 0.04, 0.96, glass, matte)
	disk("OuterRing", 0.23, 0.02, 0.8, cyan, glow)
	disk("OuterDial", 0.245, 0.02, 0.73, glass, matte)
	disk("InnerRing", 0.26, 0.02, 0.44, grid, matte)
	disk("InnerDial", 0.275, 0.02, 0.37, glass, matte)
	detail(handle, "Sweep", v(0.05, 0.025, 0.42), at(0, 0.29, -0.2), cyan, glow)
	detail(handle, "Blip", v(0.12, 0.05, 0.12), at(0.21, 0.295, 0.14), gold, glow)
	detail(handle, "Aerial", v(0.1, 0.57, 0.1), at(-0.44, 0.4, -0.25), rubber, matte)
	detail(handle, "Tip", v(0.11, 0.13, 0.11), at(-0.44, 0.69, -0.25), gold, matte)
end

local torch = ServerStorage:WaitForChild("Flashlight")
local pad = ServerStorage:WaitForChild("Tablet") :: Tool
local puck = ServerStorage:WaitForChild("MotionSensor") :: Tool
-- Rest the dial above the palm and tip it back toward the guard. Placement uses the root.
puck.Grip = CFrame.Angles(math.rad(-20), 0, 0) * at(0, -0.45, 0.25)
flashlight(torch:WaitForChild("Handle") :: BasePart)
tablet(pad, pad:WaitForChild("Handle") :: BasePart)
sensor(puck:WaitForChild("Handle") :: BasePart)
