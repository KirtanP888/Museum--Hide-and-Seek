--!strict
-- While the thieves hold enough to win (workspace attribute "Getaway", see TensionEvents), everyone hears an alarm and
-- reads a line for their role.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local SoundBank = require(ReplicatedStorage:WaitForChild("SoundBank"))

local LINES = {
	Thieves = "GETAWAY! You have enough to win. Get it out through an exit.",
	Guards = "GETAWAY! The thieves hold enough to win. Catch a carrier.",
}
local SPECTATOR_LINE = "GETAWAY! The thieves hold enough to win."

local player = Players.LocalPlayer
local alarm = SoundBank.Create("Getaway", SoundService)

local gui = Instance.new("ScreenGui")
gui.Name = "Getaway"
gui.ResetOnSpawn = false
gui.Enabled = false

local line = Instance.new("TextLabel")
line.AnchorPoint = Vector2.new(0.5, 0)
line.Position = UDim2.new(0.5, 0, 0, 30) -- just under the round banner
line.Size = UDim2.fromScale(0.6, 0)
line.AutomaticSize = Enum.AutomaticSize.Y
line.BackgroundColor3 = Color3.fromRGB(110, 20, 20)
line.BackgroundTransparency = 0.25
line.Font = Enum.Font.GothamBold
line.TextColor3 = Color3.fromRGB(255, 232, 225)
line.TextSize = 18
line.TextWrapped = true
line.Parent = gui

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 6)
padding.PaddingBottom = UDim.new(0, 6)
padding.PaddingLeft = UDim.new(0, 10)
padding.PaddingRight = UDim.new(0, 10)
padding.Parent = line
local corner = Instance.new("UICorner")
corner.Parent = line

gui.Parent = player:WaitForChild("PlayerGui")

local function update()
	local on = workspace:GetAttribute("Getaway") == true and workspace:GetAttribute("RoundState") == "InGame"
	gui.Enabled = on
	line.Text = (player.Team and (LINES :: any)[player.Team.Name]) or SPECTATOR_LINE
	if on and not alarm.IsPlaying then
		alarm:Play()
	elseif not on then
		alarm:Stop()
	end
end

workspace:GetAttributeChangedSignal("Getaway"):Connect(update)
workspace:GetAttributeChangedSignal("RoundState"):Connect(update)
player:GetPropertyChangedSignal("Team"):Connect(update)
update()
