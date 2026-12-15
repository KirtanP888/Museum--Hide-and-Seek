--!strict
-- The guard's tablet, open while the Tablet tool is held. Workspace.CurrentCamera moves to one of the museum's
-- CameraParts and shows through a window in the tablet; everything around the window is opaque.
-- CameraMode stays LockFirstPerson throughout, so putting the tablet away returns to first person.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local MuseumPlan = require(ReplicatedStorage:WaitForChild("MuseumPlan"))
local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

local WIDE_FOV, ZOOM_FOV = 105, 60 -- of the whole viewport; the window shows a bit under half of it
local SCREEN = Rect.new(0, 0, 810, 560)
-- A phone's screen is short: there the window stops higher, so the room buttons are tall enough for a finger.
local TOUCH = UserInputService.PreferredInput == Enum.PreferredInput.Touch
local WINDOW = Rect.new(52, 43, 710, if TOUCH then 328 else 396)
local STRIP = Rect.new(52, WINDOW.Max.Y + 8, 710, 552) -- a button for every feed, under the window
local STRIP_COLUMNS, STRIP_GAP = 6, 4
local PAGE = Rect.new(52, 43, 710, 552) -- everything the window and strip cover
local PLAN_SCALE = 0.84 -- pixels per stud on the map
local PLAN_CENTERS = { Vector2.new(168, 232), Vector2.new(490, 232) } -- the atrium on each storey, within the page
local NOISE_TIME = 10 -- seconds a noise stays on the map and flashes its feed's button
local MAX_NOISES = 12 -- remembered at once

local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.SemiBold)
-- The screen uses the shop's museum palette (sapphire felt, brass, cream); the bezel stays device grey.
local WHITE = Color3.fromRGB(255, 247, 224)
local ROOM_DARK = Color3.fromRGB(9, 11, 15)
local SCREEN_BLUE = Color3.fromRGB(15, 34, 52)
local EDGE = Color3.fromRGB(112, 116, 124)
local BLUE = ColorSequence.new(Color3.fromRGB(46, 98, 170), Color3.fromRGB(24, 52, 79))
local FLOOR = Color3.fromRGB(36, 66, 100)
local OPEN_FLOOR = Color3.fromRGB(24, 45, 70) -- upstairs, a hall open to the floor below
local GOLD = Color3.fromRGB(255, 208, 108)
local CYAN = Color3.fromRGB(110, 215, 255)
local NOISE_RED = Color3.fromRGB(200, 50, 45)
local RED = ColorSequence.new(Color3.fromRGB(142, 84, 94), Color3.fromRGB(86, 46, 56))

type Feed = { part: BasePart, room: MuseumPlan.Room }
type Noise = { position: Vector3, time: number, isThief: boolean, tag: string? }

local gui = script.Parent :: ScreenGui
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local input = ReplicatedStorage:WaitForChild("TabletInput") :: InputContext

local feeds: { Feed } = {}
local selected = 1
local zoomed = false
local page = "CAMERAS" -- the open tab
local noises: { Noise } = {} -- heard, or spotted by the alarm; newest first

-- Interface ------------------------------------------------------------------

local tablet = Ui.create("Frame", {
	Name = "Tablet",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.49),
	Size = UDim2.fromOffset(SCREEN.Width, SCREEN.Height),
	BackgroundTransparency = 1,
	Parent = gui,
})

-- Fills `outer` except for the window. The bands overlap so no feed shows through at the joins.
local function fillAroundWindow(outer: Rect, color: Color3)
	local x, y, w, h = outer.Min.X, outer.Min.Y, outer.Width, outer.Height
	Ui.box(tablet, x, y, w, WINDOW.Min.Y - y, color)
	Ui.box(tablet, x, WINDOW.Max.Y, w, outer.Max.Y - WINDOW.Max.Y, color)
	Ui.box(tablet, x, y, WINDOW.Min.X - x, h, color)
	Ui.box(tablet, WINDOW.Max.X, y, outer.Max.X - WINDOW.Max.X, h, color)
end

