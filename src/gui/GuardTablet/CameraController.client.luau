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

local MuseumPlan = require(ReplicatedStorage:WaitForChild("MuseumPlan"))
local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

local WIDE_FOV, ZOOM_FOV = 105, 60 -- of the whole viewport; the window shows a bit under half of it
local SCREEN = Rect.new(0, 0, 810, 560)
local WINDOW = Rect.new(52, 43, 494, 384)
local THUMBNAILS = { -- the feeds after the one in the window
	Rect.new(504, 43, 710, 208),
	Rect.new(504, 219, 710, 384),
	Rect.new(52, 394, 272, 552),
	Rect.new(282, 394, 494, 552),
	Rect.new(504, 394, 710, 552),
}
local PAGE = Rect.new(52, 43, 710, 552) -- everything the window and thumbnails cover
local PLAN_SCALE = 0.84 -- pixels per stud on the map
local PLAN_CENTERS = { Vector2.new(168, 232), Vector2.new(490, 232) } -- the atrium on each storey, within the page
local NOISE_TIME = 10 -- seconds a noise stays on the map
local MAX_ALERTS = 7 -- rows on the alerts page

local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.SemiBold)
local WHITE = Color3.fromRGB(236, 240, 246)
local GREEN = "#6FD08C"
local ROOM_DARK = Color3.fromRGB(9, 11, 15)
local SCREEN_BLUE = Color3.fromRGB(27, 37, 60)
local EDGE = Color3.fromRGB(112, 116, 124)
local BLUE = ColorSequence.new(Color3.fromRGB(78, 100, 142), Color3.fromRGB(38, 52, 84))
local FLOOR = Color3.fromRGB(62, 78, 112)
local OPEN_FLOOR = Color3.fromRGB(38, 50, 78) -- upstairs, a hall open to the floor below
local GOLD = Color3.fromRGB(240, 190, 80)
local CYAN = Color3.fromRGB(110, 215, 255)
local NOISE_RED = Color3.fromRGB(200, 50, 45)
local RED = ColorSequence.new(Color3.fromRGB(142, 84, 94), Color3.fromRGB(86, 46, 56))

type Feed = { part: BasePart, room: MuseumPlan.Room }
type Alert = { position: Vector3, time: number, isThief: boolean, lostFeed: number? } -- lostFeed: a thief cut this feed
type AlertRow = { button: TextButton, title: TextLabel, place: TextLabel, age: TextLabel, feed: TextLabel }
type Thumbnail = { button: GuiButton, tag: TextLabel, viewport: ViewportFrame, view: Camera, feed: number, lost: Frame }

local gui = script.Parent :: ScreenGui
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local input = ReplicatedStorage:WaitForChild("TabletInput") :: InputContext

local feeds: { Feed } = {}
local selected = 1
local zoomed = false
local page = "CAM NETWORK" -- the open tab
local alerts: { Alert } = {} -- newest first
local unseen = 0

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
	Color = ColorSequence.new(Color3.fromRGB(58, 76, 116), SCREEN_BLUE),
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
label(
	statusBar,
	`Battery: <font color="{GREEN}">89%</font>  |  Server: <font color="{GREEN}">SYNCED</font>`,
	16,
	{ Position = UDim2.new(1, -412, 0, 0), Size = UDim2.new(0, 400, 1, 0), TextXAlignment = Enum.TextXAlignment.Right }
)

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
for _, tab in
	{
		{ name = "CAM NETWORK", y = 44, height = 170, working = true },
		{ name = "LOGS", y = 224, height = 100, working = false },
		{ name = "MAP", y = 334, height = 99, working = true },
		{ name = "ALERTS", y = 443, height = 100, working = true },
	}
do
	local holder = button(Rect.new(7, tab.y, 43, tab.y + tab.height), BLUE, tab.working)
	local text = label(holder, tab.name, 15, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(tab.height, 36),
		Rotation = -90,
		TextTransparency = if tab.working then 0 else 0.5,
	})
	tabs[tab.name] = { button = holder, label = text }
end

-- Right-hand actions. Icons are drawn in a 40 x 40 box.
local function action(y: number, text: string, colors: ColorSequence, working: boolean): (TextButton, Frame, TextLabel)
	local holder = button(Rect.new(726, y, 800, y + 114), colors, working)
	local icon = Ui.create("Frame", {
		Position = UDim2.fromOffset(17, 16),
		Size = UDim2.fromOffset(40, 40),
		BackgroundTransparency = 1,
		Parent = holder,
	})
	local caption = label(holder, text, 13, {
		Position = UDim2.fromOffset(0, 62),
		Size = UDim2.new(1, 0, 0, 40),
		TextTransparency = if working then 0 else 0.5,
	})
	return holder, icon, caption
