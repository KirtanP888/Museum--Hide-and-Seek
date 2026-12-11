--!strict
-- A minimap in the top right corner while a round is running (not in the lobby, the cutscene or when spectating).
-- North (-Z) is up. It shows the floor you are on (tap or click it to lock to the other floor; tap again to go back to
-- following you), you as an arrow that turns with the camera, and one waypoint:
--   Thief: the nearest artifact still on its stand, or the nearest exit while carrying one. Also all exits.
--   Guard: the artifact stands they protect. Exits stay hidden from the guard (so does the breach, see ExitMarkerClient).
-- It never draws another player. Exits and artifacts are read from the CollectionService tags the server places.
-- Everything you might want to change is in CONFIG.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MuseumPlan = require(ReplicatedStorage:WaitForChild("MuseumPlan"))

local CONFIG = {
	HeightFraction = 0.24, -- map height as a share of the screen height
	MinHeight = 120, -- pixels, so a phone still gets a readable map
	MaxHeight = 230,
	Margin = 12, -- pixels from the corner
	TopOffset = 0.26, -- share of the screen height from the top: below the thief HUD's health and time panels
	DisplayOrder = 5,

	ThiefSeesArtifacts = true,
	ThiefSeesExits = true,
	GuardSeesArtifacts = true,
	GuardSeesExits = false,
	ShowCaption = true, -- the line under the map: "EXIT 84" with an arrow
	OtherFloorTransparency = 0.65, -- markers on the floor you are not looking at

	BackColor = Color3.fromRGB(10, 13, 20),
	BackTransparency = 0.25,
	RoomColor = Color3.fromRGB(54, 62, 82),
	RoomLine = Color3.fromRGB(132, 142, 166),
	SelfColor = Color3.fromRGB(255, 255, 255),
	ArtifactColor = Color3.fromRGB(255, 205, 70),
	ExitColor = Color3.fromRGB(70, 220, 120),
	WaypointColor = Color3.fromRGB(255, 130, 50),
	Font = Enum.Font.GothamBold,

	RefreshTime = 0.25, -- seconds between looking for new stands and exits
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

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(1, 0)
panel.Position = UDim2.new(1, -CONFIG.Margin, CONFIG.TopOffset, 0)
panel.BackgroundColor3 = CONFIG.BackColor
panel.BackgroundTransparency = CONFIG.BackTransparency
panel.BorderSizePixel = 0
panel.Parent = gui
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 8)
panelCorner.Parent = panel

-- The map fills the panel; the floor label and caption sit on top of it.
local map = Instance.new("TextButton") -- a button so a tap or click can switch floors
map.Size = UDim2.fromScale(1, 1)
map.BackgroundTransparency = 1
map.Text = ""
map.AutoButtonColor = false
map.ClipsDescendants = true
map.Parent = panel

type RoomFrame = { frame: Frame, storey: number, tall: boolean }
local roomFrames: { RoomFrame } = {}
for _, room in MuseumPlan.Rooms do
	local frame = Instance.new("Frame")
	frame.Position = UDim2.fromScale((room.X0 + half.X) / planWidth, (room.Z0 + half.Y) / planHeight)
	frame.Size = UDim2.fromScale((room.X1 - room.X0) / planWidth, (room.Z1 - room.Z0) / planHeight)
	frame.BackgroundColor3 = CONFIG.RoomColor
	frame.BorderSizePixel = 0
	frame.Parent = map
	local line = Instance.new("UIStroke")
	line.Color = CONFIG.RoomLine
	line.Thickness = 1
	line.Parent = frame
	table.insert(roomFrames, { frame = frame, storey = room.Storey, tall = room.Tall == true })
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
local floorLabel = createLabel(12, UDim2.fromOffset(6, 4), Vector2.zero)
floorLabel.TextXAlignment = Enum.TextXAlignment.Left
local caption = createLabel(14, UDim2.new(1, -6, 1, -4), Vector2.new(1, 1))
caption.Size = UDim2.new(1, -12, 0, 18)
caption.AnchorPoint = Vector2.new(1, 1)
caption.TextXAlignment = Enum.TextXAlignment.Right
caption.TextColor3 = CONFIG.WaypointColor

local selfArrow = Instance.new("TextLabel")
selfArrow.AnchorPoint = Vector2.new(0.5, 0.5)
selfArrow.Size = UDim2.fromOffset(18, 18)
selfArrow.BackgroundTransparency = 1
selfArrow.Text = "▲"
selfArrow.Font = CONFIG.Font
selfArrow.TextSize = 16
selfArrow.TextColor3 = CONFIG.SelfColor
selfArrow.TextStrokeTransparency = 0.3
selfArrow.ZIndex = 8
selfArrow.Parent = map

