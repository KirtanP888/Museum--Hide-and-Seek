--!strict
-- Tilts the held flashlight's beam with the guard's view, here at once and on the server for everyone else.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TICK = 0.1
local MIN_CHANGE = math.rad(1)

local remote = ReplicatedStorage:WaitForChild("FlashlightAim") :: RemoteEvent

-- Only the holder should lose their own shadow. The hand swings through the light's origin,
-- but walls and other characters must still block it. Restore parts as they leave the rig.
local holder: Model? = nil
local muted: { [BasePart]: boolean } = {}
local added: RBXScriptConnection? = nil
local removing: RBXScriptConnection? = nil

local function mute(part: Instance)
	if part:IsA("BasePart") and part.CastShadow then
		muted[part] = true
		part.CastShadow = false
	end
end

local function restore(part: Instance)
	if part:IsA("BasePart") and muted[part] then
		muted[part] = nil
		part.CastShadow = true
	end
end

local function setHolder(character: Model?)
	if holder == character then
		return
	end
	if added then
		added:Disconnect()
	end
	if removing then
		removing:Disconnect()
	end
	for part in muted do
		restore(part)
	end
	holder = character
	if character then
		added = character.DescendantAdded:Connect(mute)
		removing = character.DescendantRemoving:Connect(restore)
		for _, part in character:GetDescendants() do
			mute(part)
		end
	end
end

-- Remove the walk cycle from just the outstretched arm. The root and waist still animate,
-- so compensate their combined motion at the shoulder instead of freezing the torso or legs.
type Joint = Motor6D | AnimationConstraint
type Arm = { [string]: Joint }
local arms: { [Model]: Arm } = {}

local function jointsOf(character: Model): Arm
	local joints: Arm = {}
	for _, item in character:GetDescendants() do
		if item:IsA("AnimationConstraint") or item:IsA("Motor6D") then
			joints[item.Name] = item
		end
	end
	return joints
end

local function holdStraight(character: Model, beam: Attachment)
	local joints = arms[character] or jointsOf(character)
	local shoulder = joints.RightShoulder or joints["Right Shoulder"]
	local root = joints.Root or joints.RootJoint
	if not shoulder or not root or not shoulder.Parent or not root.Parent then
		arms[character] = nil
		return
	end
	arms[character] = joints
	local rest = root.C0 * root.C1:Inverse()
	local moving = root.C0 * root.Transform * root.C1:Inverse()
	local waist = joints.Waist
	if waist then
		rest *= waist.C0 * waist.C1:Inverse()
		moving *= waist.C0 * waist.Transform * waist.C1:Inverse()
	end
	local aim = beam.CFrame.Rotation * CFrame.Angles(math.pi / 2, 0, 0)
	local target = rest * CFrame.new(shoulder.C0.Position) * aim * shoulder.C0.Rotation
	shoulder.Transform = (moving * shoulder.C0):ToObjectSpace(target)
	if joints.RightElbow then
		joints.RightElbow.Transform = CFrame.identity
	end
	if joints.RightWrist then
		joints.RightWrist.Transform = CFrame.identity
	end
end

local lastSent = 0
local lastPitch: number? = nil

local function aimLocal(beam: Attachment)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local pitch = math.asin(math.clamp(camera.CFrame.LookVector.Y, -1, 1))
	pitch = math.clamp(pitch, -math.rad(80), math.rad(80))
	beam.CFrame = CFrame.new(beam.Position) * CFrame.Angles(pitch, 0, 0)
	local now = os.clock()
	if not lastPitch or (now - lastSent >= TICK and math.abs(pitch - lastPitch) > MIN_CHANGE) then
		lastSent = now
		lastPitch = pitch
		remote:FireServer(pitch)
	end
end

-- Each client poses the guards it sees after the Animator runs. Only the holder sends aim.
RunService.PreSimulation:Connect(function()
	for character in arms do
		if not character.Parent or not character:FindFirstChild("Flashlight") then
			arms[character] = nil
		end
	end
	local active: Model? = nil
	for _, visual in CollectionService:GetTagged("GuardLightVisual") do
		local character = visual.Parent
		-- Ignore the cone and any tool stowed in a Backpack.
		if not visual:IsA("Tool") or not character or not character:IsA("Model") then
			continue
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		local beam = root and root:FindFirstChild("Beam")
		if beam and beam:IsA("Attachment") then
			if character == Players.LocalPlayer.Character then
				active = character
				aimLocal(beam)
			end
			holdStraight(character, beam)
		end
	end
	if not active then
		lastPitch = nil
	end
	setHolder(active)
end)