end

local FADED = Color3.fromRGB(136, 146, 164)
local DARK = Color3.fromRGB(48, 60, 86)

local switchButton, switchIcon = action(44, "SWITCH\nFEED", BLUE, true)
Ui.line(switchIcon, { Vector2.new(5, 19), Vector2.new(5, 11), Vector2.new(34, 11) }, WHITE, 4)
Ui.line(switchIcon, { Vector2.new(27, 4), Vector2.new(34, 11), Vector2.new(27, 18) }, WHITE, 4)
Ui.line(switchIcon, { Vector2.new(35, 21), Vector2.new(35, 29), Vector2.new(6, 29) }, WHITE, 4)
Ui.line(switchIcon, { Vector2.new(13, 22), Vector2.new(6, 29), Vector2.new(13, 36) }, WHITE, 4)

local zoomButton, zoomIcon = action(171, "ZOOM", BLUE, true)
stroke(Ui.box(zoomIcon, 4, 4, 23, 23, DARK, 12), WHITE, 3.5)
Ui.line(zoomIcon, { Vector2.new(24, 24), Vector2.new(37, 37) }, WHITE, 5)
Ui.line(zoomIcon, { Vector2.new(10, 15.5), Vector2.new(21, 15.5) }, WHITE, 3).ZIndex = 2
local zoomPlus = Ui.line(zoomIcon, { Vector2.new(15.5, 10), Vector2.new(15.5, 21) }, WHITE, 3)
zoomPlus.ZIndex = 2

local alarmButton, bellIcon, alarmCaption = action(298, "TRIGGER\nALARM", RED, true)
Ui.box(bellIcon, 17, 1, 6, 8, WHITE, 3)
Ui.box(bellIcon, 9, 4, 22, 30, WHITE, 11)
Ui.box(bellIcon, 5, 25, 30, 6, WHITE, 3)
Ui.box(bellIcon, 15, 31, 10, 7, WHITE, 4)

local _, photoIcon = action(425, "TAKE\nPHOTO", BLUE, false)
Ui.box(photoIcon, 12, 4, 16, 12, FADED, 3)
Ui.box(photoIcon, 1, 9, 38, 27, FADED, 5)
Ui.box(photoIcon, 11, 13, 18, 18, DARK, 9)
Ui.box(photoIcon, 15, 17, 10, 10, FADED, 5)

-- The first-person camera locks the mouse; a visible Modal button frees it for the tablet.
Ui.create("TextButton", { Size = UDim2.new(), Text = "", BackgroundTransparency = 1, Modal = true, Parent = gui })

-- Feeds ----------------------------------------------------------------------

-- Stills of each room. ViewportFrames can't show the live world, so only the window is live.
local thumbnails: { Thumbnail } = {}
for _, rect in THUMBNAILS do
	local holder = Ui.create("TextButton", {
		Position = UDim2.fromOffset(rect.Min.X, rect.Min.Y),
		Size = UDim2.fromOffset(rect.Width, rect.Height),
		Text = "",
		BackgroundColor3 = ROOM_DARK,
		Parent = tablet,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 8), Parent = holder })
	stroke(holder, EDGE, 1.5)
	local viewport = Ui.create("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(120, 126, 140),
		LightColor = Color3.fromRGB(150, 150, 150),
		LightDirection = Vector3.new(-0.4, -1, -0.6),
		Parent = holder,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 8), Parent = viewport })
	local view = Ui.create("Camera", { FieldOfView = 70, Parent = viewport })
	viewport.CurrentCamera = view
	table.insert(thumbnails, {
		button = holder,
		tag = feedTag(holder, 14),
		viewport = viewport,
		view = view,
		feed = 0,
		lost = signalLost(holder, 16),
	})
end

local stills: { [number]: Folder } = {} -- by feed; kept while the tablet is open, as copying a gallery is slow

-- Copies of the parts in a feed's room and of the exhibit on show there, without the tags and prompts of the real ones.
local function getStill(index: number): Folder
	local still = stills[index]
	if not still then
		still = Instance.new("Folder")
		stills[index] = still
		local room = feeds[index].part.Parent :: Instance
		local bay = (room.Parent :: Instance):FindFirstChild(`Bay_{feeds[index].room.Id}`)
		for _, source in { room, bay } :: { Instance } do
			for _, part in source:GetDescendants() do
				if part:IsA("BasePart") and part.Transparency < 1 and part.Name ~= "CameraPart" then
					local copy = part:Clone()
					copy:ClearAllChildren()
					for _, tag in copy:GetTags() do
						copy:RemoveTag(tag)
					end
					copy.Parent = still
				end
			end
		end
	end
	return still
