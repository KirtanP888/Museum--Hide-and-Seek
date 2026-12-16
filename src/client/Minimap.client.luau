--!strict
-- A minimap in the top right corner while a round is running (not in the lobby, the cutscene or when spectating).
-- North (-Z) is up. It shows the floor you are on (tap or click the floor name to lock to the other floor; tap again to
-- go back to following you), you as an arrow that turns with the camera, and one waypoint:
--   Thief: the nearest artifact still on its stand, or the nearest exit while carrying one. Also all exits.
--   Guard: the artifact stands they protect. Exits stay hidden from the guard (so does the breach, see ExitMarkerClient).
-- Tap or click the map (hold Left Alt to free the mouse in first person, or press the MapInput key) for a large one. On
-- the large map a tap drops your own pin, which takes over the waypoint until you tap it again or the round ends. The pin
-- is only on your screen.
-- The only other players it ever draws are the thieves on a guard's map, for the moment a ping lasts (see PingService).
-- Exits and artifacts are read from the CollectionService tags the server places. Markers differ by shape or letter as
-- well as colour: loot is a diamond, an exit a square with an E, your pin a circle with a P, a thief ping a circle with "!".
-- The large map keeps its floor and close buttons in a bar above the map, clear of the room names.
-- Everything you might want to change is in CONFIG.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local MuseumPlan = require(ReplicatedStorage:WaitForChild("MuseumPlan"))

local CONFIG = {
	HeightFraction = 0.24, -- map height as a share of the screen height
	MinHeight = 120, -- pixels, so a phone still gets a readable map
	MaxHeight = 230,
	Margin = 12, -- pixels from the corner
	TopOffset = 0.26, -- share of the screen height from the top: below the thief HUD's time panel
	DisplayOrder = 3, -- below the role guide (4) when collapsed
	LargeDisplayOrder = 20, -- above the HUD while the large map is open
	LargeFraction = 0.8, -- the large map's share of the screen height (and at most 90% of its width)
	TopBar = 48, -- pixels above the large map for its floor and close buttons, taken out of that share
	HintWidth = 420, -- the pin hint only fits the bar when the large map is at least this wide
	PinReach = 22, -- pixels; a tap this close to your pin removes it

	ThiefSeesArtifacts = true,
	ThiefSeesExits = true,
	GuardSeesArtifacts = true,
	GuardSeesExits = false,
	ShowCaption = true, -- the line under the map: "EXIT 84" with an arrow
	OtherFloorTransparency = 0.65, -- markers on the floor you are not looking at

	BackColor = Color3.fromRGB(9, 27, 54),
	BackTransparency = 0.15,
	RoomColor = Color3.fromRGB(28, 61, 99),
	RoomTallColor = Color3.fromRGB(63, 67, 116), -- the atrium and other rooms that rise through both floors
	RoomHereColor = Color3.fromRGB(12, 116, 135), -- the room you are standing in
	RoomLine = Color3.fromRGB(156, 193, 222),
	RouteTransparency = 0.3, -- the line from you to the waypoint
	LargeMarkerScale = 1.6, -- markers are this much bigger on the large map
	SelfColor = Color3.fromRGB(255, 255, 255),
	ArtifactColor = Color3.fromRGB(255, 205, 70),
	SpecialColor = Color3.fromRGB(105, 246, 255),
	ExitColor = Color3.fromRGB(70, 220, 120),
	WaypointColor = Color3.fromRGB(255, 185, 69),
	PingColor = Color3.fromRGB(255, 55, 55),
	PingSize = 16, -- pixels
	Font = Enum.Font.GothamBold,

	RefreshTime = 0.25, -- seconds between looking for new stands and exits
	DrawTime = 1 / 20, -- seconds between redraws; every frame is more than a small map needs
	StandHome = 8, -- studs; an artifact further than this from its stand has been picked up
}

local ARROWS = { "↑", "↗", "→", "↘", "↓", "↙", "←", "↖" }

local localPlayer = Players.LocalPlayer
local half = MuseumPlan.HalfSize
local planWidth, planHeight = half.X * 2, half.Y * 2
local groundY = MuseumPlan.Origin.Position.Y

-- Interface -------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "Minimap"
gui.ResetOnSpawn = false
gui.DisplayOrder = CONFIG.DisplayOrder
gui.Enabled = false

