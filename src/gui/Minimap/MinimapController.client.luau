--!strict
-- A round minimap in a corner of the screen, turned so the way the camera faces is up, for players in a round.
-- It draws the floor you are on from MuseumPlan (rooms and doorways) and the markers for your side:
--   Thieves: the artifacts still on their stands, the exits (parts tagged ThiefExit: the breach and the second door),
--            and a waypoint to the nearest artifact, or to the nearest exit while carrying one.
--   Guards:  their own marker and the artifacts still on their stands. Exits are NOT shown, the same as
--            ExitMarkerClient: the guard has to guess which way out the thieves will use (CONFIG.Shown.GuardExits).
-- It never draws another player: the map shows nothing about where the other side is. It is hidden in the lobby, for
-- caught thieves watching, and until the round is InGame (after the intro cutscene).
-- The numbers, colours and which markers are on are all in CONFIG.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local MuseumPlan = require(ReplicatedStorage:WaitForChild("MuseumPlan"))
local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

local CONFIG = {
	Size = 190, -- pixels across
	SizeTouch = 130, -- on a phone or tablet
	Margin = Vector2.new(16, 16), -- pixels from the bottom-left corner
	MarginTouch = Vector2.new(10, 150), -- clear of the thumbstick
	ViewStuds = 140, -- studs the map shows across
	Shown = { Artifacts = true, ThiefExits = true, GuardExits = false, Waypoint = true },
	UpperFloorAbove = MuseumPlan.Origin.Y + MuseumPlan.Storey * 0.5, -- world height above which you are on the first floor
	OtherFloorFade = 0.6, -- transparency of markers that are on the other floor
	Colors = {
		Panel = Color3.fromRGB(17, 22, 33),
		Room = Color3.fromRGB(52, 62, 86),
		Door = Color3.fromRGB(196, 168, 120),
		Edge = Color3.fromRGB(224, 163, 106),
		You = Color3.fromRGB(255, 255, 255),
		Artifact = Color3.fromRGB(255, 200, 80),
		Exit = Color3.fromRGB(70, 210, 120),
		Text = Color3.fromRGB(214, 216, 220),
	},
}

local player = Players.LocalPlayer
local gui = script.Parent :: ScreenGui
local colors = CONFIG.Colors

local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local size = if isTouch then CONFIG.SizeTouch else CONFIG.Size
local margin = if isTouch then CONFIG.MarginTouch else CONFIG.Margin
local scale = size / CONFIG.ViewStuds -- pixels per stud
local halfPlan = MuseumPlan.HalfSize
local planPixels = Vector2.new(halfPlan.X * 2, halfPlan.Y * 2) * scale

-- Interface ------------------------------------------------------------------

local holder = Ui.create("Frame", {
	Name = "Minimap",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, margin.X, 1, -margin.Y),
	Size = UDim2.fromOffset(size, size + 20),
	BackgroundTransparency = 1,
	Parent = gui,
})
local view = Ui.create("Frame", {
	Name = "View",
	Size = UDim2.fromOffset(size, size),
	BackgroundColor3 = colors.Panel,
	BackgroundTransparency = 0.2,
	ClipsDescendants = true,
	Parent = holder,
})
Ui.create("UICorner", { CornerRadius = UDim.new(0, 12), Parent = view }) -- rotated children are clipped to the square, not the corners
Ui.create("UIStroke", { Color = colors.Edge, Thickness = 2, Parent = view })

local label = Ui.create("TextLabel", {
	Position = UDim2.fromOffset(0, size + 2),
	Size = UDim2.new(1, 0, 0, 16),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	TextSize = 13,
	TextColor3 = colors.Text,
	TextStrokeTransparency = 0.5,
	Text = "",
	Parent = holder,
})

-- The plan is turned and slid so the player is at the middle of the view; north (-Z) is up until it turns.
local plan = Ui.create("Frame", {
	Name = "Plan",
	Size = UDim2.fromOffset(planPixels.X, planPixels.Y),
	BackgroundTransparency = 1,
	Parent = view,
})

local function planPosition(x: number, z: number): UDim2
	return UDim2.fromOffset((x + halfPlan.X) * scale, (z + halfPlan.Y) * scale)
end

local floors: { Frame } = {}
for floor = 0, 1 do
	floors[floor] = Ui.create("Frame", {
		Name = `Floor{floor}`,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = floor == 0,
		Parent = plan,
	})
