-- After `rojo build studio.project.json -o build.rbxlx`, run `lune run tests/guardGear`.
-- Run the real scripts from the build. The offline place has no replication, player input or animation ticks.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local CFrame = roblox.CFrame
local place = roblox.deserializePlace(fs.readFile("build.rbxlx"))
local storage = place:GetService("ServerStorage")

roblox.implementMethod("Instance", "WaitForChild", function(parent, name)
	return assert(parent:FindFirstChild(name), parent.Name .. " missing " .. name)
end)

local modules = {} -- what `require` gives the scripts, by ModuleScript

local function run(source, services, world)
	return luau.load(source.Source, {
		debugName = source.Name,
		injectGlobals = true,
		environment = {
			game = services,
			workspace = world,
			require = function(module)
				return assert(modules[module], module.Name .. " is not loaded")
			end,
			CFrame = CFrame,
			Color3 = roblox.Color3,
			Vector3 = roblox.Vector3,
			Instance = roblox.Instance,
			Enum = roblox.Enum,
		},
	})()
end

local skinModule = place:GetService("ReplicatedStorage").FlashlightSkin
modules[skinModule] = run(skinModule, place)
run(place:GetService("ServerScriptService").GuardGear, place)
local pictures = {}
local function checkTool(name, feature)
	local tool = storage[name]:Clone()
	local handle = tool.Handle
	assert(tool:IsA("Tool") and handle:IsA("BasePart"))
	assert(handle:FindFirstChild(feature), name .. " lost its " .. feature)
	local icon = tool.TextureId
	assert(icon:match("^rbxassetid://[1-9]%d*$") and not pictures[icon], name .. " needs its own icon")
	pictures[icon] = true
	local count = 0
	for _, part in tool:GetDescendants() do
		if part:IsA("BasePart") then
			assert(part.Massless and not part.Anchored and not part.CanCollide, part.Name .. " affects movement")
			assert(not part.CastShadow and not part.CanQuery, part.Name .. " blocks the beam")
			if part ~= handle then
				local weld = part:FindFirstChildOfClass("Weld")
				assert(weld and weld.Part0 == handle and weld.Part1 == part, part.Name .. " has a broken weld")
				assert(not part.CanTouch, part.Name .. " can trigger touches")
				count += 1
			end
		end
	end
	assert(count > 0)
	print(name, count, "welded details", icon)
	return tool
end

local torch = checkTool("Flashlight", "Lens")
checkTool("Tablet", "Display")
checkTool("MotionSensor", "Scope")
local beam = torch.Handle.Beam
assert(beam.Light.Shadows, "walls must cast shadows")
assert(beam.CFrame.Position == roblox.Vector3.new(1, 0.5, -1.5), "beam origin changed")

-- Simulate replicated visuals and a practice guard with no corresponding Player.
local function signal()
	local event = {}
	function event:Connect(callback)
		assert(not self.callback)
		self.callback = callback
		return {
			Disconnect = function()
				event.callback = nil
			end,
		}
	end
	return event
end

local function mock(class, parent)
	local obj = { Parent = parent }
	function obj:IsA(kind)
		return kind == class
	end
	return obj
end

local viewer = { Team = { Name = "Thieves" }, Character = {} }
local changed, added, removed = signal(), signal(), signal()
local bag = mock("Backpack")
local tool = mock("Tool", bag)
local cone = mock("Folder", mock("Model"))
local visuals = { tool }
local camera = {}
local reports = {}
local remote = {}
function remote:FireServer(pitch)
	table.insert(reports, pitch)
end
local services = {
	Players = { LocalPlayer = viewer },
	CollectionService = {},
	ReplicatedStorage = {},
	RunService = { PreSimulation = signal() },
}
function services.ReplicatedStorage:WaitForChild(name)
	assert(place:GetService("ReplicatedStorage"):WaitForChild(name):IsA("RemoteEvent"))
	return remote
end
function viewer:GetPropertyChangedSignal(name)
	assert(name == "Team")
	return changed
end
function services.CollectionService:GetTagged(tag)
	assert(tag == "GuardLightVisual")
	return visuals
end
function services.CollectionService:GetInstanceAddedSignal(tag)
	assert(tag == "GuardLightVisual")
	return added
end
function services.CollectionService:GetInstanceRemovedSignal(tag)
	assert(tag == "GuardLightVisual")
	return removed
end
function services:GetService(name)
	return assert(self[name])
end
local scripts = place:GetService("StarterPlayer").StarterPlayerScripts
run(scripts.FlashlightAim, services, { CurrentCamera = camera })
local step = services.RunService.PreSimulation.callback