local function stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	return Ui.create("UIStroke", {
		Color = color,
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

local function outline(rect: Rect, color: Color3, thickness: number, radius: number): Frame
	local frame = Ui.box(tablet, rect.Min.X, rect.Min.Y, rect.Width, rect.Height, color, radius)
	frame.BackgroundTransparency = 1
	stroke(frame, color, thickness)
	return frame
end

local function label(parent: Instance, text: string, size: number, properties: { [string]: any }): TextLabel
	local result = Ui.create("TextLabel", {
		Text = text,
		TextSize = size,
		FontFace = FONT,
		TextColor3 = WHITE,
		RichText = true,
		BackgroundTransparency = 1,
		Parent = parent,
	})
	for property, value in properties do
		result[property] = value
	end
	return result
end

-- A feed's name, on a dark tag in its corner.
local function feedTag(parent: Instance, size: number): TextLabel
	local tag = label(parent, "", size, {
		AutomaticSize = Enum.AutomaticSize.XY,
		Position = UDim2.fromOffset(6, 6),
		BackgroundTransparency = 0.35,
		BackgroundColor3 = Color3.fromRGB(16, 18, 22),
		ZIndex = 3,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 5), Parent = tag })
	Ui.create("UIPadding", {
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		PaddingTop = UDim.new(0, 2),
		PaddingBottom = UDim.new(0, 2),
		Parent = tag,
	})
	return tag
end

fillAroundWindow(Rect.new(-3000, -3000, 4000, 4000), ROOM_DARK)
fillAroundWindow(SCREEN, SCREEN_BLUE)
outline(SCREEN, Color3.fromRGB(16, 17, 20), 26, 14)
outline(Rect.new(-26, -26, 836, 586), Color3.fromRGB(74, 78, 86), 2, 38)
Ui.box(tablet, 401, -17, 8, 8, Color3.fromRGB(58, 66, 82), 4) -- front camera

local window = outline(WINDOW, WHITE, 2.5, 6)
local windowTag = feedTag(window, 17)

-- Covers a feed that a thief has cut; the server sets the CameraPart's "DisabledUntil" attribute.
local function signalLost(parent: Instance, size: number): Frame
	local cover = Ui.box(parent, 0, 0, 0, 0, ROOM_DARK, 6)
	cover.Size = UDim2.fromScale(1, 1)
	cover.ZIndex = 2
	cover.Visible = false
	label(cover, "SIGNAL LOST", size, {
		Size = UDim2.fromScale(1, 1),
		TextColor3 = NOISE_RED,
		TextTransparency = 0.1,
	})
	return cover
end
local windowLost = signalLost(window, 28)

-- CRT feedback when the feed changes: a brief burst of static over the window and a pulsing red LIVE tag. All sizes
-- are scale-based, the tag has size constraints, and nothing here takes input, so touches pass through to the feed.
local STATIC_TIME = 0.15 -- seconds of static
local LIVE_TIME = 1.6 -- seconds the LIVE tag stays up
local STATIC_BANDS = 14
local staticBands: { Frame } = {}
local staticOverlay = Ui.create("Frame", {
	Name = "Static",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(120, 124, 132),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Active = false,
	Visible = false,
	ZIndex = 4,
	Parent = window,
})
Ui.create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = staticOverlay })
for i = 1, STATIC_BANDS do
	staticBands[i] = Ui.create("Frame", {
		Position = UDim2.fromScale(0, (i - 1) / STATIC_BANDS),
		Size = UDim2.fromScale(1, 1 / STATIC_BANDS),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = staticOverlay,
	})
end

local liveTag = Ui.create("Frame", {
	Name = "Live",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(0.98, 0.03),
	Size = UDim2.fromScale(0.16, 0.08),
	BackgroundColor3 = Color3.fromRGB(16, 18, 22),
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 5,
	Parent = window,
})
Ui.create("UICorner", { CornerRadius = UDim.new(0, 5), Parent = liveTag })
Ui.create("UISizeConstraint", { MinSize = Vector2.new(56, 22), MaxSize = Vector2.new(120, 40), Parent = liveTag })
local liveDot = Ui.create("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.fromScale(0.1, 0.5),
	Size = UDim2.fromScale(0.2, 0.5),
	SizeConstraint = Enum.SizeConstraint.RelativeYY,
	BackgroundColor3 = NOISE_RED,
	BorderSizePixel = 0,
	ZIndex = 5,
	Parent = liveTag,
})
Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = liveDot })
local liveText = label(liveTag, "LIVE", 14, {
	Position = UDim2.fromScale(0.38, 0),
	Size = UDim2.fromScale(0.58, 1),
	TextScaled = true,
	TextColor3 = NOISE_RED,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 5,
})
Ui.create("UITextSizeConstraint", { MinTextSize = 10, MaxTextSize = 20, Parent = liveText })

