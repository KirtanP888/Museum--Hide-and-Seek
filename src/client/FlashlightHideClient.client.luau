--!strict
-- Hide the torch and cone from thieves, including in solo practice. The light on floors
-- and walls is a warning around corners, so leave the SpotLight and the guard alone.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local TAG = "GuardLightVisual"
local localPlayer = Players.LocalPlayer
local watched: { [Instance]: RBXScriptConnection } = {}

local function setPart(visual: Instance, part: Instance)
	if part:IsA("BasePart") and visual.Parent ~= localPlayer.Character then
		local team = localPlayer.Team
		part.LocalTransparencyModifier = if team and team.Name == "Thieves" then 1 else 0
	end
end

local function refresh(visual: Instance)
	for _, part in visual:GetDescendants() do
		setPart(visual, part)
	end
end

local function watch(visual: Instance)
	if watched[visual] then
		return
	end
	-- The lens and other details can replicate after the tool itself.
	watched[visual] = visual.DescendantAdded:Connect(function(part)
		setPart(visual, part)
	end)
	refresh(visual)
end

CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(visual)
	local connection = watched[visual]
	if connection then
		connection:Disconnect()
		watched[visual] = nil
	end
end)
CollectionService:GetInstanceAddedSignal(TAG):Connect(watch)
localPlayer:GetPropertyChangedSignal("Team"):Connect(function()
	for visual in watched do
		refresh(visual)
	end
end)
for _, visual in CollectionService:GetTagged(TAG) do
	watch(visual)
end