-- Keep the guide and HUD from showing through room names on the expanded plan.
local backdrop = Instance.new("Frame")
backdrop.Name = "MapBackdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = CONFIG.BackColor
backdrop.BackgroundTransparency = 0.12
backdrop.BorderSizePixel = 0
backdrop.Active = true
backdrop.Visible = false
backdrop.ZIndex = 0
backdrop.Parent = gui

local panel = Instance.new("Frame")
panel.BackgroundColor3 = CONFIG.BackColor
panel.BackgroundTransparency = CONFIG.BackTransparency
panel.BorderSizePixel = 0
panel.Parent = gui
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 8)
panelCorner.Parent = panel
local trim = Instance.new("UIStroke")
trim.Color = Color3.fromRGB(255, 209, 112)
trim.Parent = panel

-- Keep text outside the plan so it cannot cover a marker against an outer wall.
local map = Instance.new("TextButton") -- a button so it can be tapped or clicked
map.Size = UDim2.fromScale(1, 1)
map.BackgroundTransparency = 1
map.Text = ""
map.AutoButtonColor = false
map.ClipsDescendants = true
map.Parent = panel

type RoomFrame = { frame: Frame, label: TextLabel, storey: number, tall: boolean, room: any }
local roomFrames: { RoomFrame } = {}
for _, room in MuseumPlan.Rooms do
	local frame = Instance.new("Frame")
	frame.Position = UDim2.fromScale((room.X0 + half.X) / planWidth, (room.Z0 + half.Y) / planHeight)
	frame.Size = UDim2.fromScale((room.X1 - room.X0) / planWidth, (room.Z1 - room.Z0) / planHeight)
	frame.BackgroundColor3 = if room.Tall then CONFIG.RoomTallColor else CONFIG.RoomColor
	frame.BorderSizePixel = 0
	frame.Parent = map
	local line = Instance.new("UIStroke")
	line.Color = CONFIG.RoomLine
	line.Thickness = 1
	line.Transparency = 0.2
	line.Parent = frame
	-- The room's name, only on the large map where there is space for it.
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.9, 0.9)
	label.Position = UDim2.fromScale(0.05, 0.05)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.Text = room.Title
	label.TextScaled = true
	label.TextWrapped = true
	label.TextColor3 = Color3.fromRGB(205, 214, 235)
	label.TextTransparency = 0
	label.Visible = false
	label.Parent = frame
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 6
	limit.MaxTextSize = 15
	limit.Parent = label
	table.insert(
		roomFrames,
		{ frame = frame, label = label, storey = room.Storey, tall = room.Tall == true, room = room }
	)
end

local function createLabel(size: number, position: UDim2, anchor: Vector2): TextLabel
	local label = Instance.new("TextLabel")
	label.AnchorPoint = anchor
	label.Position = position
	label.Size = UDim2.fromOffset(120, size + 4)
	label.BackgroundTransparency = 1
	label.Font = CONFIG.Font
	label.TextSize = size
	label.TextColor3 = Color3.fromRGB(235, 238, 245)
	label.TextStrokeTransparency = 0.5
	label.ZIndex = 10
	label.Parent = panel
	return label
end
local floorButton = Instance.new("TextButton")
floorButton.Position = UDim2.fromOffset(4, 4)
floorButton.BackgroundColor3 = Color3.fromRGB(21, 61, 111)
floorButton.BackgroundTransparency = 0
floorButton.BorderSizePixel = 0
floorButton.Font = CONFIG.Font
floorButton.TextScaled = true
Instance.new("UITextSizeConstraint", floorButton).MaxTextSize = 14
floorButton.TextColor3 = Color3.fromRGB(255, 220, 148)
floorButton.ZIndex = 10
floorButton.Parent = panel
local floorCorner = Instance.new("UICorner")
floorCorner.CornerRadius = UDim.new(0, 6)
floorCorner.Parent = floorButton
local caption = createLabel(14, UDim2.new(0.5, 0, 1, 2), Vector2.new(0.5, 0))
caption.BackgroundColor3 = CONFIG.BackColor
caption.BackgroundTransparency = 0.08
Instance.new("UICorner", caption).CornerRadius = UDim.new(0, 6)
caption.TextColor3 = CONFIG.WaypointColor
caption.TextScaled = true -- shrinks "LOOT 119 (UPSTAIRS)" to fit the map on a phone (T95)
local captionSize = Instance.new("UITextSizeConstraint")
captionSize.MaxTextSize = 16
captionSize.MinTextSize = 9
captionSize.Parent = caption
caption.Size = UDim2.new(1, 0, 0, 22)
caption.TextStrokeTransparency = 0.2
local toggleAction = ReplicatedStorage:WaitForChild("MapInput"):WaitForChild("Toggle") :: InputAction
local keyHint = createLabel(12, UDim2.new(1, -4, 0, -24), Vector2.new(1, 0))
keyHint.Size = UDim2.fromOffset(20, 16)
keyHint.Text = `[{(toggleAction:WaitForChild("Keyboard") :: InputBinding).KeyCode.Name}]`