local switchEffect = 0 -- bumped on each switch so an older effect doesn't end a newer one
local function playSwitchEffect()
	switchEffect += 1
	local mine = switchEffect
	staticOverlay.Visible = true
	liveTag.Visible = true
	liveDot.BackgroundTransparency = 0
	TweenService:Create(
		liveDot,
		TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 3, true),
		{ BackgroundTransparency = 0.8 }
	):Play()
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		if switchEffect ~= mine or os.clock() - started >= STATIC_TIME then
			connection:Disconnect()
			if switchEffect == mine then
				staticOverlay.Visible = false
			end
			return
		end
		staticOverlay.BackgroundTransparency = 0.55 + math.random() * 0.25
		for _, band in staticBands do
			band.BackgroundTransparency = 0.6 + math.random() * 0.4
		end
	end)
	task.delay(LIVE_TIME, function()
		if switchEffect == mine then
			liveTag.Visible = false
		end
	end)
end

-- Status bar
local statusBar = Ui.box(tablet, 0, 0, SCREEN.Width, 36, WHITE, 10)
Ui.create("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(36, 81, 151), SCREEN_BLUE),
	Rotation = 90,
	Parent = statusBar,
})
local badge = Ui.box(statusBar, 17, 9, 18, 18, WHITE, 2)
badge.Rotation = 15
Ui.box(badge, 6, 6, 6, 6, SCREEN_BLUE)
local clock = label(statusBar, "", 17, {
	Position = UDim2.fromOffset(50, 0),
	Size = UDim2.new(0, 200, 1, 0),
	TextXAlignment = Enum.TextXAlignment.Left,
})
local feedHint = label(statusBar, "", 15, {
	Position = UDim2.new(1, -412, 0, 0),
	Size = UDim2.new(0, 400, 1, 0),
	TextXAlignment = Enum.TextXAlignment.Right,
})

-- Dims and disables a control that can't be used now, or whose feature isn't in the game yet.
local function setWorking(control: GuiButton, working: boolean)
	control.BackgroundColor3 = if working then Color3.new(1, 1, 1) else Color3.fromRGB(150, 150, 150)
	control.AutoButtonColor = working
	control.Interactable = working
end

local function button(rect: Rect, colors: ColorSequence, working: boolean): CanvasGroup & TextButton
	local result = Ui.create("TextButton", {
		Position = UDim2.fromOffset(rect.Min.X, rect.Min.Y),
		Size = UDim2.fromOffset(rect.Width, rect.Height),
		Text = "",
		Parent = tablet,
	})
	setWorking(result, working)
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 12), Parent = result })
	Ui.create("UIGradient", { Color = colors, Rotation = 90, Parent = result })
	stroke(result, EDGE, 1.5)
	return result
end

-- Left tabs
local tabs: { [string]: { button: TextButton, label: TextLabel } } = {}
for _, tab in { { name = "CAMERAS", y = 44, height = 245 }, { name = "MAP", y = 298, height = 245 } } do
	local holder = button(Rect.new(7, tab.y, 43, tab.y + tab.height), BLUE, true)
	local text = label(holder, tab.name, 15, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(tab.height, 36),
		Rotation = -90,
	})
	tabs[tab.name] = { button = holder, label = text }
end