end

local function isLost(feed: Feed): boolean
	return feed.part:GetAttribute("DisabledUntil") ~= nil
end

local function drawThumbnail(thumbnail: Thumbnail, index: number)
	local feed = feeds[index]
	thumbnail.feed = index
	thumbnail.tag.Text = `Feed {index} · {feed.room.Title}`
	thumbnail.view.CFrame = feed.part.CFrame
	getStill(index).Parent = thumbnail.viewport
end

-- A page that covers the feeds while its tab is open.
local function addPage(): Frame
	local result = Ui.box(tablet, PAGE.Min.X, PAGE.Min.Y, PAGE.Width, PAGE.Height, SCREEN_BLUE)
	result.ZIndex = 2
	result.Active = true -- keeps clicks off the thumbnails underneath
	result.Visible = false
	stroke(result, SCREEN_BLUE, 4) -- hides the outlines of the window and thumbnails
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
			local longest = 1 -- letters in its longest word, which must fit on a line
			for word in room.Title:gmatch("%S+") do
				longest = math.max(longest, #word)
			end
			label(box, room.Title, math.min(8, long / longest / 0.68), {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 8), -- below the camera's button
				Size = if narrow then UDim2.fromOffset(long - 20, w - 4) else UDim2.fromOffset(long, h - 22),
				Rotation = if narrow then -90 else 0,
				TextWrapped = true,
				LineHeight = 0.9,
				TextTransparency = 0.15,
			})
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

-- Alerts ---------------------------------------------------------------------

-- The latest noises and thieves the alarm spotted, newest first.
local alertsPage = addPage()
label(alertsPage, "RECENT ALERTS", 17, { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 24) })
pageHint(alertsPage, "Pick an alert to watch the nearest camera")
local noAlerts = label(alertsPage, "Nothing heard yet", 16, { Size = UDim2.fromScale(1, 1) })

local alertRows: { AlertRow } = {}
for i = 1, MAX_ALERTS do
	local holder = Ui.create("TextButton", {
		Position = UDim2.fromOffset(24, 8 + 53 * i),
		Size = UDim2.fromOffset(610, 47),
		Text = "",
		BackgroundColor3 = DARK,
		Parent = alertsPage,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 8), Parent = holder })
	stroke(holder, EDGE, 1.5)
	marker(holder, NOISE_RED, "!", 24).Position = UDim2.fromOffset(28, 23)
	local function text(y: number, size: number, alignment: Enum.TextXAlignment): TextLabel
		return label(holder, "", size, {
			Position = UDim2.fromOffset(54, y),
			Size = UDim2.new(1, -70, 0, 20),
			TextXAlignment = alignment,
		})
	end
	alertRows[i] = {
		button = holder,
		title = text(4, 15, Enum.TextXAlignment.Left),
		place = text(23, 13, Enum.TextXAlignment.Left),
		age = text(4, 13, Enum.TextXAlignment.Right),
		feed = text(23, 13, Enum.TextXAlignment.Right),
	}
end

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

local function drawAlerts()
	unseen = 0
	noAlerts.Visible = #alerts == 0
	for i, row in alertRows do
		local alert = alerts[i]
		row.button.Visible = alert ~= nil
		if alert then
			local room = getRoom(alert.position)
			local age = math.floor(os.clock() - alert.time)
			row.title.Text = if alert.lostFeed
				then `Feed {alert.lostFeed} lost`
				elseif alert.isThief then "Thief spotted by the alarm"
				else "Noise"
			row.place.Text = `{room.Title}, {if locate(alert.position) == 0 then "ground" else "upper"} floor`
			row.age.Text = if age < 60 then `{age}s ago` else `{age // 60}m {age % 60}s ago`
			row.feed.Text = `Feed {getNearestFeed(room)}`
		end
	end
end