end

-- A wall runs along X if the doorway sits on the top or bottom edge of a room (the atrium's own doors are the exception).
local function isAlongX(x: number, z: number): boolean
	for _, room in MuseumPlan.Rooms do
		if room.Id ~= "Atrium" and (room.Z0 == z or room.Z1 == z) and x > room.X0 and x < room.X1 then
			return true
		end
	end
	return false
end

for floor = 0, 1 do
	for _, room in MuseumPlan.Rooms do
		if room.Storey == floor or room.Tall then
			local frame = Ui.create("Frame", {
				Name = room.Id,
				Position = planPosition(room.X0 + 1, room.Z0 + 1),
				Size = UDim2.fromOffset((room.X1 - room.X0 - 2) * scale, (room.Z1 - room.Z0 - 2) * scale),
				BackgroundColor3 = colors.Room,
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
				Parent = floors[floor],
			})
			Ui.create("UICorner", { CornerRadius = UDim.new(0, 2), Parent = frame })
		end
	end
	for _, doorway in MuseumPlan.Doorways do
		if doorway[3] == floor * MuseumPlan.Storey then
			local width, depth = doorway[4] * scale, 3 * scale
			local alongX = isAlongX(doorway[1], doorway[2])
			Ui.create("Frame", {
				Name = "Door",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = planPosition(doorway[1], doorway[2]),
				Size = UDim2.fromOffset(if alongX then width else depth, if alongX then depth else width),
				BackgroundColor3 = colors.Door,
				BorderSizePixel = 0,
				Parent = floors[floor],
			})
		end
	end
end

local overlay = Ui.create("Frame", {
	Name = "Markers",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ZIndex = 5,
	Parent = plan,
})

local function createDot(parent: Instance, color: Color3, diameter: number, shape: "Circle" | "Diamond"): Frame
	local dot = Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(diameter, diameter),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = parent,
	})
	if shape == "Circle" then
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = dot })
	else
		dot.Rotation = 45
	end
	Ui.create("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Parent = dot })
	return dot
end

-- You, in the middle, and the way you face (up).
Ui.create("TextLabel", {
	Name = "You",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(18, 18),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "▲",
	TextSize = 18,
	TextColor3 = colors.You,
	TextStrokeTransparency = 0,
	ZIndex = 10,
	Parent = view,
})
local north = Ui.create("TextLabel", {
	Name = "North",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(14, 14),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "N",
	TextSize = 12,
	TextColor3 = colors.Edge,
	ZIndex = 9,
	Parent = view,
})

-- The waypoint: a ring on the target if it is in view, otherwise an arrow at the edge pointing to it.
local ring = Ui.create("Frame", {
	Name = "WaypointRing",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(22, 22),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 8,
	Parent = view,
})
Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = ring })
local ringStroke = Ui.create("UIStroke", { Color = colors.Artifact, Thickness = 3, Parent = ring })
local arrow = Ui.create("TextLabel", {
	Name = "WaypointArrow",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(20, 20),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "▲",
	TextSize = 20,
	TextColor3 = colors.Artifact,
	TextStrokeTransparency = 0,
	Visible = false,
	ZIndex = 9,
	Parent = view,
})

-- Markers ---------------------------------------------------------------------

local standMarkers: { [BasePart]: Frame } = {}
local exitMarkers: { [BasePart]: Frame } = {}

local function track(tag: string, markers: { [BasePart]: Frame }, color: Color3, shape: "Circle" | "Diamond")
	local function add(instance: Instance)
		if instance:IsA("BasePart") and not markers[instance] then
			local dot = createDot(overlay, color, 9, shape)
			dot.Position = planPosition(instance.Position.X, instance.Position.Z)
			markers[instance] = dot
			instance.Destroying:Connect(function()
				markers[instance] = nil
				dot:Destroy()
			end)
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	for _, instance in CollectionService:GetTagged(tag) do
		add(instance)
	end
end
track("ArtifactStand", standMarkers, colors.Artifact, "Diamond")
track("ThiefExit", exitMarkers, colors.Exit, "Circle")

-- The stand's artifact is the one model in it; it leaves when a thief takes it.
local function getStandArtifact(stand: BasePart): Model?
	return stand:FindFirstChildOfClass("Model")
end