-- Right-hand actions. Icons are drawn in a 40 x 40 box, with the key that does the same underneath the caption.
local function action(y: number, text: string, colors: ColorSequence): (TextButton, Frame, TextLabel, TextLabel)
	local holder = button(Rect.new(726, y, 800, y + 114), colors, true)
	local icon = Ui.create("Frame", {
		Position = UDim2.fromOffset(17, 10),
		Size = UDim2.fromOffset(40, 40),
		BackgroundTransparency = 1,
		Parent = holder,
	})
	local caption = label(holder, text, 13, {
		Position = UDim2.fromOffset(0, 56),
		Size = UDim2.new(1, 0, 0, 36),
	})
	local hint = label(holder, "", 11, {
		Position = UDim2.fromOffset(0, 95),
		Size = UDim2.new(1, 0, 0, 14),
		TextTransparency = 0.3,
	})
	return holder, icon, caption, hint
end

local DARK = Color3.fromRGB(24, 52, 79)

local zoomButton, zoomIcon, _, zoomHint = action(44, "ZOOM", BLUE)
stroke(Ui.box(zoomIcon, 4, 4, 23, 23, DARK, 12), WHITE, 3.5)
Ui.line(zoomIcon, { Vector2.new(24, 24), Vector2.new(37, 37) }, WHITE, 5)
Ui.line(zoomIcon, { Vector2.new(10, 15.5), Vector2.new(21, 15.5) }, WHITE, 3).ZIndex = 2
local zoomPlus = Ui.line(zoomIcon, { Vector2.new(15.5, 10), Vector2.new(15.5, 21) }, WHITE, 3)
zoomPlus.ZIndex = 2

local alarmButton, bellIcon, alarmCaption, alarmHint = action(171, "TRIGGER\nALARM", RED)
Ui.box(bellIcon, 17, 1, 6, 8, WHITE, 3)
Ui.box(bellIcon, 9, 4, 22, 30, WHITE, 11)
Ui.box(bellIcon, 5, 25, 30, 6, WHITE, 3)
Ui.box(bellIcon, 15, 31, 10, 7, WHITE, 4)

local noiseButton, noiseIcon, noiseCaption, noiseHint = action(298, "NO NOISE\nYET", BLUE)
Ui.box(noiseIcon, 4, 4, 32, 32, NOISE_RED, 16)
Ui.box(noiseIcon, 17, 10, 6, 13, WHITE, 3)
Ui.box(noiseIcon, 17, 26, 6, 6, WHITE, 3)

-- The first-person camera locks the mouse; a visible Modal button frees it for the tablet.
Ui.create("TextButton", { Size = UDim2.new(), Text = "", BackgroundTransparency = 1, Modal = true, Parent = gui })

-- Feeds ----------------------------------------------------------------------

local function isLost(feed: Feed): boolean
	return feed.part:GetAttribute("DisabledUntil") ~= nil
end

-- A page that covers the feeds while its tab is open.
local function addPage(): Frame
	local result = Ui.box(tablet, PAGE.Min.X, PAGE.Min.Y, PAGE.Width, PAGE.Height, SCREEN_BLUE)
	result.ZIndex = 2
	result.Active = true -- keeps clicks off the feed buttons underneath
	result.Visible = false
	stroke(result, SCREEN_BLUE, 4) -- hides the outline of the window
	return result
end

-- A round marker centred on its position.
local function marker(parent: Instance, color: Color3, text: string, size: number): TextLabel
	local result = label(parent, text, size * 0.7, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 0,
		BackgroundColor3 = color,
		ZIndex = 4,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = result })
	return result
end

-- What picking something on a page does.
local function pageHint(parent: Frame, text: string)
	label(parent, text, 14, {
		Position = UDim2.fromOffset(0, 466),
		Size = UDim2.new(1, 0, 0, 24),
		TextTransparency = 0.3,
	})
end

-- Map ------------------------------------------------------------------------

-- Both storeys from above, north up.
local mapPage = addPage()
local roomButtons: { TextButton } = {} -- by feed

for storey, title in { "GROUND FLOOR", "UPPER FLOOR" } do
	local center = PLAN_CENTERS[storey]
	label(mapPage, title, 17, {
		Position = UDim2.fromOffset(center.X - 100, 22),
		Size = UDim2.fromOffset(200, 24),
	})
end

