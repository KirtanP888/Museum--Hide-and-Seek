--!strict
-- Blend Mode meter. Shows the player attributes "BlendScore", "BlendAligned", "BlendMode", "BlendCap",
-- "BlendPoseMatch" and "BlendMessage", which the server owns (see ThiefController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

local PANEL = Color3.fromRGB(17, 22, 33)
local GOLD = Color3.fromRGB(150, 116, 82)
local EMPTY = Color3.fromRGB(36, 44, 60)
local BAD, GOOD = Color3.fromRGB(205, 62, 48), Color3.fromRGB(104, 190, 120)
local BAR_WIDTH = 392
local BUSY_WALL = 60 -- a wall whose BlendCap is under this gets a warning
local UNDER_TEXT = { -- what to do when not lined up, by BlendMode
	Prop = "Turn to face the same way as the exhibit",
	Wall = "Turn your back to the wall",
	Takeover = "Turn to face the way the statue faced",
}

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
	local message = player:GetAttribute("BlendMessage")
	gui.Enabled = score ~= nil or message ~= nil
	track.Visible = score ~= nil
	if not score then
		title.Text = message or ""
		hint.Text = ""
		return
	end
	title.Text = `BLEND SCORE: {math.ceil(score)}%`
	fill.Size = UDim2.fromScale(score / 100, 1)
	fill.BackgroundColor3 = BAD:Lerp(GOOD, score / 100)
	local mode = player:GetAttribute("BlendMode") or "Prop"
	if mode == "Takeover" and player:GetAttribute("BlendPoseMatch") == false then
		hint.Text = "Not this statue's pose: change pose until it fits"
	elseif not player:GetAttribute("BlendAligned") then
		hint.Text = UNDER_TEXT[mode] or UNDER_TEXT.Prop
	elseif mode == "Wall" and (player:GetAttribute("BlendCap") or 100) < BUSY_WALL then
		hint.Text = "Busy wall: you can only blend in so well here"
	elseif player:GetAttribute("CarryWeight") then
		hint.Text = "Aligned. The loot on your back gives you away a little"
	else
		hint.Text = "Aligned. Keep your mouse still"
	end
end

for _, attribute in { "BlendScore", "BlendAligned", "BlendPoseMatch", "BlendMessage" } do
	player:GetAttributeChangedSignal(attribute):Connect(update)
end
update()
