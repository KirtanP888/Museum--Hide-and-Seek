--!strict
-- How-to-play cards. The card for your role shows once, when your first round with that role starts, and any time on the
-- Help key (or the button, which is there in the lobby). It never takes over the screen: one tap closes it, it hides
-- itself after a while, and it doesn't block movement. Key names are read from the input actions, not written here.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local SHOW_TIME = 30 -- seconds before a card hides itself
local OBJECTIVE_TIME = 6 -- seconds before the role objective banner fades out
local OBJECTIVES = {
	Thieves = "Steal loot and carry it out an exit before time runs out, and blend in whenever a guard is near.",
	Guards = "Find and catch every thief before time runs out: statues, props and walls can be thieves.",
}
local PANEL = Color3.fromRGB(18, 20, 26)
local WHITE = Color3.fromRGB(240, 240, 245)
local GOLD = Color3.fromRGB(224, 163, 106)
local KEY_LABELS = {
	LeftShift = "Shift",
	RightShift = "Shift",
	ButtonB = "B",
	ButtonY = "Y",
	ButtonX = "X",
	ButtonL3 = "L3",
	ButtonR3 = "R3",
	DPadLeft = "D-pad left",
	DPadRight = "D-pad right",
	DPadUp = "D-pad up",
	DPadDown = "D-pad down",
}
-- What the on-screen button for each action says (TouchControls, the accuse button and the tablet).
local TOUCH_LABELS = {
	TurnLeft = "◀",
	TurnRight = "▶",
	NextPose = "POSE",
	Sprint = "RUN",
	Camouflage = "BLEND",
	Taunt = "WAVE",
	Accuse = "ACCUSE",
	SwitchFeed = "SWITCH",
	Zoom = "ZOOM",
	Map = "MAP",
	Alerts = "NOISE",
	Alarm = "ALARM",
}

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local function getDevice(): string
	local preferred = UserInputService.PreferredInput
	return if preferred == Enum.PreferredInput.Touch
		then "Touch"
		elseif preferred == Enum.PreferredInput.Gamepad then "Gamepad"
		else "Keyboard"
end

local function getKey(contextName: string, actionName: string): string
	local device = getDevice()
	if device == "Touch" then
		return (TOUCH_LABELS :: any)[actionName] or actionName
	end
	local context = ReplicatedStorage:WaitForChild(contextName)
	local binding = context:WaitForChild(actionName):WaitForChild(device) :: InputBinding
	return KEY_LABELS[binding.KeyCode.Name] or binding.KeyCode.Name
end

-- The take-over prompt is made by the server on every blend prop, with its own key.
local function getPoseKey(): string
	for _, prop in CollectionService:GetTagged("BlendProp") do
		local prompt = prop:FindFirstChild("TakeoverPrompt")
		if prompt and prompt:IsA("ProximityPrompt") then
			local device = getDevice()
			if device == "Touch" then
				return "Take over"
			end
			local code = if device == "Gamepad" then prompt.GamepadKeyCode else prompt.KeyboardKeyCode
			return KEY_LABELS[code.Name] or code.Name
		end
	end
	return "the prompt key" -- no figure to take over yet
end

local function key(name: string): string
	return `<b>[{name}]</b>`
end

