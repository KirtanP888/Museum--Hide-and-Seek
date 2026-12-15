--!strict
-- A thief lining up in a figure's place sees a ring in the middle of the screen: the green arc at its top is the way the
-- figure faces, the dot the way they face. Out of line the ring is open and wobbles; turning the dot into the arc closes
-- it (see ThiefController for the rule). Locked in, it closes onto a ring round the figure's feet and leaves the screen
-- clear. Only this client draws either.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Keys = require(ReplicatedStorage:WaitForChild("Keys"))
local SoundBank = require(ReplicatedStorage:WaitForChild("SoundBank"))
local ThiefController = require(ReplicatedStorage:WaitForChild("ThiefController"))

local RADIUS = 2.6 -- studs from the thief's middle to the ring
local SEGMENTS = 60
local STONE = Color3.fromRGB(150, 146, 136)
local GREEN = Color3.fromRGB(86, 176, 104)
local BRASS = Color3.fromRGB(212, 166, 76)
local BRIGHT = Color3.fromRGB(255, 205, 80) -- the screen ring, which has to read over any room
local DARK = Color3.fromRGB(12, 14, 20)
local SPOKES = 48
local HANDOVER = 0.35 -- seconds the screen ring takes to close onto the floor ring

-- Keep the bottom of the ring above the stamina dial. Only own the offset while framing a takeover.
local framed: Humanoid? = nil
local originalOffset = Vector3.zero
local drop = 0

local player = Players.LocalPlayer