local function checkRig(class, classic, firstPerson)
	local joints = {}
	local rig = mock("Model", true)
	rig.Flashlight = tool
	rig.HumanoidRootPart = { Beam = beam }
	function rig:FindFirstChild(name)
		return self[name]
	end
	rig.HumanoidRootPart.FindFirstChild = rig.FindFirstChild
	function rig:GetDescendants()
		return joints
	end
	local function joint(name, c0, c1)
		local j = { Name = name, Parent = rig, C0 = c0, C1 = c1, Transform = CFrame.identity }
		function j:IsA(kind)
			return kind == class
		end
		table.insert(joints, j)
		return j
	end
	local axis = if classic then CFrame.Angles(0, math.pi / 2, 0) else CFrame.identity
	local root = joint(if classic then "RootJoint" else "Root", axis, axis)
	local shoulder = joint(if classic then "Right Shoulder" else "RightShoulder", CFrame.new(1, 0.5, 0) * axis, axis)
	local waist, elbow, wrist
	if not classic then
		waist = joint("Waist", CFrame.new(0, 1, 0), CFrame.identity)
		elbow = joint("RightElbow", CFrame.identity, CFrame.identity)
		wrist = joint("RightWrist", CFrame.identity, CFrame.identity)
	end
	local body = mock("BasePart")
	body.CastShadow = true
	table.insert(joints, body)
	local before = #reports
	if firstPerson then
		viewer.Character = rig
		rig.DescendantAdded = signal()
		rig.DescendantRemoving = signal()
		local attachment = mock("Attachment")
		attachment.Position = beam.CFrame.Position
		rig.HumanoidRootPart.Beam = attachment
	end
	tool.Parent = rig
	for _, pitch in { -65, 0, 45 } do
		local aim = CFrame.Angles(math.rad(pitch), 0, 0)
		if firstPerson then
			camera.CFrame = aim
		else
			beam.CFrame = CFrame.new(beam.CFrame.Position) * aim
		end
		local anchor = roblox.Vector3.new(1, if classic then 0.5 else 1.5, 0)
		local expected = anchor + aim.LookVector * 2
		for i = 1, 32 do
			local phase = i * math.pi / 16
			local bob = CFrame.new(0, 0.2 * math.sin(phase), 0) * CFrame.Angles(0, 0.3 * math.cos(phase), 0)
			root.Transform = bob
			shoulder.Transform = bob
			if waist then
				waist.Transform = CFrame.Angles(0.18 * math.sin(phase), 0, 0)
				elbow.Transform = bob
				wrist.Transform = bob
			end
			step()
			assert(root.Transform == bob, "guard movement was overwritten")
			local torso = root.C0 * root.Transform * root.C1:Inverse()
			if waist then
				torso *= waist.C0 * waist.Transform * waist.C1:Inverse()
				assert(elbow.Transform == CFrame.identity and wrist.Transform == CFrame.identity)
			end
			local arm = torso * shoulder.C0 * shoulder.Transform * shoulder.C1:Inverse()
			local hand = arm * roblox.Vector3.new(0, -2, 0)
			assert((hand - expected).Magnitude < 0.0001, class .. " arm drifted")
		end
	end
	if firstPerson then
		assert(math.abs(reports[before + 1] - math.rad(-65)) < 0.0001, "initial aim missing")
		assert(not body.CastShadow, "holder shadow in beam")
		local accessory = mock("BasePart")
		accessory.CastShadow = true
		rig.DescendantAdded.callback(accessory)
		assert(not accessory.CastShadow)
		rig.DescendantRemoving.callback(accessory)
		assert(accessory.CastShadow)
	else
		assert(#reports == before and body.CastShadow, "observer sent aim or affected shadows")
	end
	tool.Parent = bag
	rig.Flashlight = nil
	shoulder.Transform = CFrame.identity
	step()
	assert(shoulder.Transform == CFrame.identity, "unequipped arm still overridden")
	assert(body.CastShadow, "unequipped shadow missing")
	if firstPerson then
		assert(not rig.DescendantAdded.callback and not rig.DescendantRemoving.callback)
		viewer.Character = {}
	end
end

for _, firstPerson in { false, true } do
	viewer.Team = { Name = if firstPerson then "Guards" else "Thieves" }
	checkRig("Motor6D", true, firstPerson)
	checkRig("Motor6D", false, firstPerson)
	checkRig("AnimationConstraint", false, firstPerson)
end
print("Guard gear, 576 observer and first-person poses, aim and shadows passed")
viewer.Team = { Name = "Thieves" }

-- A tool is present when the client starts. The lens and cone arrive later.
local handle, lens, segment = mock("BasePart"), mock("BasePart"), mock("BasePart")
local light = mock("SpotLight")
light.Enabled = true
local parts = { handle, light }
tool.Parent = mock("Model")
tool.DescendantAdded = signal()
cone.DescendantAdded = signal()
function tool:GetDescendants()
	return parts
end
function cone:GetDescendants()
	return { segment }
end
run(scripts.FlashlightHideClient, services)
assert(handle.LocalTransparencyModifier == 1, "practice torch visible to thief")
table.insert(parts, lens)
tool.DescendantAdded.callback(lens)
local motes = mock("ParticleEmitter") -- a skin's effect
tool.DescendantAdded.callback(motes)
assert(motes.Enabled == false, "torch motes visible to thief")
table.insert(visuals, cone)
added.callback(cone)
assert(lens.LocalTransparencyModifier == 1 and segment.LocalTransparencyModifier == 1)
for _, team in { "Spectators", "Guards", "Thieves" } do
	viewer.Team = { Name = team }
	changed.callback()
	for _, part in { handle, lens, segment } do
		assert(part.LocalTransparencyModifier == (if team == "Thieves" then 1 else 0), team)
	end
end
assert(light.Enabled and light.LocalTransparencyModifier == nil, "wall lighting changed")
removed.callback(tool)
assert(not tool.DescendantAdded.callback, "leaked practice guard listener")
viewer.Team = nil
changed.callback()
assert(segment.LocalTransparencyModifier == 0 and lens.LocalTransparencyModifier == 1)
removed.callback(cone)
assert(not cone.DescendantAdded.callback)
print("Practice guard visibility, streamed parts, role changes and cleanup passed")