-- The guard: a dot with a pointer the way they face.
local function guardMarker(): TextLabel
	local result = marker(mapPage, CYAN, "", 14)
	result.ZIndex = 5
	stroke(result, WHITE, 1.5)
	Ui.box(result, 5, -9, 4, 8, WHITE, 2)
	return result
end

local you = guardMarker()

guardMarker().Position = UDim2.fromOffset(60, 440)
marker(mapPage, GOLD, "", 14).Position = UDim2.fromOffset(176, 440)
marker(mapPage, NOISE_RED, "!", 18).Position = UDim2.fromOffset(332, 440)
for x, text in { [74] = "You", [190] = "Camera in use", [348] = "Noise, or a thief the alarm spotted" } do
	label(mapPage, text, 14, {
		Position = UDim2.fromOffset(x, 428),
		Size = UDim2.fromOffset(280, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end
pageHint(mapPage, "Pick a room to watch its camera")

-- The storey a position is on, 0 or 1, and the position from the middle of the atrium.
local function locate(position: Vector3): (number, Vector3)
	local offset = MuseumPlan.Origin:PointToObjectSpace(position)
	return math.clamp((offset.Y + 2) // MuseumPlan.Storey, 0, 1), offset -- + 2 so a floor's own height is on that floor
end

local function toPage(storey: number, x: number, z: number): Vector2
	return PLAN_CENTERS[storey + 1] + Vector2.new(x, z) * PLAN_SCALE
end

local function toPosition(position: Vector3): UDim2
	local storey, offset = locate(position)
	local point = toPage(storey, offset.X, offset.Z)
	return UDim2.fromOffset(point.X, point.Y)
end

local function clearPlan()
	local plan = mapPage:FindFirstChild("Plan")
	if plan then
		plan:Destroy()
	end
	table.clear(roomButtons)
end

local function drawPlan()
	clearPlan()
	local plan = Ui.box(mapPage, 0, 0, PAGE.Width, PAGE.Height, FLOOR)
	plan.Name = "Plan"
	plan.BackgroundTransparency = 1

	for _, room in MuseumPlan.Rooms do
		for storey = room.Storey, if room.Tall then 1 else room.Storey do
			local corner = toPage(storey, room.X0, room.Z0)
			local w, h = (room.X1 - room.X0) * PLAN_SCALE, (room.Z1 - room.Z0) * PLAN_SCALE
			local color = if storey > room.Storey then OPEN_FLOOR else FLOOR
			local box = Ui.box(plan, corner.X + 1, corner.Y + 1, w - 2, h - 2, color, 3)
			local narrow = w < h / 2 -- its name runs up the room
			local long = (if narrow then h else w) - 4
			local roomName = label(box, room.Title, 8, {
				TextScaled = true,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 8), -- below the camera's button
				Size = if narrow then UDim2.fromOffset(long - 20, w - 4) else UDim2.fromOffset(long, h - 22),
				Rotation = if narrow then -90 else 0,
				TextWrapped = true,
				LineHeight = 0.9,
				TextTransparency = 0.05,
			})
			Instance.new("UITextSizeConstraint", roomName).MaxTextSize = 8
		end
	end
	for _, door in MuseumPlan.Doorways do
		local x, z, storey = door[1], door[2], door[3] // MuseumPlan.Storey
		local acrossX = false -- through an east or west wall, rather than a north or south one
		for _, room in MuseumPlan.Rooms do
			acrossX = acrossX or (room.X0 == x or room.X1 == x) and room.Z0 < z and z < room.Z1
		end
		local center = toPage(storey, x, z)
		local width = door[4] * PLAN_SCALE
		local w, h = if acrossX then 4 else width, if acrossX then width else 4
		Ui.box(plan, center.X - w / 2, center.Y - h / 2, w, h, FLOOR)
	end

	for i, feed in feeds do
		local top = toPage(feed.room.Storey, (feed.room.X0 + feed.room.X1) / 2, feed.room.Z0)
		local room = Ui.create("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(top.X, top.Y + 3),
			Size = UDim2.fromOffset(24, 16),
			Text = tostring(i),
			TextSize = 12,
			FontFace = FONT,
			ZIndex = 2,
			Parent = plan,
		})
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = room })
		stroke(room, EDGE, 1.5)
		roomButtons[i] = room
	end