local function getCards(): { [string]: { string } }
	local pose, left, right, nextPose =
		getPoseKey(),
		getKey("ThiefInput", "TurnLeft"),
		getKey("ThiefInput", "TurnRight"),
		getKey("ThiefInput", "NextPose")
	local sprint = getKey("MovementInput", "Sprint")
	local camouflage = getKey("MovementInput", "Camouflage")
	local feed, zoom, map =
		getKey("TabletInput", "SwitchFeed"), getKey("TabletInput", "Zoom"), getKey("TabletInput", "Map")
	local alerts, alarm = getKey("TabletInput", "Alerts"), getKey("TabletInput", "Alarm")
	return {
		Thieves = {
			"Steal loot (hold the prompt on a stand) and carry it out an exit until the team reaches the money quota. Almost anything else can be grabbed for a little cash: vases, lanterns, even benches. You can carry several pieces; heavy loot slows you and is easier to spot.",
			`Take the place of any statue or figure (not furniture): walk up and press {key(pose)}. Face the way it faces: {key(
				left
			)} and {key(right)} turn, {key(nextPose)} changes pose (a statue needs its own pose).`,
			`Blend in anywhere: press {key(camouflage)} next to a wall or any object and you take on its colours (plain walls hide best). It does nothing with nothing near you.`,
			`Run with {key(sprint)}. It uses stamina, and so does posing.`,
			"A guard's flashlight catches you in the open, and catches a posed thief who moves.",
			`Feeling bold? While posed, press {getKey("TauntInput", "Taunt")} to wave. Do it near a guard and stay free 5 seconds for Coins (three a round). The beam catches you mid-wave.`,
			"Decoy perk: hold it and click to leave a copy of yourself in your pose, then slip away. A beam held on it shows it up.",
			"Surprise: moving your camera while posed wears the disguise down. Stay still.",
		},
		Guards = {
			"Catch every thief before time runs out. If the thieves carry out enough money in loot, they win.",
			"Flashlight: aim with your camera. A thief is caught when the beam stays on them, or at once when you are close.",
			"Statues and walls can be thieves. Look for a statue that turned, changed or went missing, and for a shape on a wall.",
			`Sure of one? Face it up close and press {getKey("AccuseInput", "Accuse")} to accuse it: three a round, and a wrong guess puts your flashlight out for 4 seconds.`,
			`Tablet (pick it from your toolbar): {key(feed)} next feed, {key(zoom)} zoom, {key(map)} map, {key(alerts)} latest noise.`,
			`Surprise: the alarm ({key(alarm)} on the tablet) marks every thief who isn't posed, so they have to freeze.`,
		},
	}
end

local TITLES = { Thieves = "THIEF: HOW TO PLAY", Guards = "GUARD: HOW TO PLAY" }
local OTHER = { Thieves = "Guards", Guards = "Thieves" }

-- Interface ------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "Help"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4 -- above the lobby SHOP button (3), which would cover the card
gui.Enabled = true
gui.Parent = playerGui

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0, 0.5)
card.Position = UDim2.new(0, 12, 0.5, 0)
card.Size = UDim2.fromScale(0.9, 0)
card.AutomaticSize = Enum.AutomaticSize.Y
card.BackgroundColor3 = PANEL
card.BackgroundTransparency = 0.12
card.Visible = false
card.Parent = gui
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(380, math.huge)
limit.Parent = card
local padding = Instance.new("UIPadding")
padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
padding.Parent = card
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 8)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = card

