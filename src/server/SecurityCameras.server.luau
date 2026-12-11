--!strict
-- Mounts the security cameras of Workspace.Museum, where MuseumPlan says. The guard tablet shows them as numbered feeds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MuseumPlan = require(ReplicatedStorage.MuseumPlan)

local museum = workspace:WaitForChild("Museum")
local feeds = 0

for _, room in MuseumPlan.Rooms do
	local mount = room.Camera
	if mount then
		feeds += 1
		local camera = Instance.new("Part")
		camera.Name = "CameraPart"
		camera.Size = Vector3.new(0.8, 0.6, 1.4)
		camera.Color = Color3.fromRGB(30, 32, 36)
		camera.Material = Enum.Material.Metal
		camera.Anchored = true
		camera.CanCollide = false
		camera.CanQuery = false
		camera.CastShadow = false
		camera.CFrame = MuseumPlan.GetCenter(room) * CFrame.lookAt(mount[1], mount[2])
		camera:SetAttribute("Feed", feeds)
		camera:SetAttribute("Room", room.Id)
		camera:AddTag("CameraPart")
		camera.Parent = museum:WaitForChild(`Room_{room.Id}`)
	end
end