end

-- Feeds and noises -----------------------------------------------------------

-- The room a position is in. Stairs and landings around the atrium count as the atrium.
local function getRoom(position: Vector3): MuseumPlan.Room
	local storey, offset = locate(position)
	for _, room in MuseumPlan.Rooms do
		local onStorey = room.Storey == storey or room.Tall
		if onStorey and offset.X >= room.X0 and offset.X < room.X1 and offset.Z >= room.Z0 and offset.Z < room.Z1 then
			return room
		end
	end
	return MuseumPlan.Rooms[1]
end

-- The camera in a room, or the closest one on the same storey.
local function getNearestFeed(room: MuseumPlan.Room): number
	local nearest, best = 1, math.huge
	for i, feed in feeds do
		local offset = MuseumPlan.GetCenter(feed.room).Position - MuseumPlan.GetCenter(room).Position
		local distance = (offset * Vector3.new(1, 100, 1)).Magnitude -- another storey always counts as further
		if distance < best then
			nearest, best = i, distance
		end
	end
	return nearest
end

local feedButtons: { TextButton } = {} -- by feed
local showFeed: (number) -> ()

local function clearStrip()
	for _, strip in feedButtons do
		strip:Destroy()
	end
	table.clear(feedButtons)
end

-- One button per feed, numbered, with its room's name.
local function drawStrip()
	clearStrip()
	local rows = math.ceil(#feeds / STRIP_COLUMNS)
	local width = (STRIP.Width - STRIP_GAP * (STRIP_COLUMNS - 1)) / STRIP_COLUMNS
	local height = (STRIP.Height - STRIP_GAP * (rows - 1)) / rows
	for i = 1, #feeds do
		local column, row = (i - 1) % STRIP_COLUMNS, (i - 1) // STRIP_COLUMNS
		local strip = Ui.create("TextButton", {
			Position = UDim2.fromOffset(
				STRIP.Min.X + column * (width + STRIP_GAP),
				STRIP.Min.Y + row * (height + STRIP_GAP)
			),
			Size = UDim2.fromOffset(width, height),
			FontFace = FONT,
			TextSize = if TOUCH then 15 else 11,
			TextWrapped = true,
			Parent = tablet,
		})
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = strip })
		stroke(strip, EDGE, 1.5)
		strip.Activated:Connect(function()
			showFeed(i)
		end)
		feedButtons[i] = strip
	end
end

-- Red and flashing after a noise in or nearest its room, SIGNAL LOST when cut, gold when it is the one on screen.
local function updateStrip()
	local now = os.clock()
	local noisy = {}
	for _, noise in noises do
		if now - noise.time < NOISE_TIME then
			noisy[getNearestFeed(getRoom(noise.position))] = true
		end
	end
	local flash = now % 0.6 < 0.4
	for i, strip in feedButtons do
		local lost = isLost(feeds[i])
		local color = if noisy[i] and flash then NOISE_RED elseif i == selected then GOLD else DARK
		strip.BackgroundColor3 = color
		strip.TextColor3 = if color == GOLD then ROOM_DARK elseif lost and color == DARK then NOISE_RED else WHITE
		strip.Text = if lost then `{i}\nSIGNAL LOST` else `{i} {feeds[i].room.Title}`
		local edge = strip:FindFirstChildOfClass("UIStroke") :: UIStroke
		edge.Color = if i == selected then GOLD elseif noisy[i] then NOISE_RED else EDGE
		edge.Thickness = if i == selected then 3 else 1.5
	end
end

local KEY_NAMES = { ButtonX = "X", ButtonY = "Y", ButtonB = "B", DPadUp = "D-pad up", DPadDown = "D-pad down" }