local selfDisc = Instance.new("Frame") -- a pale disc under your arrow so it reads on any room colour
selfDisc.AnchorPoint = Vector2.new(0.5, 0.5)
selfDisc.Size = UDim2.fromOffset(22, 22)
selfDisc.BackgroundColor3 = Color3.fromRGB(30, 36, 52)
selfDisc.BackgroundTransparency = 0.2
selfDisc.BorderSizePixel = 0
selfDisc.ZIndex = 7
selfDisc.Parent = map
local selfDiscCorner = Instance.new("UICorner")
selfDiscCorner.CornerRadius = UDim.new(1, 0)
selfDiscCorner.Parent = selfDisc
local selfDiscLine = Instance.new("UIStroke")
selfDiscLine.Color = CONFIG.SelfColor
selfDiscLine.Thickness = 1.5
selfDiscLine.Parent = selfDisc

local selfArrow = Instance.new("TextLabel")
selfArrow.AnchorPoint = Vector2.new(0.5, 0.5)
selfArrow.Size = UDim2.fromOffset(18, 18)
selfArrow.BackgroundTransparency = 1
selfArrow.Text = "▲"
selfArrow.Font = CONFIG.Font
selfArrow.TextSize = 16
selfArrow.TextColor3 = CONFIG.SelfColor
selfArrow.TextStrokeTransparency = 0.3
selfArrow.ZIndex = 9
selfArrow.Parent = map

local route = Instance.new("Frame") -- the line from you to the waypoint
route.AnchorPoint = Vector2.new(0.5, 0.5)
route.BackgroundColor3 = CONFIG.WaypointColor
route.BackgroundTransparency = CONFIG.RouteTransparency
route.BorderSizePixel = 0
route.ZIndex = 4
route.Visible = false
route.Parent = map

local ring = Instance.new("Frame") -- around the waypoint
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Size = UDim2.fromOffset(20, 20)
ring.BackgroundColor3 = CONFIG.WaypointColor
ring.BackgroundTransparency = 0.7
ring.ZIndex = 7
ring.Visible = false
ring.Parent = map
local ringCorner = Instance.new("UICorner")
ringCorner.CornerRadius = UDim.new(1, 0)
ringCorner.Parent = ring
local ringLine = Instance.new("UIStroke")
ringLine.Color = CONFIG.WaypointColor
ringLine.Thickness = 2.5
ringLine.Parent = ring

local tag = Instance.new("TextLabel") -- "LOOT 131" beside the waypoint, on the map itself
tag.AnchorPoint = Vector2.new(0.5, 1)
tag.Size = UDim2.fromOffset(86, 16)
tag.BackgroundColor3 = CONFIG.BackColor
tag.BackgroundTransparency = 0.25
tag.BorderSizePixel = 0
tag.Font = CONFIG.Font
tag.TextSize = 12
tag.TextColor3 = CONFIG.WaypointColor
tag.ZIndex = 10
tag.Visible = false
tag.Parent = map
local tagCorner = Instance.new("UICorner")
tagCorner.CornerRadius = UDim.new(0, 4)
tagCorner.Parent = tag

-- Large map and pin -----------------------------------------------------------

-- Modal frees the mouse for a guard, who is locked in first person, while the large map is open.
local closeButton = Instance.new("TextButton")
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -4, 0, 4)
closeButton.Size = UDim2.fromOffset(44, 44)
closeButton.BackgroundColor3 = Color3.fromRGB(157, 47, 68)
closeButton.BorderSizePixel = 0
closeButton.Font = CONFIG.Font
closeButton.Text = "X"
closeButton.TextSize = 22
closeButton.TextColor3 = CONFIG.SelfColor
closeButton.Modal = true
closeButton.Visible = false
closeButton.ZIndex = 11
closeButton.Parent = panel

local pinHint = createLabel(12, UDim2.new(0.5, 58, 0, -(CONFIG.TopBar + 4) / 2), Vector2.new(0.5, 0.5))
pinHint.Text = "Tap to drop or remove a pin"
pinHint.Size = UDim2.fromOffset(180, 18)
pinHint.Visible = false