local ring = Instance.new("Frame") -- around the waypoint
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Size = UDim2.fromOffset(20, 20)
ring.BackgroundTransparency = 1
ring.ZIndex = 7
ring.Visible = false
ring.Parent = map
local ringCorner = Instance.new("UICorner")
ringCorner.CornerRadius = UDim.new(1, 0)
ringCorner.Parent = ring
local ringLine = Instance.new("UIStroke")
ringLine.Color = CONFIG.WaypointColor
ringLine.Thickness = 2
ringLine.Parent = ring

local function layout()
	local viewport = (workspace.CurrentCamera :: Camera).ViewportSize
	local height = math.clamp(viewport.Y * CONFIG.HeightFraction, CONFIG.MinHeight, CONFIG.MaxHeight)
	panel.Size = UDim2.fromOffset(height * planWidth / planHeight, height)
end
layout()
local camera = workspace.CurrentCamera :: Camera
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

-- Markers ---------------------------------------------------------------------

local function toMap(position: Vector3): UDim2
	return UDim2.fromScale((position.X + half.X) / planWidth, (position.Z + half.Y) / planHeight)
end

local function storeyOf(position: Vector3): number
	return if position.Y > groundY + MuseumPlan.Storey / 2 then 1 else 0
end

type Marker = { frame: Frame, target: BasePart, kind: string }
local markers: { [BasePart]: Marker } = {}

local function createMarker(target: BasePart, kind: string): Marker
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BorderSizePixel = 0
	frame.ZIndex = 5
	if kind == "Artifact" then
		frame.Size = UDim2.fromOffset(8, 8)
		frame.Rotation = 45
		frame.BackgroundColor3 = CONFIG.ArtifactColor
	else
		frame.Size = UDim2.fromOffset(10, 10)
		frame.BackgroundColor3 = CONFIG.ExitColor
	end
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
			if stand:IsA("BasePart") and isHome(stand) then
				result[stand] = "Artifact"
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
map.Activated:Connect(function()
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local current = floorOverride or (if root then storeyOf(root.Position) else 0)
	-- first tap locks the other floor, the next goes back to following
	floorOverride = if floorOverride == nil then 1 - current else nil
end)

local lastRefresh = 0
RunService.RenderStepped:Connect(function()
	local mode = getMode()
	gui.Enabled = mode ~= nil
	if not mode then
		floorOverride = nil
		return
	end
	local now = os.clock()
	if now - lastRefresh >= CONFIG.RefreshTime then
		lastRefresh = now
		refresh(mode)
	end

	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local shown = floorOverride or (if root then storeyOf(root.Position) else 0)
	floorLabel.Text =
		`{if shown == 0 then "GROUND FLOOR" else "UPPER FLOOR"}{if floorOverride then " (LOCKED)" else ""}`
	for _, room in roomFrames do
		room.frame.Visible = room.tall or room.storey == shown
	end

	selfArrow.Visible = root ~= nil
	local nearest: Marker?, nearestDistance = nil, math.huge
	local carrying = localPlayer:GetAttribute("Carrying") ~= nil
	if root then
		selfArrow.Position = toMap(root.Position)
		selfArrow.TextTransparency = if storeyOf(root.Position) == shown then 0 else CONFIG.OtherFloorTransparency
		local look = camera.CFrame.LookVector
		selfArrow.Rotation = math.deg(math.atan2(look.X, -look.Z))
	end
	for part, marker in markers do
		marker.frame.Position = toMap(part.Position)
		marker.frame.BackgroundTransparency = if storeyOf(part.Position) == shown
			then 0
			else CONFIG.OtherFloorTransparency
		-- Waypoint: thieves go for an exit while carrying, else the nearest artifact. Guards get none.
		local wantsKind = if carrying then "Exit" else "Artifact"
		if mode == "Thieves" and root and marker.kind == wantsKind then
			local distance = (part.Position - root.Position).Magnitude
			if distance < nearestDistance then
				nearest, nearestDistance = marker, distance
			end
		end
	end

	ring.Visible = nearest ~= nil
	caption.Visible = CONFIG.ShowCaption and nearest ~= nil
	if nearest and root then
		local target = nearest.target.Position
		ring.Position = toMap(target)
		ring.Size = UDim2.fromOffset(18 + 4 * math.sin(now * 6), 18 + 4 * math.sin(now * 6))
		local offset = target - root.Position
		local look = camera.CFrame.LookVector
		local relative = math.atan2(offset.X, -offset.Z) - math.atan2(look.X, -look.Z)
		local arrow = ARROWS[math.round(relative / (math.pi / 4)) % 8 + 1]
		caption.Text = `{arrow} {if nearest.kind == "Exit" then "EXIT" else "ARTIFACT"} {math.round(nearestDistance)}`
	end
end)

gui.Parent = localPlayer:WaitForChild("PlayerGui")
