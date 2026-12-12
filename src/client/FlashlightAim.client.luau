--!strict
-- Tilts the held flashlight's beam with the guard's view, here at once and on the server for everyone else.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

while true do
	task.wait(TICK)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local beam = root and root:FindFirstChild("Beam") :: Attachment?
	setHolder(if beam then character else nil)
	if beam then
		local pitch = math.asin(workspace.CurrentCamera.CFrame.LookVector.Y)
		local aimed = math.asin(beam.CFrame.LookVector.Y)
		if math.abs(pitch - aimed) > MIN_CHANGE then
			beam.CFrame = CFrame.new(beam.Position) * CFrame.Angles(pitch, 0, 0)
			remote:FireServer(pitch)
		end
	end
end
