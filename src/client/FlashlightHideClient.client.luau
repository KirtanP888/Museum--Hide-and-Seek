--!strict
-- Thieves can't see a guard's flashlight: the torch in the guard's hand and the cone of light along its beam are hidden on
-- a thief's screen (only here, the server still has them). The light the beam throws on the floor and walls is not hidden:
-- it is how a thief round a corner knows a guard is coming. Guards and spectators see everything.

local Players = game:GetService("Players")

local CHECK_TIME = 0.3 -- seconds between looks at the guards' torches

local localPlayer = Players.LocalPlayer

local function setHidden(character: Model, hidden: boolean)
	local modifier = if hidden then 1 else 0
	for _, item in character:GetChildren() do
		if item:IsA("Folder") and item.Name == "BeamCone" then
			for _, part in item:GetChildren() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = modifier
				end
			end
		elseif item:IsA("Tool") and item.Name == "Flashlight" then
			for _, part in item:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = modifier
				end
			end
		end
	end
end

while true do
	local team = localPlayer.Team
	local hidden = team ~= nil and team.Name == "Thieves"
	for _, other in Players:GetPlayers() do
		if other ~= localPlayer and other.Character then
			setHidden(other.Character, hidden)
		end
	end
	task.wait(CHECK_TIME)
end
