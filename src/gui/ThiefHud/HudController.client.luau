--!strict
-- The thief's HUD, shown while the player is on the Thieves team, and the guard's one stamina bar. It only displays
-- state owned elsewhere:
-- "Stamina", "CarryValue", "CarryWeight" and "GuardCloseness" on the player, "Pose" on the character and the
-- "MoneyEscaped" and "MoneyNeeded" quota on Workspace. RoundClient owns the clock.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Loot = require(ReplicatedStorage:WaitForChild("Loot"))
local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

local MAX_STAMINA = 100
local SEGMENTS = 8
local SWEEP = 250 -- degrees the gauge covers, centred on the top
local SEGMENT_GAP = 3
local CENTER = Vector2.new(350, 150)
local RADIUS = 118
local HOTBAR_HEIGHT = 70 -- pixels

-- The shop's museum look: sapphire felt, brass trim, cream text.
local FONT = Font.fromEnum(Enum.Font.GothamBold)
local TEXT = Color3.fromRGB(255, 247, 224)
local ACCENT = "#FFD06C"
local PANEL = Color3.fromRGB(15, 34, 52)
local GOLD = Color3.fromRGB(255, 208, 108)
local EMPTY = Color3.fromRGB(24, 52, 79)
local GAUGE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 81, 151)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(86, 140, 200)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(222, 190, 110)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 208, 108)),
})

local gui = script.Parent :: ScreenGui
local player = Players.LocalPlayer

-- Interface ------------------------------------------------------------------