local function piece(size: Vector3, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = size
	part.Parent = parent
	return part
end

-- Built once round the origin, with the green arc towards -Z (a CFrame's look direction).
local ring = Instance.new("Model")
ring.Name = "TakeoverRing"
local length = 2 * math.pi * RADIUS / SEGMENTS
for i = 1, SEGMENTS do
	local degrees = (i - 0.5) * 360 / SEGMENTS
	local green = math.min(degrees, 360 - degrees) <= ThiefController.ALIGN_TOLERANCE
	local segment = piece(
		Vector3.new(length + 0.02, if green then 0.14 else 0.08, if green then 0.6 else 0.3),
		if green then GREEN else STONE,
		ring
	)
	segment.CFrame = CFrame.Angles(0, math.rad(degrees), 0) * CFrame.new(0, 0, -RADIUS)
end
ring.WorldPivot = CFrame.identity
local marker = piece(Vector3.new(0.3, 0.2, 1.1), BRASS, ring)

-- The ring on the screen ----------------------------------------------------------

local screen = Instance.new("ScreenGui")
screen.Name = "AlignRing"
screen.ResetOnSpawn = false
screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets -- its coordinates are then the camera's, notch or not
screen.Enabled = false
screen.Parent = player:WaitForChild("PlayerGui")

local function mark(class: string, anchor: Vector2): any
	local made = Instance.new(class) :: any
	made.AnchorPoint = anchor
	made.BorderSizePixel = 0
	local edge = Instance.new("UIStroke")
	edge.Color = DARK
	edge.Thickness = 1.5
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = made
	made.Parent = screen
	return made
end

local spokes: { Frame } = {}
for i = 1, SPOKES do
	spokes[i] = mark("Frame", Vector2.one / 2)
end
local dot: Frame = mark("Frame", Vector2.one / 2)
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(1, 0)
round.Parent = dot

local function words(anchor: Vector2): TextLabel
	local label: TextLabel = mark("TextLabel", anchor)
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.BackgroundColor3 = DARK
	label.BackgroundTransparency = 0.25
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	local padding = Instance.new("UIPadding")
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	padding.Parent = label
	return label
end
local turnHint = words(Vector2.one / 2)
local poseHint = words(Vector2.one / 2)

local handover = 0 -- 0 on the screen, 1 closed onto the floor ring
local wasLocked = false

-- `floor` is the floor ring's place and facing; `turn` the degrees still to turn, positive to the left.
local function drawScreen(floor: CFrame, turn: number, dt: number)
	local locked = player:GetAttribute("BlendLocked") == true
	if locked and not wasLocked then
		SoundBank.PlayOnce("PoseSettle", screen)
	end
	wasLocked = locked
	local reduced = player:GetAttribute("ReducedMotion") == true
	handover = if not locked then 0 elseif reduced then 1 else math.min(handover + dt / HANDOVER, 1)
	screen.Enabled = handover < 1
	if not screen.Enabled then
		return
	end
	local camera = workspace.CurrentCamera
	local view = camera.ViewportSize
	local aligned = math.abs(turn) <= ThiefController.ALIGN_TOLERANCE
	local off = math.min(math.abs(turn) / 180, 1)
	-- Fitted between the line under the blend meter and the stamina dial, which leaves little room on a phone.
	local hint = player.PlayerGui:FindFirstChild("PoseHint")
	local line = hint and hint:FindFirstChildOfClass("TextLabel")
	local top = view.Y * 0.3
	if hint and line and (hint :: ScreenGui).Enabled then
		top = line.AbsolutePosition.Y + line.AbsoluteSize.Y - screen.AbsolutePosition.Y
	end
	local bottom = view.Y * 0.72
	local most = math.max((bottom - top) / 2 - 4, 30) -- the widest it may get
	local middle = Vector2.new(view.X / 2, (top + bottom) / 2)
	local wobble = if aligned or reduced then 0 else math.sin(os.clock() * 11) * 0.07 * off
	local radius = math.min(view.Y * 0.17, view.X * 0.3, most / 1.25) * (1 + 0.25 * off + wobble)
	local function at(degrees: number): Vector2
		local angle = math.rad(degrees) -- clockwise from the top
		return middle + Vector2.new(math.sin(angle), -math.cos(angle)) * radius
	end
	for i, spoke in spokes do
		local degrees = (i - 0.5) * 360 / SPOKES
		local goal = math.min(degrees, 360 - degrees) <= ThiefController.ALIGN_TOLERANCE
		local world = floor * CFrame.Angles(0, -math.rad(degrees), 0) * CFrame.new(0, 0, -RADIUS)
		local down = camera:WorldToViewportPoint(world.Position)
		local position = at(degrees):Lerp(Vector2.new(down.X, down.Y), handover)
		spoke.Position = UDim2.fromOffset(position.X, position.Y)
		spoke.Size = UDim2.fromOffset(2 * math.pi * radius / SPOKES + 1, if goal then 14 else 7)
		spoke.Rotation = degrees
		spoke.BackgroundColor3 = if goal or aligned then GREEN else BRIGHT
		-- Open at the bottom, wider the further there is to turn.
		spoke.Visible = aligned or math.abs(degrees - 180) > 90 * off + 8
	end
	local size = math.clamp(view.Y * 0.035, 16, 34)
	local heading = at(turn)
	dot.Position = UDim2.fromOffset(heading.X, heading.Y)
	dot.Size = UDim2.fromOffset(size, size)
	dot.BackgroundColor3 = if aligned then Color3.new(1, 1, 1) else BRIGHT
	dot.Visible = handover == 0

	local textSize = math.clamp(math.floor(view.Y * 0.026), 14, 26)
	local touch = Keys.Device() == "Touch" -- the buttons are on screen: no key to name
	local left = turn > 0
	turnHint.Visible = not aligned
	if turnHint.Visible then
		local key = Keys.Get("ThiefInput", if left then "TurnLeft" else "TurnRight")
		local word = if touch then "TURN" else `[{key}]`
		turnHint.Text = if left then `◀ {word}` else `{word} ▶`
		turnHint.TextSize = textSize
		-- Beside the ring, or inside it on a phone, where the buttons are beside it.
		local side = middle + Vector2.new(if touch then 0 else (if left then -1 else 1) * (radius + textSize * 2.5), 0)
		turnHint.Position = UDim2.fromOffset(side.X, side.Y)
	end
	poseHint.Visible = aligned and not locked and player:GetAttribute("BlendPoseMatch") == false
	if poseHint.Visible then
		poseHint.Text = if touch then "CHANGE POSE" else `CHANGE POSE [{Keys.Get("ThiefInput", "NextPose")}]`
		poseHint.TextSize = textSize
		poseHint.Position = UDim2.fromOffset(middle.X, middle.Y + radius * 0.65)
	end
end

RunService.PreRender:Connect(function(dt)
	local facing = player:GetAttribute("BlendFacing")
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	local visible = typeof(facing) == "Vector3" and root ~= nil and workspace:GetAttribute("RoundState") == "InGame"
	if framed and framed ~= humanoid then
		framed.CameraOffset = originalOffset
		framed = nil
		drop = 0
	end
	if visible and humanoid and not framed then
		framed = humanoid
		originalOffset = humanoid.CameraOffset
	end
	if framed then
		local target = if not visible then 0 elseif Keys.Device() == "Touch" then 2 else 1.5
		local alpha = if player:GetAttribute("ReducedMotion") then 1 else 1 - math.exp(-14 * dt)
		drop += (target - drop) * alpha
		if math.abs(target - drop) < 0.01 then
			drop = target
		end
		framed.CameraOffset = originalOffset - Vector3.yAxis * drop
		if not visible and drop == 0 then
			framed = nil
		end
	end
	if not visible or not (humanoid and root) then
		ring.Parent = nil
		screen.Enabled = false
		handover, wasLocked = 0, false
		return
	end
	local feet = root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight
	local centre = Vector3.new(root.Position.X, feet + 0.08, root.Position.Z)
	local flat = Vector3.new(facing.X, 0, facing.Z)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local floor = CFrame.lookAlong(centre, flat.Unit)
	ring:PivotTo(floor)
	marker.CFrame = CFrame.lookAlong(centre + look.Unit * RADIUS + Vector3.yAxis * 0.1, look.Unit)
	marker.Color = if player:GetAttribute("BlendLocked") then Color3.new(1, 1, 1) else BRASS
	drawScreen(floor, math.deg(look:Angle(flat, Vector3.yAxis)), dt)
	ring.Parent = if handover >= 1 then workspace.CurrentCamera else nil
end)