-- The keys on the device in use; none on touch.
local function drawHints()
	local preferred = UserInputService.PreferredInput
	local device = if preferred == Enum.PreferredInput.Gamepad then "Gamepad" else "Keyboard"
	local function key(name: string): string
		if preferred == Enum.PreferredInput.Touch then
			return ""
		end
		local binding = (input:WaitForChild(name) :: InputAction):WaitForChild(device) :: InputBinding
		return KEY_NAMES[binding.KeyCode.Name] or binding.KeyCode.Name
	end
	local nextFeed, map = key("SwitchFeed"), key("Map")
	feedHint.Text = if nextFeed == "" then "" else `Next feed: {nextFeed}   Map: {map}`
	zoomHint.Text = key("Zoom")
	alarmHint.Text = key("Alarm")
	noiseHint.Text = key("Alerts") -- the action keeps its old name; it now goes to the latest noise
end
drawHints()
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(drawHints)

Ui.fit(gui, tablet, if TOUCH then Vector2.new(880, 630) else Vector2.new(960, 720))

-- Points the camera so that what the CameraPart faces is centred in the window, not in the viewport.
local function aim()
	local feed = feeds[selected]
	if not (gui.Enabled and feed) then
		return
	end
	local fov = if zoomed then ZOOM_FOV else WIDE_FOV
	local center = window.AbsolutePosition - gui.AbsolutePosition + window.AbsoluteSize / 2
	local offset = center - gui.AbsoluteSize / 2
	local toWindow = Vector3.new(offset.X, -offset.Y, -gui.AbsoluteSize.Y / 2 / math.tan(math.rad(fov / 2)))
	camera.FieldOfView = fov
	camera.CFrame = feed.part.CFrame * CFrame.lookAlong(Vector3.zero, toWindow):Inverse()
end