local function anchored(x: number, y: number, size: Vector2): Frame
	local frame = Ui.create("Frame", {
		AnchorPoint = Vector2.new(x, y),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	return frame
end

-- A panel that comes to a point on one side. Returns its text.
local function pointedPanel(
	parent: Frame,
	x: number,
	y: number,
	w: number,
	h: number,
	side: "Left" | "Right"
): TextLabel
	local tip = h / 2
	local flat = Ui.box(parent, if side == "Left" then x + tip else x, y, w - tip, h, PANEL)
	local point = Ui.box(parent, 0, 0, h / math.sqrt(2), h / math.sqrt(2), PANEL)
	point.AnchorPoint = Vector2.new(0.5, 0.5)
	point.Position = UDim2.fromOffset(if side == "Left" then x + tip else x + w - tip, y + tip)
	point.Rotation = 45
	local near, far = if side == "Left" then x + w else x, if side == "Left" then x else x + w
	local shoulder = if side == "Left" then x + tip else x + w - tip
	Ui.line(parent, {
		Vector2.new(near, y),
		Vector2.new(shoulder, y),
		Vector2.new(far, y + tip),
		Vector2.new(shoulder, y + h),
		Vector2.new(near, y + h),
	}, GOLD, 2, true)
	return Ui.create("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextSize = 22,
		TextWrapped = false,
		TextColor3 = TEXT,
		RichText = true,
		ZIndex = 2,
		Parent = flat,
	})
end

local topLeft = anchored(0, 0, Vector2.new(360, 200))
topLeft.Position = UDim2.fromOffset(0, 40) -- under Roblox's own top-left icons, which covered the loot panel
local artifacts = pointedPanel(topLeft, 24, 12, 300, 50, "Right")
local bag = Ui.box(topLeft, 24, 72, 66, 54, PANEL)
Ui.create("UIStroke", { Color = GOLD, Thickness = 2, Parent = bag })
local SACK = Color3.fromRGB(190, 150, 112)
Ui.box(bag, 19, 20, 28, 27, SACK, 12)
Ui.box(bag, 26, 12, 14, 12, SACK, 3)
Ui.box(bag, 22, 8, 22, 6, SACK, 3)
Ui.box(bag, 26, 17, 14, 3, GOLD)
local bagText = Ui.create("TextLabel", { -- what the thief carries: its value, and its weight against the limit
	Position = UDim2.fromOffset(98, 72),
	Size = UDim2.fromOffset(250, 54),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextScaled = true,
	TextWrapped = false,
	TextColor3 = TEXT,
	TextXAlignment = Enum.TextXAlignment.Left,
	RichText = true,
	Parent = topLeft,
})

Instance.new("UITextSizeConstraint", bagText).MaxTextSize = 21

local perkText = pointedPanel(topLeft, 24, 138, 300, 50, "Right") -- the lobby perk: uses left, or what it does
perkText.TextSize = 20 -- "walk past sensors" is cut off at the panels' 22

local topRight = anchored(1, 0, Vector2.new(400, 140))
local objective = pointedPanel(topRight, 36, 12, 340, 50, "Left")

local bottom = anchored(0.5, 1, Vector2.new(700, 286))
local staminaText = pointedPanel(bottom, 0, 206, 350, 50, "Left")
local poseText = pointedPanel(bottom, 350, 206, 350, 50, "Right")
staminaText.Size = UDim2.new(1, -142, 1, 0) -- the gauge covers the inner ends
poseText.Size = UDim2.new(1, -148, 1, 0)
poseText.Position = UDim2.fromOffset(148, 0)
staminaText.TextSize = 17 -- the gauge leaves these labels about 180 px, and the font is wider than Roboto
poseText.TextSize = 17

local disc = Ui.box(bottom, CENTER.X - 142, CENTER.Y - 142, 284, 284, PANEL, 142)
disc.ZIndex = 2
Ui.create("UIStroke", { Color = GOLD, Thickness = 3, Parent = disc })
local DISC_CENTER = Vector2.new(142, 142)
local inner = Ui.box(disc, 46, 46, 192, 192, Color3.fromRGB(9, 22, 35), 96)
Ui.create("UIStroke", { Color = GOLD, Thickness = 1.5, Parent = inner })

local function colorAt(t: number): Color3
	local keypoints = GAUGE.Keypoints
	for i = 2, #keypoints do
		local a, b = keypoints[i - 1], keypoints[i]
		if t <= b.Time then
			return a.Value:Lerp(b.Value, (t - a.Time) / (b.Time - a.Time))
		end
	end
	return keypoints[#keypoints].Value
end

type Segment = { fill: Path2D, from: number, to: number }
local segments: { Segment } = {}
for i = 1, SEGMENTS do
	local from = -SWEEP / 2 + (i - 1) * SWEEP / SEGMENTS + SEGMENT_GAP / 2
	local to = from + SWEEP / SEGMENTS - SEGMENT_GAP
	local track = Ui.path(disc, EMPTY, 30)
	Ui.setArc(track, DISC_CENTER, RADIUS, from, to)
	local fill = Ui.path(disc, colorAt((i - 1) / (SEGMENTS - 1)), 30)
	fill.ZIndex = 2
	segments[i] = { fill = fill, from = from, to = to }
end

-- Status icon: a figure standing like a statue while posing and running otherwise.
local FIGURE = Color3.fromRGB(214, 220, 228)
Ui.box(disc, 133, 60, 18, 21, FIGURE, 9).ZIndex = 3
Ui.box(disc, 129, 84, 26, 48, FIGURE, 8).ZIndex = 3

type Bone = { frame: Frame, length: number }
local function bone(width: number, length: number): Bone
	local frame = Ui.box(disc, 0, 0, width, length, FIGURE, width / 2)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.ZIndex = 3
	return { frame = frame, length = length }
end

-- Hangs a bone from a joint and returns where it ends. Angles are degrees forward (right) of straight down.
local function swing(limb: Bone, joint: Vector2, angle: number): Vector2
	local direction = Vector2.new(math.sin(math.rad(angle)), math.cos(math.rad(angle)))
	local middle = joint + direction * (limb.length / 2 - limb.frame.Size.X.Offset / 2)
	limb.frame.Position = UDim2.fromOffset(middle.X, middle.Y)
	limb.frame.Rotation = -angle
	return joint + direction * (limb.length - limb.frame.Size.X.Offset)
end

type Limb = { upper: Bone, lower: Bone, joint: Vector2, static: { number }, moving: { number } }
local limbs: { Limb } = {
	{
		upper = bone(8, 30),
		lower = bone(8, 29),
		joint = Vector2.new(128, 90),
		static = { -5, -2 },
		moving = { -50, 35 },
	},
	{ upper = bone(8, 30), lower = bone(8, 29), joint = Vector2.new(156, 90), static = { 5, 2 }, moving = { 45, 125 } },
	{
		upper = bone(11, 40),
		lower = bone(10, 40),
		joint = Vector2.new(136, 128),
		static = { -2, 0 },
		moving = { -30, -75 },
	},
	{
		upper = bone(11, 40),
		lower = bone(10, 40),
		joint = Vector2.new(148, 128),
		static = { 2, 0 },
		moving = { 50, -5 },
	},
}

-- Leave the middle 38% for the clock. In portrait the dial can span half the width
-- below the touch buttons. The height limits keep landscape and desktop framing.
Ui.fit(gui, topLeft, Vector2.new(1100, 710))
Ui.fit(gui, topRight, Vector2.new(1250, 710))
Ui.fit(gui, bottom, Vector2.new(1408, 710 / 0.7))

-- A guard tires too (T193) and needs nothing else from this HUD, so they get a plain bar above the tool hotbar.
local guardGui = Ui.create("ScreenGui", {
	Name = "GuardStamina",
	Enabled = false,
	ResetOnSpawn = false,
	Parent = player:WaitForChild("PlayerGui"),
})
local guardBar = Ui.box(guardGui, 0, 0, 220, 18, PANEL, 9)
guardBar.AnchorPoint = Vector2.new(0.5, 1)
guardBar.Position = UDim2.new(0.5, 0, 1, -HOTBAR_HEIGHT - 12)
Ui.create("UIStroke", { Color = GOLD, Thickness = 1.5, Parent = guardBar })
local guardFill = Ui.box(guardBar, 0, 0, 220, 18, GOLD, 9)
local guardText = Ui.create("TextLabel", {
	Position = UDim2.fromOffset(0, -20),
	Size = UDim2.new(1, 0, 0, 18),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = 14,
	TextColor3 = TEXT,
	TextStrokeTransparency = 0.4,
	Text = "STAMINA",
	Parent = guardBar,
})

-- State ----------------------------------------------------------------------

local function updateStamina()
	local fraction = (player:GetAttribute("Stamina") or MAX_STAMINA) / MAX_STAMINA
	for i, segment in segments do
		local filled = math.clamp(fraction * SEGMENTS - (i - 1), 0, 1)
		segment.fill.Visible = filled > 0
		if filled > 0 then
			Ui.setArc(
				segment.fill,
				DISC_CENTER,
				RADIUS,
				segment.from,
				segment.from + (segment.to - segment.from) * filled
			)
		end
	end
	staminaText.Text = `STAMINA: <font color="{ACCENT}">{math.ceil(fraction * 100)}%</font>`
	guardFill.Size = UDim2.fromScale(fraction, 1)
	guardFill.Visible = fraction > 0
	guardText.Text = `STAMINA {math.ceil(fraction * 100)}%`
end

local function updatePose()
	local character = player.Character
	local pose = character and character:GetAttribute("Pose")
	local posing = pose ~= nil
	poseText.Text = `POSE: <font color="{ACCENT}">{if posing then string.upper(pose) else "MOVING"}</font>`
	for _, limb in limbs do
		local angles = if posing then limb.static else limb.moving
		swing(limb.lower, swing(limb.upper, limb.joint, angles[1]), angles[2])
	end
end

local function updateObjectives()
	local escaped, needed = workspace:GetAttribute("MoneyEscaped"), workspace:GetAttribute("MoneyNeeded")
	artifacts.Text = `{if escaped then Loot.money(escaped) else "--"} / {if needed then Loot.money(needed) else "--"}`
	-- Mirror the heartbeat for players playing without sound, without giving away a direction.
	local nearby = (player:GetAttribute("GuardCloseness") or 0) > 0
	objective.Text = if nearby
		then "GUARD NEARBY"
		elseif player:GetAttribute("Carrying") then "FIND AN EXIT"
		else "FIND LOOT"
	objective.TextColor3 = if nearby then Color3.fromRGB(255, 160, 105) else TEXT
end

local function updateBag()
	local value, weight = player:GetAttribute("CarryValue") or 0, player:GetAttribute("CarryWeight") or 0
	local heavy = if Loot.canSprint(weight) then "" else "  WALK ONLY"
	bagText.Text = `{Loot.money(value)}  <font color="{ACCENT}">{weight}/{Loot.MAX_CARRY}</font>{heavy}`
end

-- The thief's perk. An item is a tool named after it, with the attribute "Uses" or "ReadyAt"; a used-up one is destroyed.
local function perkStatus(): string
	local perk = player:GetAttribute("ThiefPerk") or "SilentFootsteps"
	if perk == "SilentFootsteps" then
		return "SILENT: walk past sensors"
	elseif perk == "QuickHands" then
		return "QUICK HANDS: 4x grab"
	end
	local backpack, character = player:FindFirstChildOfClass("Backpack"), player.Character
	local tool = (backpack and backpack:FindFirstChild(perk)) or (character and character:FindFirstChild(perk))
	if perk == "CoinFlip" or perk == "Distraction" then
		local ready = tool and tool:GetAttribute("ReadyAt") or 0
		local wait = math.ceil(ready - workspace:GetServerTimeNow())
		local name = if perk == "CoinFlip" then "COIN" else "NOISE"
		return `{name}: <font color="{ACCENT}">{if wait > 0 then `{wait}s` else "READY"}</font>`
	end
	local name = if perk == "SmokeBomb" then "SMOKE BOMB" else "DECOY"
	return `{name}: <font color="{ACCENT}">{tool and tool:GetAttribute("Uses") or 0} left</font>`
end

task.spawn(function()
	while true do
		if gui.Enabled then
			perkText.Text = perkStatus()
		end
		task.wait(0.2)
	end
end)

-- Roblox's tool hotbar takes the bottom centre of the screen while the thief has a tool.
local function updateLift()
	local backpack, character = player:FindFirstChildOfClass("Backpack"), player.Character
	local hasTool = (backpack and backpack:FindFirstChildOfClass("Tool"))
		or (character and character:FindFirstChildOfClass("Tool"))
	bottom.Position = UDim2.new(0.5, 0, 1, if hasTool then -HOTBAR_HEIGHT else 0)
end

local function watchTools(container: Instance)
	container.ChildAdded:Connect(updateLift)
	container.ChildRemoved:Connect(updateLift)
	updateLift()
end

local function updateRole()
	local thief = player.Team ~= nil and player.Team.Name == "Thieves"
	-- The intro cutscene has the screen to itself.
	local playing = workspace:GetAttribute("RoundState") == "InGame" and not player:GetAttribute("IntroPlaying")
	gui.Enabled = thief and playing
	guardGui.Enabled = player.Team ~= nil and player.Team.Name == "Guards" and playing
	-- The player list sits where the objective panel goes.
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not thief)
end

local function addCharacter(character: Model)
	character:GetAttributeChangedSignal("Pose"):Connect(updatePose)
	updatePose()
	watchTools(character)
end

-- Nothing in the game does damage, so nobody gets a health bar, in any role.
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)

player:GetAttributeChangedSignal("Stamina"):Connect(updateStamina)
for _, attribute in { "MoneyEscaped", "MoneyNeeded" } do
	workspace:GetAttributeChangedSignal(attribute):Connect(updateObjectives)
end
player:GetAttributeChangedSignal("Carrying"):Connect(updateObjectives)
player:GetAttributeChangedSignal("GuardCloseness"):Connect(updateObjectives)
player:GetAttributeChangedSignal("IntroPlaying"):Connect(updateRole)
player:GetAttributeChangedSignal("CarryValue"):Connect(updateBag)
player:GetAttributeChangedSignal("CarryWeight"):Connect(updateBag)
updateBag()
player:GetPropertyChangedSignal("Team"):Connect(updateRole)
workspace:GetAttributeChangedSignal("RoundState"):Connect(updateRole)
updateStamina()
updatePose()
updateObjectives()
updateRole()

player.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then -- replaced on every spawn
		watchTools(child)
	end
end)
watchTools(player:WaitForChild("Backpack"))

player.CharacterAdded:Connect(addCharacter)
if player.Character then
	addCharacter(player.Character)
end
