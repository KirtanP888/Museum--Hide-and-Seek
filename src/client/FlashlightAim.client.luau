--!strict
-- Tilts the held flashlight's beam with the guard's view, here at once and on the server for everyone else.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TICK = 0.1
local MIN_CHANGE = math.rad(1)

local remote = ReplicatedStorage:WaitForChild("FlashlightAim") :: RemoteEvent

while true do
	task.wait(TICK)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local beam = root and root:FindFirstChild("Beam") :: Attachment?
	if beam then
		local pitch = math.asin(workspace.CurrentCamera.CFrame.LookVector.Y)
		local aimed = math.asin(beam.CFrame.LookVector.Y)
		if math.abs(pitch - aimed) > MIN_CHANGE then
			beam.CFrame = CFrame.new(beam.Position) * CFrame.Angles(pitch, 0, 0)
			remote:FireServer(pitch)
		end
	end
end
