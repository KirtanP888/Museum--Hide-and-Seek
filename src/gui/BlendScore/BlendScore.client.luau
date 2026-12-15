--!strict
-- Blend Mode meter. Shows the player attributes "BlendScore", "BlendAligned", "BlendMode", "BlendCap",
-- "BlendPoseMatch", "BlendTurn" and "BlendMessage", which the server owns (see ThiefController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(ReplicatedStorage:WaitForChild("Keys"))
local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

-- The shop's museum look: sapphire felt, brass trim, cream text.
local PANEL = Color3.fromRGB(15, 34, 52)
local GOLD = Color3.fromRGB(255, 208, 108)
local EMPTY = Color3.fromRGB(24, 52, 79)
local TEXT = Color3.fromRGB(255, 247, 224)
local BAD, GOOD = Color3.fromRGB(205, 62, 48), Color3.fromRGB(104, 190, 120)
local BAR_WIDTH = 392
local CAMOUFLAGED_AT = 70 -- blend score from which the thief gets their own silhouette as feedback
local BUSY_WALL = 60 -- a wall whose BlendCap is under this gets a warning
local NEARLY = 45 -- degrees left to turn under which the hint says "a little more"
local UNDER_TEXT = { -- what to do when not lined up, by BlendMode
	Prop = "Turn to face the same way as the exhibit",
}

local gui = script.Parent :: ScreenGui
local player = Players.LocalPlayer

local panel = Ui.box(gui, 0, 0, 420, 92, PANEL, 8)
panel.AnchorPoint = Vector2.new(0.5, 0)
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local function positionPanel()
	local size = gui.AbsoluteSize
	-- In portrait the meter has its own row, so use the width below the corner panels.
	local portrait = size.X < size.Y
	panelScale.Scale = if portrait then math.min(size.X / 540, 1) else math.min(size.X / 1408, size.Y / 710)
	-- Clear the fixed-height round clock on small screens.
	panel.Position = UDim2.new(0.5, 0, 0, math.max(62, size.Y * 0.11, if portrait then size.X * 0.18 else 0))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(positionPanel)
positionPanel()
Ui.create("UIStroke", { Color = GOLD, Thickness = 2, Parent = panel })

local function label(y: number, size: number, weight: Enum.Font): TextLabel
	return Ui.create("TextLabel", {
		Position = UDim2.fromOffset(14, y),
		Size = UDim2.fromOffset(BAR_WIDTH, size + 4),
		BackgroundTransparency = 1,
		FontFace = Font.fromEnum(weight),
		TextSize = size,
		TextColor3 = TEXT,
		Parent = panel,
	})
end
local title, hint = label(8, 22, Enum.Font.GothamBold), label(64, 17, Enum.Font.GothamMedium)
hint.TextScaled = true
hint.TextWrapped = false
Instance.new("UITextSizeConstraint", hint).MaxTextSize = 17
local track = Ui.box(panel, 14, 40, BAR_WIDTH, 18, EMPTY, 5)
local fill = Ui.box(track, 0, 0, BAR_WIDTH, 18, GOOD, 5)

-- A faint outline of the thief's own character, only on their own screen: Highlights are local to the client that
-- creates them. Present only while posed and well blended in during a round.
local silhouette: Highlight? = nil

local function updateSilhouette()
	local score = player:GetAttribute("BlendScore")
	local character = player.Character
	local wanted = character ~= nil
		and workspace:GetAttribute("RoundState") == "InGame"
		and typeof(score) == "number"
		and score >= CAMOUFLAGED_AT
		and player:GetAttribute("BlendAligned") == true
	if not wanted then
		if silhouette then
			silhouette:Destroy()
			silhouette = nil
		end
		return
	end
	if silhouette and silhouette.Parent ~= character then
		silhouette:Destroy()
		silhouette = nil
	end
	if not silhouette then
		silhouette = Ui.create("Highlight", {
			Name = "BlendSilhouette",
			FillTransparency = 1,
			OutlineTransparency = 0.75,
			OutlineColor = GOOD,
			DepthMode = Enum.HighlightDepthMode.Occluded,
			Adornee = character,
			Parent = character,
		})
	end
end

-- Which way a thief in a statue's place still has to turn.
local function turnText(): string
	local turn = player:GetAttribute("BlendTurn") or 0
	local text = if turn > 0 then "◀ Turn left" else "Turn right ▶"
	return if math.abs(turn) <= NEARLY then `{text}, a little more` else text
end

local function update()
	updateSilhouette()
	local score = player:GetAttribute("BlendScore")
	local message = player:GetAttribute("BlendMessage")
	gui.Enabled = score ~= nil or message ~= nil
	track.Visible = score ~= nil
	-- A message has the panel to itself, and the longer ones need two lines.
	title.TextWrapped = score == nil
	title.Size = UDim2.fromOffset(BAR_WIDTH, if score then 26 else 76)
	if not score then
		title.Text = message or ""
		hint.Text = ""
		return
	end
	title.Text = `BLEND SCORE: {math.ceil(score)}%`
	fill.Size = UDim2.fromScale(score / 100, 1)
	fill.BackgroundColor3 = BAD:Lerp(GOOD, score / 100)
	local mode = player:GetAttribute("BlendMode") or "Prop"
	local aligned = player:GetAttribute("BlendAligned")
	if player.Character and player.Character:GetAttribute("Taunting") then
		title.Text = "WAVING"
		hint.Text = "The beam can catch you until the wave ends."
		fill.BackgroundColor3 = BAD
	elseif mode == "Takeover" and player:GetAttribute("BlendLocked") then
		title.Text = `✓ LOCKED IN   {math.ceil(score)}%`
		fill.BackgroundColor3 = GOOD
		hint.Text = "Stay still. 2 seconds in the beam, or an accusation, catches you."
	elseif mode == "Takeover" and player:GetAttribute("BlendPoseMatch") == false then
		local key = Keys.Get("ThiefInput", "NextPose")
		hint.Text = if aligned then `[{key}] Change pose to lock in` else `[{key}] Change pose  ·  {turnText()}`
	elseif not aligned then
		hint.Text = if mode == "Takeover" then turnText() else UNDER_TEXT[mode] or UNDER_TEXT.Prop
	elseif mode == "Wall" and (player:GetAttribute("BlendCap") or 100) < BUSY_WALL then
		hint.Text = "Busy wall: you can only blend in so well here"
	elseif player:GetAttribute("CarryWeight") then
		hint.Text = "Blending in. Loot makes you easier to spot."
	else
		hint.Text = "Blending in. Keep your camera still"
	end
end

for _, attribute in
	{ "BlendScore", "BlendAligned", "BlendPoseMatch", "BlendTurn", "BlendMessage", "BlendLocked", "CarryWeight" }
do
	player:GetAttributeChangedSignal(attribute):Connect(update)
end
local function watch(character: Model)
	character:GetAttributeChangedSignal("Taunting"):Connect(update)
end
player.CharacterAdded:Connect(watch)
if player.Character then
	watch(player.Character)
end
game:GetService("UserInputService"):GetPropertyChangedSignal("PreferredInput"):Connect(update)
workspace:GetAttributeChangedSignal("RoundState"):Connect(updateSilhouette)
player.CharacterRemoving:Connect(function()
	if silhouette then
		silhouette:Destroy()
		silhouette = nil
	end
end)
update()
