--!strict
-- Mounts a camera in every exhibit room of Workspace.Museum. The guard tablet shows them as numbered feeds.

-- Relative to a room's pivot: high in a corner, aimed at the centrepiece.
local MOUNT = CFrame.lookAt(Vector3.new(13, 18, -13), Vector3.new(0, 7, 0))

local function addCamera(room: Model, feed: number)
	local camera = Instance.new("Part")
	camera.Name = "CameraPart"
	camera.Size = Vector3.new(0.8, 0.6, 1.4)
	camera.Color = Color3.fromRGB(30, 32, 36)
	camera.Material = Enum.Material.Metal
	camera.Anchored = true
	camera.CanCollide = false
	camera.CanQuery = false
	camera.CastShadow = false
	camera.CFrame = room:GetPivot() * MOUNT
	camera:SetAttribute("Feed", feed)
	camera:AddTag("CameraPart")
	camera.Parent = room
end

local function addMuseum(museum: Instance)
	if not (museum:IsA("Model") and museum.Name == "Museum") then
		return
	end
	museum.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- feeds can be far from the guard
	local feeds = 0
	for _, room in museum:GetChildren() do
		if room:IsA("Model") and room.Name:match("^Room_") and not room:FindFirstChild("CameraPart") then
			feeds += 1
			addCamera(room, feeds)
		end
	end
end

workspace.ChildAdded:Connect(addMuseum)
local museum = workspace:FindFirstChild("Museum")
if museum then
	addMuseum(museum)
end
