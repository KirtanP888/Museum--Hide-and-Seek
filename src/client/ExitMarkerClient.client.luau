--!strict
-- Shows thieves, through walls, every way out of the museum (parts tagged ThiefExit) and how far away it is. The guard
-- sees nothing, so they have to guess which way out the thieves will use.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")

local markers: { [BillboardGui]: TextLabel } = {}

local function addMarker(exit: Instance)
	local billboard = Instance.new("BillboardGui")
	billboard.Adornee = exit :: BasePart
	billboard.Size = UDim2.fromOffset(96, 30)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
	billboard.AlwaysOnTop = true
	billboard.ResetOnSpawn = false
	billboard.Enabled = false

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(20, 120, 60)
	label.BackgroundTransparency = 0.2
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.RobotoCondensed
	label.Parent = billboard

	markers[billboard] = label
	billboard.Parent = gui
	exit.Destroying:Connect(function()
		markers[billboard] = nil
		billboard:Destroy()
	end)
end

CollectionService:GetInstanceAddedSignal("ThiefExit"):Connect(addMarker)
for _, exit in CollectionService:GetTagged("ThiefExit") do
	addMarker(exit)
end

RunService.Heartbeat:Connect(function()
	local isThief = player.Team ~= nil and player.Team.Name == "Thieves"
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for billboard, label in markers do
		billboard.Enabled = isThief
		local exit = billboard.Adornee :: BasePart?
		if isThief and root and exit then
			local text = `EXIT {math.round((exit.Position - root.Position).Magnitude)}`
			if label.Text ~= text then
				label.Text = text
			end
		end
	end
end)