local function createLabel(order: number, size: number, font: Enum.Font, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.LayoutOrder = order
	label.Size = UDim2.fromScale(1, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.RichText = true
	label.Parent = card
	return label
end

local title = createLabel(1, 18, Enum.Font.GothamBold, GOLD)
-- The lines scroll when the screen is too short for all of them.
local scroller = Instance.new("ScrollingFrame")
scroller.LayoutOrder = 2
scroller.Size = UDim2.fromScale(1, 0)
scroller.BackgroundTransparency = 1
scroller.BorderSizePixel = 0
scroller.ScrollBarThickness = 6
scroller.CanvasSize = UDim2.new()
scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroller.Parent = card
local lineList = Instance.new("UIListLayout")
lineList.Padding = UDim.new(0, 8)
lineList.SortOrder = Enum.SortOrder.LayoutOrder
lineList.Parent = scroller

local lineCount = 0
for _, text in getCards() do
	lineCount = math.max(lineCount, #text)
end
local lines = {}
for i = 1, lineCount do
	lines[i] = createLabel(i, 15, Enum.Font.Gotham, WHITE)
	lines[i].Size = UDim2.new(1, -10, 0, 0) -- clear of the scroll bar
	lines[i].Parent = scroller
end

local CARD_CHROME = 190 -- what the card's title, buttons and padding take, plus a margin around the card
local function fitLines()
	local camera = workspace.CurrentCamera :: Camera
	local room = math.max(100, camera.ViewportSize.Y - CARD_CHROME)
	scroller.Size = UDim2.new(1, 0, 0, math.min(lineList.AbsoluteContentSize.Y, room))
end
lineList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fitLines);
(workspace.CurrentCamera :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(fitLines)

local function createButton(order: number, text: string): TextButton
	local button = Instance.new("TextButton")
	button.LayoutOrder = order
	button.Size = UDim2.new(1, 0, 0, 34)
	button.BackgroundColor3 = Color3.fromRGB(44, 53, 72)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 15
	button.TextColor3 = WHITE
	button.Text = text
	button.Parent = card
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
	return button
end
local switchButton = createButton(7, "")
local closeButton = createButton(8, "Got it")

-- The objective banner: a small card at the top that says what to do this round, then fades away or closes on a tap.
local banner = Instance.new("CanvasGroup")
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 66) -- under the round clock
banner.Size = UDim2.fromScale(0.85, 0)
banner.AutomaticSize = Enum.AutomaticSize.Y
banner.BackgroundColor3 = PANEL
banner.BackgroundTransparency = 0.12
banner.Visible = false
banner.Parent = gui
Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 10)
local bannerLimit = Instance.new("UISizeConstraint")
bannerLimit.MaxSize = Vector2.new(420, math.huge)
bannerLimit.Parent = banner
local bannerPadding = Instance.new("UIPadding")
bannerPadding.PaddingTop, bannerPadding.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
bannerPadding.PaddingLeft, bannerPadding.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
bannerPadding.Parent = banner
local bannerList = Instance.new("UIListLayout")
bannerList.Padding = UDim.new(0, 2)
bannerList.SortOrder = Enum.SortOrder.LayoutOrder
bannerList.Parent = banner
local bannerTitle = createLabel(1, 15, Enum.Font.GothamBold, GOLD)
bannerTitle.Parent = banner
local bannerText = createLabel(2, 14, Enum.Font.Gotham, WHITE)
bannerText.Parent = banner
-- A button in the lobby, so a player on a phone can open the cards too.
local openButton = Instance.new("TextButton")
openButton.AnchorPoint = Vector2.new(0, 0.5)
openButton.Position = UDim2.new(0, 12, 0.5, 0)
openButton.Size = UDim2.fromOffset(150, 38)
openButton.BackgroundColor3 = PANEL
openButton.BackgroundTransparency = 0.12
openButton.Font = Enum.Font.GothamBold
openButton.TextSize = 15
openButton.TextColor3 = WHITE
openButton.RichText = true
openButton.Visible = false
openButton.Parent = gui
Instance.new("UICorner", openButton).CornerRadius = UDim.new(0, 10)

-- Behaviour ------------------------------------------------------------------

local shown: string? -- the role whose card is open
local shownAt = 0

local function hide()
	shown = nil
	card.Visible = false
	openButton.Visible = localPlayer.Team == nil and workspace:GetAttribute("RoundState") ~= nil
end

local function show(role: string)
	local text = getCards()[role]
	title.Text = TITLES[role]
	for i, line in lines do
		line.Text = text[i] or ""
		line.Visible = text[i] ~= nil
	end
	scroller.CanvasPosition = Vector2.zero
	switchButton.Visible = localPlayer.Team == nil -- in the lobby you can read the other role's card
	switchButton.Text = if role == "Thieves" then "Show the guard card" else "Show the thief card"
	shown = role
	shownAt = os.clock()
	card.Visible = true
	openButton.Visible = false
end

local bannerId = 0 -- each banner shown or closed invalidates the earlier one's fade timer

local function hideBanner(seconds: number)
	bannerId += 1
	local id = bannerId
	local fade = TweenService:Create(banner, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { GroupTransparency = 1 })
	fade.Completed:Connect(function()
		if id == bannerId then
			banner.Visible = false
		end
	end)
	fade:Play()
end

-- Says what the local player's role is for, once the cutscene (or its skip) has let go of the camera.
local function showBanner()
	local team = localPlayer.Team
	if not team or workspace:GetAttribute("RoundState") ~= "InGame" then
		return
	end
	local camera = workspace.CurrentCamera
	local waited = os.clock()
	while camera and camera.CameraType == Enum.CameraType.Scriptable and os.clock() - waited < 4 do
		RunService.RenderStepped:Wait()
	end
	if localPlayer.Team ~= team or workspace:GetAttribute("RoundState") ~= "InGame" then
		return
	end
	bannerTitle.Text = if team.Name == "Thieves" then "YOUR GOAL: STEAL" else "YOUR GOAL: CATCH"
	bannerText.Text = OBJECTIVES[team.Name]
	bannerId += 1
	local id = bannerId
	banner.GroupTransparency = 0
	banner.Visible = true
	task.delay(OBJECTIVE_TIME, function()
		if id == bannerId then
			hideBanner(0.6)
		end
	end)
end

-- A tap or click anywhere on the banner closes it. This listens on the banner itself: a full-size button inside it
-- would be laid out as a list item and stretch the banner into an empty box down the screen.
banner.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		hideBanner(0.2)
	end
end)