local pinDot = Instance.new("Frame")
pinDot.AnchorPoint = Vector2.new(0.5, 0.5)
pinDot.Size = UDim2.fromOffset(12, 12)
pinDot.BackgroundColor3 = CONFIG.WaypointColor
pinDot.BorderSizePixel = 0
pinDot.ZIndex = 6
pinDot.Visible = false
pinDot.Parent = map
local pinCorner = Instance.new("UICorner")
pinCorner.CornerRadius = UDim.new(1, 0)
pinCorner.Parent = pinDot
local pinLine = Instance.new("UIStroke")
pinLine.Color = CONFIG.SelfColor
pinLine.Thickness = 2
pinLine.Parent = pinDot

-- A letter or sign on a marker, so it can be told apart without its colour.
local function glyph(parent: GuiObject, text: string): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = CONFIG.Font
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(8, 10, 16)
	label.ZIndex = parent.ZIndex
	label.Parent = parent
	return label
end
glyph(pinDot, "P")

local large = false
local pin: Vector3? = nil

local notice = Instance.new("TextLabel")
notice.AnchorPoint = Vector2.new(0.5, 0)
notice.ZIndex = 11
notice.Size = UDim2.new(1, 0, 0, 24)
notice.BackgroundColor3 = CONFIG.BackColor
notice.BackgroundTransparency = 0
notice.Font = CONFIG.Font
notice.TextScaled = true
notice.TextWrapped = false
Instance.new("UITextSizeConstraint", notice).MaxTextSize = 15
notice.TextColor3 = CONFIG.PingColor
notice.Visible = false
notice.Parent = panel
local noticeCorner = Instance.new("UICorner")
noticeCorner.CornerRadius = UDim.new(0, 8)
noticeCorner.Parent = notice

local function layout()
	local viewport = gui.AbsoluteSize
	if viewport.X <= 0 or viewport.Y <= 0 then
		return
	end
	local short = viewport.Y <= 450 and not large
	local portrait = viewport.X < viewport.Y and viewport.X < 600
	local keyboard = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	local height =
		math.clamp(math.min(viewport.Y, viewport.X) * CONFIG.HeightFraction, CONFIG.MinHeight, CONFIG.MaxHeight)
	-- Reserve space for the touch actions below and the floor button above.
	if short then
		height = math.clamp(viewport.Y - 230, 68, CONFIG.MinHeight)
	end
	if large then
		local space = math.max(1, viewport.Y - CONFIG.TopBar - 56)
		height = math.min(space, viewport.Y * CONFIG.LargeFraction, viewport.X * 0.9 * planHeight / planWidth)
	end
	local width = math.floor(height * planWidth / planHeight)
	panel.Size = UDim2.fromOffset(width, height)
	panel.AnchorPoint = if large then Vector2.new(0.5, 0.5) else Vector2.new(1, 0)
	panel.Position = if large
		then UDim2.new(0.5, 0, 0.5, (CONFIG.TopBar - 50) / 2)
		elseif short then UDim2.new(1, -CONFIG.Margin, 0, 32)
		elseif portrait then UDim2.new(1, -CONFIG.Margin, 0, 82)
		else UDim2.new(1, -CONFIG.Margin, CONFIG.TopOffset, 0)
	-- Put pings in the header if there is no room below the caption.
	notice.Position = if short then UDim2.new(0.5, 0, 0, -28) else UDim2.new(0.5, 0, 1, 26)
	floorButton.Position = if large then UDim2.fromOffset(0, -CONFIG.TopBar) else UDim2.fromOffset(0, -30)
	closeButton.Position = if large then UDim2.new(1, 0, 0, -CONFIG.TopBar) else UDim2.new(1, -4, 0, 4)
	keyHint.Visible = not large and keyboard and width >= 130
	local floorWidth = if large then math.min(160, width - 50) else width - (if keyHint.Visible then 30 else 0)
	floorButton.Size = UDim2.fromOffset(math.max(1, floorWidth), if large then 44 else 28)
	backdrop.Visible = large
	gui.DisplayOrder = if large then CONFIG.LargeDisplayOrder else CONFIG.DisplayOrder
	closeButton.Visible = large
	pinHint.Visible = large and width >= CONFIG.HintWidth
	for _, room in roomFrames do
		room.label.Visible = large
	end
end

local function setLarge(value: boolean)
	large = value
	panel.Visible = true
	layout()
