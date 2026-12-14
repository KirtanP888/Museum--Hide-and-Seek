--!strict
-- Shows the server's idle warning (AfkService) as a Roblox notification, so a player who is only standing still sees it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local AfkNotice = ReplicatedStorage:WaitForChild("AfkNotice") :: RemoteEvent

AfkNotice.OnClientEvent:Connect(function(text: string)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = "Still there?",
			Text = text,
			Duration = 60,
		})
	end)
end)