local function getFloor(position: Vector3): number
	return if position.Y > CONFIG.UpperFloorAbove then 1 else 0
end

local function getRole(): string?
	if workspace:GetAttribute("RoundState") ~= "InGame" then
		return nil
	end
	local team = player.Team
	return if team and (team.Name == "Thieves" or team.Name == "Guards") then team.Name else nil
end

local function closest(from: Vector3, candidates: { BasePart }): BasePart?
	local best, bestDistance = nil, math.huge
	for _, part in candidates do
		local distance = (part.Position - from).Magnitude
		if distance < bestDistance then
			best, bestDistance = part, distance
		end
	end
	return best
end

RunService.RenderStepped:Connect(function()
	local role = getRole()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (role and root) then
		gui.Enabled = false
		return
	end
	gui.Enabled = true
	local isThief = role == "Thieves"
	local position = root.Position
	local floor = getFloor(position)

	-- Turn the plan so the camera's heading is up, pivoting on the player.
	local look = workspace.CurrentCamera.CFrame.LookVector
	local turn = -math.deg(math.atan2(look.X, -look.Z)) -- clockwise degrees
	plan.AnchorPoint =
		Vector2.new((position.X + halfPlan.X) / (halfPlan.X * 2), (position.Z + halfPlan.Y) / (halfPlan.Y * 2))
	plan.Position = UDim2.fromScale(0.5, 0.5)
	plan.Rotation = turn
	floors[0].Visible = floor == 0
	floors[1].Visible = floor == 1
	local radians = math.rad(turn)
	local cos, sin = math.cos(radians), math.sin(radians)
	local function toView(target: Vector3): Vector2 -- pixels from the middle of the view
		local dx, dz = (target.X - position.X) * scale, (target.Z - position.Z) * scale
		return Vector2.new(dx * cos - dz * sin, dx * sin + dz * cos)
	end
	north.Position = UDim2.fromOffset(size / 2 + sin * (size / 2 - 9), size / 2 - cos * (size / 2 - 9))

	local standCandidates: { BasePart } = {}
	for stand, dot in standMarkers do
		local present = CONFIG.Shown.Artifacts and getStandArtifact(stand) ~= nil
		dot.Visible = present
		dot.BackgroundTransparency = if getFloor(stand.Position) == floor then 0 else CONFIG.OtherFloorFade
		if present then
			table.insert(standCandidates, stand)
		end
	end
	local exitCandidates: { BasePart } = {}
	local showExits = if isThief then CONFIG.Shown.ThiefExits else CONFIG.Shown.GuardExits
	for exit, dot in exitMarkers do
		dot.Visible = showExits
		dot.BackgroundTransparency = if getFloor(exit.Position) == floor then 0 else CONFIG.OtherFloorFade
		if showExits then
			table.insert(exitCandidates, exit)
		end
	end

	-- The thief's waypoint: an exit while carrying, otherwise the nearest artifact still on its stand.
	local target: BasePart? = nil
	local name = ""
	local color = colors.Artifact
	if isThief and CONFIG.Shown.Waypoint then
		if player:GetAttribute("Carrying") ~= nil then
			target, name, color = closest(position, exitCandidates), "Exit", colors.Exit
		else
			target = closest(position, standCandidates)
			local artifact = target and getStandArtifact(target)
			name = if artifact then artifact.Name else "Artifact"
		end
	end
	ring.Visible, arrow.Visible = false, false
	if target then
		local offset = toView(target.Position)
		local reach = size / 2 - 12
		ringStroke.Color, arrow.TextColor3 = color, color
		if offset.Magnitude <= reach then
			ring.Visible = true
			ring.Position = UDim2.fromOffset(size / 2 + offset.X, size / 2 + offset.Y)
		else
			local edge = offset.Unit * reach
			arrow.Visible = true
			arrow.Position = UDim2.fromOffset(size / 2 + edge.X, size / 2 + edge.Y)
			arrow.Rotation = math.deg(math.atan2(offset.X, -offset.Y))
		end
		local distance = math.round((target.Position - position).Magnitude)
		local where = if getFloor(target.Position) ~= floor
			then (if floor == 0 then " (upstairs)" else " (downstairs)")
			else ""
		label.Text = `{name}  {distance} studs{where}`
	else
		label.Text = `FLOOR {floor + 1}`
	end
end)