end
closeButton.Activated:Connect(function()
	setLarge(false)
end)
layout()
local camera = workspace.CurrentCamera :: Camera
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)

-- Markers ---------------------------------------------------------------------

local function toMap(position: Vector3): UDim2
	return UDim2.fromScale((position.X + half.X) / planWidth, (position.Z + half.Y) / planHeight)
end

local function storeyOf(position: Vector3): number
	return if position.Y > groundY + MuseumPlan.Storey / 2 then 1 else 0
end

-- A hollow diamond leaves the player arrow and any ping at the same spot readable.
-- Use the replicated position even when the crown or its carrier has streamed out.
local special = Instance.new("Frame")
special.Name = "SpecialMarker"
special.AnchorPoint = Vector2.new(0.5, 0.5)
special.BackgroundTransparency = 1
special.Rotation = 45
special.ZIndex = 8
special.Visible = false
special.Parent = map
local edge = Instance.new("UIStroke")
edge.Color = CONFIG.SpecialColor
edge.Thickness = 2.5
edge.Parent = special

local specialTag = Instance.new("TextLabel")
specialTag.Name = "SpecialCaption"
specialTag.AnchorPoint = Vector2.new(0.5, 0.5)
specialTag.BackgroundColor3 = CONFIG.SpecialColor
specialTag.BorderSizePixel = 0
specialTag.Font = CONFIG.Font
specialTag.TextColor3 = CONFIG.BackColor
specialTag.ZIndex = 10
specialTag.Visible = false
specialTag.Parent = map
Instance.new("UICorner", specialTag).CornerRadius = UDim.new(0, 4)

local function drawSpecial(shown: number, scale: number)
	local position = workspace:GetAttribute("SpecialLootPosition")
	special.Visible = position ~= nil
	specialTag.Visible = special.Visible
	if not position then
		return
	end
	local at = toMap(position)
	local size = map.AbsoluteSize
	local x, y = at.X.Scale * size.X, at.Y.Scale * size.Y
	local floor = storeyOf(position)
	local side = if size.Y < 120 then 12 else 16 * scale
	local inset = math.min(side * 0.75 + 2, size.X / 2, size.Y / 2)
	x = math.clamp(x, inset, size.X - inset)
	y = math.clamp(y, inset, size.Y - inset)
	special.Position = UDim2.fromOffset(x, y)
	special.Size = UDim2.fromOffset(side, side)
	edge.Transparency = if floor == shown then 0 else 0.4
	specialTag.Text = if floor == shown then "SPECIAL" elseif floor > shown then "SPECIAL ↑" else "SPECIAL ↓"
	specialTag.TextSize = 10 * scale
	local width = math.min(66 * scale, size.X)
	specialTag.Size = UDim2.fromOffset(width, 15 * scale)
	-- Keep the name inside the map, below a north-wall target and above a south-wall one.
	local labelY = if y + 32 * scale < size.Y then y + 22 * scale else y - 22 * scale
	specialTag.Position = UDim2.fromOffset(math.clamp(x, width / 2, size.X - width / 2), labelY)
end

type Marker = { frame: Frame, target: BasePart, kind: string }
local markers: { [BasePart]: Marker } = {}

local function createMarker(target: BasePart, kind: string): Marker
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BorderSizePixel = 0
	frame.ZIndex = 5
	if kind == "Artifact" then
		frame.Rotation = 45
		frame.BackgroundColor3 = CONFIG.ArtifactColor
	else
		frame.BackgroundColor3 = CONFIG.ExitColor
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 3)
		corner.Parent = frame
	end
	if kind == "Exit" then
		glyph(frame, "E")
	end
	local outline = Instance.new("UIStroke") -- a dark edge so a marker reads on any room colour
	outline.Color = Color3.fromRGB(8, 10, 16)
	outline.Thickness = 1.5
	outline.Parent = frame
	frame.Parent = map
	return { frame = frame, target = target, kind = kind }
end

local function isHome(stand: BasePart): boolean
	local model = stand:FindFirstChildOfClass("Model")
	return model ~= nil and (model:GetPivot().Position - stand.Position).Magnitude < CONFIG.StandHome
end

local function getMode(): string?
	if workspace:GetAttribute("RoundState") ~= "InGame" then
		return nil -- lobby, cutscene, round over
	end
	local team = localPlayer.Team
	return if team and (team.Name == "Thieves" or team.Name == "Guards") then team.Name else nil
end