-- The card for this role opens by itself once, when a round starts with the player in it.
local function showFirstTime()
	local team = localPlayer.Team
	if
		team
		and workspace:GetAttribute("RoundState") == "InGame"
		and not localPlayer:GetAttribute(`HelpSeen{team.Name}`)
	then
		localPlayer:SetAttribute(`HelpSeen{team.Name}`, true) -- kept for this session only
		show(team.Name)
	end
end

local function toggle()
	if localPlayer:GetAttribute("TabletOpen") then
		return -- D-pad down is the tablet's alerts
	end
	if shown then
		hide()
	else
		show(if localPlayer.Team then localPlayer.Team.Name else "Thieves")
	end
end

closeButton.Activated:Connect(hide)
openButton.Activated:Connect(toggle)
switchButton.Activated:Connect(function()
	if shown then
		show(OTHER[shown])
	end
end);
(ReplicatedStorage:WaitForChild("HelpInput"):WaitForChild("Help") :: InputAction).Pressed:Connect(toggle)
local function nameHelpKey()
	openButton.Text = if getDevice() == "Touch"
		then "How to play"
		else `How to play  {key(getKey("HelpInput", "Help"))}`
	if shown then
		show(shown)
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(nameHelpKey)
nameHelpKey()

workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
	if workspace:GetAttribute("RoundState") ~= "InGame" then
		banner.Visible = false
		bannerId += 1
		if localPlayer.Team then
			hide() -- an in-round card isn't wanted in the next lobby
		end
	else
		task.spawn(showBanner)
	end
	showFirstTime()
end)
localPlayer:GetPropertyChangedSignal("Team"):Connect(function()
	if shown and localPlayer.Team and workspace:GetAttribute("RoundState") ~= "InGame" then
		hide() -- roles were just handed out; the cutscene is next
	end
	showFirstTime()
	openButton.Visible = not shown and localPlayer.Team == nil and workspace:GetAttribute("RoundState") ~= nil
end)

RunService.Heartbeat:Connect(function()
	if shown and localPlayer.Team and os.clock() - shownAt > SHOW_TIME then -- a card opened in the lobby stays
		hide()
	elseif not shown then
		openButton.Visible = localPlayer.Team == nil and workspace:GetAttribute("RoundState") ~= nil
	end
end)
