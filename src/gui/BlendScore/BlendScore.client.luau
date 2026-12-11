--!strict
-- Blend Mode meter. Shows the player attributes "BlendScore" and "BlendAligned", which the server owns.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

local PANEL = Color3.fromRGB(17, 22, 33)
local GOLD = Color3.fromRGB(150, 116, 82)
local EMPTY = Color3.fromRGB(36, 44, 60)
local BAD, GOOD = Color3.fromRGB(205, 62, 48), Color3.fromRGB(104, 190, 120)
local BAR_WIDTH = 392

local gui = script.Parent :: ScreenGui
local player = Players.LocalPlayer

local panel = Ui.box(gui, 0, 0, 420, 92, PANEL, 8)
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.fromScale(0.5, 0.11) -- high up, so the thief can see their statue while lining it up
Ui.create("UIStroke", { Color = GOLD, Thickness = 2, Parent = panel })

local function label(y: number, size: number): TextLabel
	return Ui.create("TextLabel", {
		Position = UDim2.fromOffset(14, y),
		Size = UDim2.fromOffset(BAR_WIDTH, size + 4),
		BackgroundTransparency = 1,
		FontFace = Font.new("rbxasset://fonts/families/Roboto.json", Enum.FontWeight.Medium),
		TextSize = size,
		TextColor3 = Color3.fromRGB(214, 216, 220),
		Parent = panel,
	})
end
local title, hint = label(8, 22), label(64, 17)
local track = Ui.box(panel, 14, 40, BAR_WIDTH, 18, EMPTY, 5)
local fill = Ui.box(track, 0, 0, BAR_WIDTH, 18, GOOD, 5)

Ui.fit(gui, panel, Vector2.new(1408, 710))

local function update()
	local score = player:GetAttribute("BlendScore")
	gui.Enabled = score ~= nil
	if score then
		title.Text = `BLEND SCORE: {math.ceil(score)}%`
		fill.Size = UDim2.fromScale(score / 100, 1)
		fill.BackgroundColor3 = BAD:Lerp(GOOD, score / 100)
		hint.Text = if player:GetAttribute("BlendAligned")
			then "Aligned. Keep your mouse still"
			else "Turn to face the same way as the exhibit"
	end
end

player:GetAttributeChangedSignal("BlendScore"):Connect(update)
player:GetAttributeChangedSignal("BlendAligned"):Connect(update)
update()