-- Everything that should be on the map right now, by part.
local function wanted(mode: string): { [BasePart]: string }
	local result = {}
	local artifacts = if mode == "Thieves" then CONFIG.ThiefSeesArtifacts else CONFIG.GuardSeesArtifacts
	local exits = if mode == "Thieves" then CONFIG.ThiefSeesExits else CONFIG.GuardSeesExits
	if artifacts then
		for _, stand in CollectionService:GetTagged("ArtifactStand") do
			if stand:IsA("BasePart") and not stand:GetAttribute("SpecialLoot") and isHome(stand) then
				result[stand] = "Artifact"
			end
		end
		for _, dropped in CollectionService:GetTagged("DroppedLoot") do
			if dropped:IsA("BasePart") then
				result[dropped] = "Artifact"
			end
		end
	end
	if exits then
		for _, exit in CollectionService:GetTagged("ThiefExit") do
			if exit:IsA("BasePart") then
				result[exit] = "Exit"
			end
		end
	end
	return result
end

local function refresh(mode: string)
	local list = wanted(mode)
	for part, marker in markers do
		if list[part] ~= marker.kind or not part:IsDescendantOf(workspace) then
			marker.frame:Destroy()
			markers[part] = nil
		end
	end
	for part, kind in list do
		if not markers[part] then
			markers[part] = createMarker(part, kind)
		end
	end
end

-- Per frame ---------------------------------------------------------------------

local floorOverride: number? = nil -- nil follows the player

local function shownStorey(): number
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return floorOverride or (if root then storeyOf(root.Position) else 0)
end

floorButton.Activated:Connect(function()
	-- first tap locks the other floor, the next goes back to following
	floorOverride = if floorOverride == nil then 1 - shownStorey() else nil
end)

map.Activated:Connect(function(input: InputObject)
	if not large then
		setLarge(true)
		return
	end
	local offset = Vector2.new(input.Position.X, input.Position.Y) - map.AbsolutePosition
	local share = offset / map.AbsoluteSize
	if share.X < 0 or share.X > 1 or share.Y < 0 or share.Y > 1 then
		return -- activated without a pointer, e.g. with a gamepad
	end
	if pin then
		local pinShare = Vector2.new((pin.X + half.X) / planWidth, (pin.Z + half.Y) / planHeight)
		if (pinShare * map.AbsoluteSize - offset).Magnitude < CONFIG.PinReach then
			pin = nil
			return
		end
	end
	pin = Vector3.new(
		share.X * planWidth - half.X,
		groundY + shownStorey() * MuseumPlan.Storey + 3,
		share.Y * planHeight - half.Y
	)
end)

-- In first person the mouse is locked to the screen's centre, so the small map cannot be clicked. Holding the key below
-- frees the cursor (an invisible Modal button does it, like the large map's close button) so the map, its floor button
-- and the pin can be clicked, and releasing it locks the mouse again.
local FREE_CURSOR_KEY = Enum.KeyCode.LeftAlt
local cursorFree = Instance.new("TextButton")
cursorFree.Name = "FreeCursor"
cursorFree.Size = UDim2.fromOffset(1, 1)
cursorFree.BackgroundTransparency = 1
cursorFree.Text = ""
cursorFree.Modal = true
cursorFree.Visible = false
cursorFree.Parent = gui
UserInputService.InputBegan:Connect(function(input: InputObject)
	if input.KeyCode == FREE_CURSOR_KEY and gui.Enabled then
		cursorFree.Visible = true
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.KeyCode == FREE_CURSOR_KEY then
		cursorFree.Visible = false
	end
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled then
		cursorFree.Visible = false
	end
end)

toggleAction.Pressed:Connect(function()
	if gui.Enabled and not localPlayer:GetAttribute("TabletOpen") then -- the tablet has its own map
		setLarge(not large)
	end
end)

-- Thief pings -------------------------------------------------------------------

local pingSound = Instance.new("Sound")
pingSound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
pingSound.Parent = SoundService

local pings = 0

-- `positions` is nil for a thief, who is only warned.
local function showPing(positions: { Vector3 }?, duration: number, text: string?)
	pings += 1
	local this = pings
	notice.Text = text or (if positions then "THIEF SPOTTED" else "POSITION REVEALED")
	notice.Visible = true
	task.delay(duration + 0.5, function()
		if this == pings then
			notice.Visible = false
		end
	end)
	pingSound:Play()
	for _, position in positions or {} do
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = toMap(position)
		dot.Size = UDim2.fromOffset(CONFIG.PingSize, CONFIG.PingSize)
		dot.BackgroundColor3 = CONFIG.PingColor
		dot.BackgroundTransparency = if storeyOf(position) == shownStorey() then 0 else CONFIG.OtherFloorTransparency
		dot.BorderSizePixel = 0
		dot.ZIndex = 9
		dot.Parent = map
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = dot
		local sign = glyph(dot, "!")
		sign.TextColor3 = CONFIG.SelfColor
		sign.TextTransparency = dot.BackgroundTransparency
		TweenService:Create(sign, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			TextTransparency = 1,
		}):Play()
		TweenService:Create(dot, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(CONFIG.PingSize * 2, CONFIG.PingSize * 2),
		}):Play()
		Debris:AddItem(dot, duration)
	end