Ui.fit(gui, tablet, Vector2.new(960, 720))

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
	alertsPage.Visible = name == "ALERTS"
	setWorking(zoomButton, name == "CAM NETWORK")
	for tabName, tab in tabs do
		(tab.button:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = if tabName == name then WHITE else EDGE
	end
end

local function showFeed(index: number)
	if index ~= selected then
		playSwitchEffect()
	end
	selected = index
	showPage("CAM NETWORK")
	for i, room in roomButtons do
		room.BackgroundColor3 = if i == index then GOLD else DARK
		room.TextColor3 = if i == index then ROOM_DARK else WHITE
	end
	windowTag.Text = `Feed {index} · {feeds[index].room.Title}`
	for slot, thumbnail in thumbnails do
		thumbnail.button.Visible = slot < #feeds
		if slot < #feeds then
			drawThumbnail(thumbnail, (index + slot - 1) % #feeds + 1)
		end
	end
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
	tabs["CAM NETWORK"].label.Text = `CAM NETWORK ({#feeds})`

	gui.Enabled = true
	input.Enabled = true
	player:SetAttribute("TabletOpen", true) -- RoleLighting turns on night vision for the feeds
	camera.CameraType = Enum.CameraType.Scriptable
	setZoomed(false)
	drawPlan()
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
	for _, still in stills do
		still:Destroy()
	end
	table.clear(stills)
	clearPlan()
	table.clear(feeds)
	camera.FieldOfView = 70
	camera.CameraType = Enum.CameraType.Custom
end

-- Wiring ---------------------------------------------------------------------

local function switchFeed()
	showFeed(selected % #feeds + 1)
end

local function toggleZoom()
	if page == "CAM NETWORK" then
		setZoomed(not zoomed)
	end
end

local function triggerAlarm()
	ReplicatedStorage.TriggerAlarm:FireServer()
end

for _, thumbnail in thumbnails do
	thumbnail.button.Activated:Connect(function()
		showFeed(thumbnail.feed)
	end)
end
for i, row in alertRows do
	row.button.Activated:Connect(function()
		showFeed(getNearestFeed(getRoom(alerts[i].position)))
	end)
end
for name, tab in tabs do
	tab.button.Activated:Connect(function()
		showPage(name)
	end)
end
for binding, name in { Map = "MAP", Alerts = "ALERTS" } do
	(input:WaitForChild(binding) :: InputAction).Pressed:Connect(function()
		showPage(if page == name then "CAM NETWORK" else name)
	end)
end
switchButton.Activated:Connect(switchFeed)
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

-- Kept up to date while the tablet is away too, so the map and alerts show what the guard missed.
ReplicatedStorage:WaitForChild("NoisePing").OnClientEvent:Connect(function(position: Vector3, isThief: boolean?)
	table.insert(alerts, 1, { position = position, time = os.clock(), isThief = isThief == true })
	alerts[MAX_ALERTS + 1] = nil
	unseen = math.min(unseen + 1, MAX_ALERTS)

	local noise = marker(mapPage, NOISE_RED, "!", 22)
	noise.Position = toPosition(position)
	local fade = TweenInfo.new(NOISE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(noise, fade, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
	Debris:AddItem(noise, NOISE_TIME)
end)

-- A thief cutting a feed is an alert too. The server sets "DisabledUntil" on the CameraPart; a camera that works
-- again, or one already dark when we joined, adds nothing.
local function watchCamera(part: Instance)
	part:GetAttributeChangedSignal("DisabledUntil"):Connect(function()
		if part:GetAttribute("DisabledUntil") == nil then
			return
		end
		-- The camera hangs high; the alert belongs to the room's floor.
		local room = MuseumPlan.GetRoom(part:GetAttribute("Room") :: string) :: MuseumPlan.Room
		local position = (part :: BasePart).Position
		table.insert(alerts, 1, {
			position = Vector3.new(position.X, MuseumPlan.GetCenter(room).Position.Y + 3, position.Z),
			time = os.clock(),
			isThief = false,
			lostFeed = part:GetAttribute("Feed") :: number,
		})
		alerts[MAX_ALERTS + 1] = nil
		unseen = math.min(unseen + 1, MAX_ALERTS)
	end)
end
CollectionService:GetInstanceAddedSignal("CameraPart"):Connect(watchCamera)
for _, part in CollectionService:GetTagged("CameraPart") do
	watchCamera(part)
end

-- Roles change between rounds, and alerts are no use in a new museum.
player:GetPropertyChangedSignal("Team"):Connect(function()
	table.clear(alerts)
	unseen = 0
end)

RunService.Heartbeat:Connect(function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if gui.Enabled and page == "ALERTS" then
		drawAlerts()
	end
	local alertsText = if unseen > 0 then `ALERTS ({unseen})` else "ALERTS"
	if tabs["ALERTS"].label.Text ~= alertsText then
		tabs["ALERTS"].label.Text = alertsText
	end
	if gui.Enabled then
		local selectedFeed = feeds[selected]
		windowLost.Visible = selectedFeed ~= nil and isLost(selectedFeed)
		for _, thumbnail in thumbnails do
			local feed = feeds[thumbnail.feed]
			thumbnail.lost.Visible = feed ~= nil and isLost(feed)
		end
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
