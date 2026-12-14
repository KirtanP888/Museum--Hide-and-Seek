--!strict
-- The "Sound" setting (HelpClient's settings card). Roblox gives a game no master volume, so the game's sounds are put in
-- one SoundGroup on this player's machine and the group is turned down to nothing.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local localPlayer = Players.LocalPlayer

local group = Instance.new("SoundGroup")
group.Name = "GameSounds"
group.Parent = SoundService

local function take(instance: Instance)
	if instance:IsA("Sound") and not instance.SoundGroup then
		instance.SoundGroup = group
	end
end

for _, container: Instance in { workspace, SoundService, localPlayer:WaitForChild("PlayerGui") } do
	container.DescendantAdded:Connect(take)
	for _, instance in container:GetDescendants() do
		take(instance)
	end
end

local function apply()
	group.Volume = if localPlayer:GetAttribute("SoundOff") then 0 else 1
end
localPlayer:GetAttributeChangedSignal("SoundOff"):Connect(apply)
apply()