local function showPage(name: string)
	page = name
	mapPage.Visible = name == "MAP"
	for _, strip in feedButtons do
		strip.Visible = name == "CAMERAS"
	end
	setWorking(zoomButton, name == "CAMERAS")
	for tabName, tab in tabs do
		(tab.button:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = if tabName == name then WHITE else EDGE
	end
end

function showFeed(index: number)
	if index ~= selected then
		playSwitchEffect()
	end
	selected = index
	showPage("CAMERAS")
	for i, room in roomButtons do
		room.BackgroundColor3 = if i == index then GOLD else DARK
		room.TextColor3 = if i == index then ROOM_DARK else WHITE
	end
	windowTag.Text = `Feed {index} · {feeds[index].room.Title}`
	updateStrip()
	aim()
end

local function setZoomed(value: boolean)
	zoomed = value
	zoomPlus.Visible = not value
	aim()
end

local function open()
	local parts = CollectionService:GetTagged("CameraPart")
	if gui.Enabled or #parts == 0 then
		return
	end
	table.sort(parts, function(a, b)
		return a:GetAttribute("Feed") < b:GetAttribute("Feed")
	end)
	for i, part in parts do
		feeds[i] = {
			part = part :: BasePart,
			room = MuseumPlan.GetRoom(part:GetAttribute("Room") :: string) :: MuseumPlan.Room,
		}
	end
	tabs["CAMERAS"].label.Text = `CAMERAS ({#feeds})`

	gui.Enabled = true
	input.Enabled = true
	player:SetAttribute("TabletOpen", true) -- RoleLighting turns on night vision for the feeds
	camera.CameraType = Enum.CameraType.Scriptable
	setZoomed(false)
	drawPlan()
	drawStrip()
	for i, room in roomButtons do
		room.Activated:Connect(function()
			showFeed(i)
		end)
	end
	showFeed(math.min(selected, #feeds))
end

local function close()
	if not gui.Enabled then
		return
	end
	gui.Enabled = false
	input.Enabled = false
	player:SetAttribute("TabletOpen", nil)
	clearPlan()
	clearStrip()
	table.clear(feeds)
	camera.FieldOfView = 70
	camera.CameraType = Enum.CameraType.Custom
end

-- Wiring ---------------------------------------------------------------------

local function switchFeed()
	showFeed(selected % #feeds + 1)
end

local function toggleZoom()
	if page == "CAMERAS" then
		setZoomed(not zoomed)
	end
end

local function triggerAlarm()
	ReplicatedStorage.TriggerAlarm:FireServer()
end

local function goToNoise()
	local noise = noises[1]
	if noise then
		showFeed(getNearestFeed(getRoom(noise.position)))
	end
end

for name, tab in tabs do
	tab.button.Activated:Connect(function()
		showPage(name)
	end)
end
(input:WaitForChild("Map") :: InputAction).Pressed:Connect(function()
	showPage(if page == "MAP" then "CAMERAS" else "MAP")
end);
(input:WaitForChild("Alerts") :: InputAction).Pressed:Connect(goToNoise)
noiseButton.Activated:Connect(goToNoise)
zoomButton.Activated:Connect(toggleZoom)
alarmButton.Activated:Connect(triggerAlarm);
(input:WaitForChild("SwitchFeed") :: InputAction).Pressed:Connect(switchFeed);
(input:WaitForChild("Zoom") :: InputAction).Pressed:Connect(toggleZoom);
(input:WaitForChild("Alarm") :: InputAction).Pressed:Connect(triggerAlarm)
window:GetPropertyChangedSignal("AbsoluteSize"):Connect(aim)

-- The server enforces the cooldown; this shows it.
RunService.Heartbeat:Connect(function()
	local now = workspace:GetServerTimeNow()
	local wait = math.ceil((workspace:GetAttribute("AlarmReadyAt") or 0) - now)
	local ready = wait <= 0
	setWorking(alarmButton, ready)
	local caption = if ready
		then "TRIGGER\nALARM"
		elseif now < workspace:GetAttribute("AlarmEndsAt") then "ALARM\nACTIVE"
		else `READY IN\n{wait}s`
	if alarmCaption.Text ~= caption then
		alarmCaption.Text = caption
	end
end)

-- Kept up to date while the tablet is away too, so the map and feed buttons show what the guard missed.
ReplicatedStorage:WaitForChild("NoisePing").OnClientEvent
	:Connect(function(position: Vector3, isThief: boolean?, tag: string?)
		table.insert(noises, 1, { position = position, time = os.clock(), isThief = isThief == true, tag = tag })
		noises[MAX_NOISES + 1] = nil

		local noise = marker(mapPage, NOISE_RED, "!", 22)
		noise.Position = toPosition(position)
		local fade = TweenInfo.new(NOISE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(noise, fade, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		Debris:AddItem(noise, NOISE_TIME)
	end)

-- Roles change between rounds, and old noises are no use in a new museum.
player:GetPropertyChangedSignal("Team"):Connect(function()
	table.clear(noises)
end)

RunService.Heartbeat:Connect(function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if gui.Enabled then
		local selectedFeed = feeds[selected]
		windowLost.Visible = selectedFeed ~= nil and isLost(selectedFeed)
		updateStrip()
		local noise = noises[1]
		setWorking(noiseButton, noise ~= nil)
		local caption = "NO NOISE\nYET"
		if noise then
			local age = math.floor(os.clock() - noise.time)
			local ago = if age < 60 then `{age}s ago` else `{age // 60}m ago`
			caption = `{noise.tag or (if noise.isThief then "THIEF" else "NOISE")}\n{ago}`
		end
		noiseCaption.Text = caption
	end
	if mapPage.Visible and root then
		you.Position = toPosition(root.Position)
		you.Rotation = math.deg(math.atan2(root.CFrame.LookVector.X, -root.CFrame.LookVector.Z))
	end
end)

local function updateClock()
	local minutes = math.floor(Lighting.ClockTime * 60)
	local hour = minutes // 60
	clock.Text = string.format("%02d:%02d %s", (hour - 1) % 12 + 1, minutes % 60, if hour < 12 then "AM" else "PM")
end
Lighting:GetPropertyChangedSignal("ClockTime"):Connect(updateClock)
updateClock()

local function isTablet(child: Instance): boolean
	return child:IsA("Tool") and child.Name == "Tablet"
end

local function addCharacter(character: Model)
	character.ChildAdded:Connect(function(child)
		if isTablet(child) then
			open()
		end
	end)
	character.ChildRemoved:Connect(function(child)
		if isTablet(child) then
			close()
		end
	end)
end

player.CharacterAdded:Connect(addCharacter)
player.CharacterRemoving:Connect(close)
if player.Character then
	addCharacter(player.Character)
end