end
ReplicatedStorage:WaitForChild("ThiefPing").OnClientEvent:Connect(showPing)
-- A motion sensor's sighting goes on the guard's map too, with its name (only those carry one).
ReplicatedStorage:WaitForChild("NoisePing").OnClientEvent:Connect(function(position: Vector3, _, sensor: string?)
	if sensor then
		showPing({ position }, 4, `{sensor} tripped`)
	end
end)

-- The role guide moves when the input type changes, even without a viewport resize.
-- Keep the compact plan out of its way. An explicit map toggle still takes priority.
local function guideCoversMap(): boolean
	local help = gui.Parent and gui.Parent:FindFirstChild("Help")
	local guide = help and help:FindFirstChild("RoleGuide")
	if not (help and help:IsA("ScreenGui") and help.Enabled and guide and guide:IsA("GuiObject") and guide.Visible) then
		return false
	end
	local a, b = panel.AbsolutePosition, guide.AbsolutePosition
	local panelEnd, guideEnd = a + panel.AbsoluteSize, b + guide.AbsoluteSize
	return a.X < guideEnd.X and panelEnd.X > b.X and a.Y - 30 < guideEnd.Y and panelEnd.Y + 24 > b.Y
end

local lastRefresh = 0
local lastDraw = 0
RunService.RenderStepped:Connect(function()
	local mode = getMode()
	-- Equipping the tablet from the large map used to trap its modal button over the feeds.
	local tablet = localPlayer:GetAttribute("TabletOpen") == true
	gui.Enabled = mode ~= nil and not tablet and not localPlayer:GetAttribute("IntroPlaying")
	if tablet and mode then
		if large then
			setLarge(false)
		end
		return -- preserve this round's floor and pin
	end
	if not mode then
		special.Visible = false
		specialTag.Visible = false
		floorOverride = nil
		pin = nil
		if large then
			setLarge(false)
		end
		return
	end
	local now = os.clock()
	if now - lastDraw < CONFIG.DrawTime then
		return
	end
	lastDraw = now
	panel.Visible = large or not guideCoversMap()
	if now - lastRefresh >= CONFIG.RefreshTime then
		lastRefresh = now
		refresh(mode)
	end

	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local shown = shownStorey()
	local floorName = if shown == 0 then "GROUND" else "UPPER"
	local suffix = if floorButton.AbsoluteSize.X >= 122 then " FLOOR" else ""
	floorButton.Text = `{floorName}{suffix} {if floorOverride then "🔒" else "⇅"}`
	local here = if root then root.Position else nil
	for _, room in roomFrames do
		room.frame.Visible = room.tall or room.storey == shown
		local inside = here ~= nil
			and storeyOf(here) == shown
			and here.X >= room.room.X0
			and here.X <= room.room.X1
			and here.Z >= room.room.Z0
			and here.Z <= room.room.Z1
		room.frame.BackgroundColor3 = if inside
			then CONFIG.RoomHereColor
			elseif room.tall then CONFIG.RoomTallColor
			else CONFIG.RoomColor
	end
	local scale = if large then CONFIG.LargeMarkerScale else 1
	drawSpecial(shown, scale)

	selfArrow.Visible = root ~= nil
	selfDisc.Visible = root ~= nil
	local nearest: Marker?, nearestDistance = nil, math.huge
	local carrying = localPlayer:GetAttribute("Carrying") ~= nil
	if root then
		selfArrow.Position = toMap(root.Position)
		selfDisc.Position = selfArrow.Position
		selfDisc.BackgroundTransparency = if storeyOf(root.Position) == shown then 0.2 else 0.7
		selfDisc.Size = UDim2.fromOffset(22 * scale, 22 * scale)
		selfArrow.Size = UDim2.fromOffset(18 * scale, 18 * scale)
		selfArrow.TextSize = 16 * scale
		selfArrow.TextTransparency = if storeyOf(root.Position) == shown then 0 else CONFIG.OtherFloorTransparency
		local look = camera.CFrame.LookVector
		selfArrow.Rotation = math.deg(math.atan2(look.X, -look.Z))
	end
	for part, marker in markers do
		local at = toMap(part.Position)
		marker.frame.Position = at
		-- Exits sit on the outer wall: anchor them inwards there, so the map's edge does not cut them in half.
		local function inward(share: number): number
			return if share < 0.03 then 0 elseif share > 0.97 then 1 else 0.5
		end
		marker.frame.AnchorPoint = Vector2.new(inward(at.X.Scale), inward(at.Y.Scale))
		local base = if marker.kind == "Artifact" then 10 else 14
		marker.frame.Size = UDim2.fromOffset(base * scale, base * scale)
		marker.frame.BackgroundTransparency = if storeyOf(part.Position) == shown
			then 0
			else CONFIG.OtherFloorTransparency
		-- Waypoint: thieves go for an exit while carrying, else the nearest artifact. Guards get none without a pin.
		local wantsKind = if carrying then "Exit" else "Artifact"
		if mode == "Thieves" and root and marker.kind == wantsKind then
			local distance = (part.Position - root.Position).Magnitude
			if distance < nearestDistance then
				nearest, nearestDistance = marker, distance
			end
		end
	end

	pinDot.Visible = pin ~= nil
	local target: Vector3? = nil
	local targetName = "PIN"
	if pin then
		pinDot.Position = toMap(pin)
		pinDot.BackgroundTransparency = if storeyOf(pin) == shown then 0 else CONFIG.OtherFloorTransparency
		target = pin
	elseif nearest then
		target = nearest.target.Position
		targetName = if nearest.kind == "Exit" then "EXIT" else "LOOT"
	end

	ring.Visible = target ~= nil
	tag.Visible = large and target ~= nil and root ~= nil
	caption.Visible = CONFIG.ShowCaption and target ~= nil and root ~= nil
	route.Visible = false
	if target then
		ring.Position = toMap(target)
		local pulse = (22 + 6 * math.sin(now * 6)) * scale
		ring.Size = UDim2.fromOffset(pulse, pulse)
	end
	if target and root then
		local offset = target - root.Position
		local look = camera.CFrame.LookVector
		local relative = math.atan2(offset.X, -offset.Z) - math.atan2(look.X, -look.Z)
		local arrow = ARROWS[math.round(relative / (math.pi / 4)) % 8 + 1]
		local distance = math.round(offset.Magnitude)
		-- Another floor: say so, since the line on this floor's map would point at the wrong place.
		local floorNote = ""
		if storeyOf(target) ~= storeyOf(root.Position) then
			local upstairs = storeyOf(target) == 1
			if panel.AbsoluteSize.X < 145 then
				floorNote = if upstairs then " • UP" else " • DOWN"
			else
				floorNote = if upstairs then " (UPSTAIRS)" else " (DOWNSTAIRS)"
			end
		end
		caption.Text = `{arrow} {targetName} {distance}{floorNote}`
		tag.Text = `{targetName} {distance}`
		tag.Size = UDim2.fromOffset(86 * scale, 16 * scale)
		tag.TextSize = 12 * scale
		local mapSize = map.AbsoluteSize
		local from = Vector2.new(selfArrow.Position.X.Scale * mapSize.X, selfArrow.Position.Y.Scale * mapSize.Y)
		local goal = ring.Position
		local to = Vector2.new(goal.X.Scale * mapSize.X, goal.Y.Scale * mapSize.Y)
		if large then
			-- The tag is bottom-centred. Flip it below a waypoint along the north wall.
			local halfWidth = math.min(mapSize.X / 2, tag.Size.X.Offset / 2 + 2)
			local y = if to.Y < 32 * scale then to.Y + 32 * scale else to.Y - 14 * scale
			tag.Position = UDim2.fromOffset(math.clamp(to.X, halfWidth, mapSize.X - halfWidth), y)
		end
		if storeyOf(target) == shown and storeyOf(root.Position) == shown then
			local delta = to - from
			route.Visible = delta.Magnitude > 6
			route.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
			route.Size = UDim2.fromOffset(delta.Magnitude, 3 * scale)
			route.Rotation = math.deg(math.atan2(delta.Y, delta.X))
		end
	end
end)

gui.Parent = localPlayer:WaitForChild("PlayerGui")
