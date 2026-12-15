--!strict
-- How-to-play cards. The card for your role shows once, when your first round with that role starts, and any time on the
-- Help key (or the button, which is there in the lobby). It never takes over the screen: one tap closes it, it hides
-- itself after a while, and it doesn't block movement. Key names are read from the input actions, not written here.
-- On a computer the keys for your role are also listed in the bottom left corner for the whole round.
-- The card's Settings button turns it into the settings (Keys.SETTINGS), which are saved with the player's data.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Keys = require(ReplicatedStorage:WaitForChild("Keys"))

local SHOW_TIME = 30 -- seconds before a card hides itself
local OBJECTIVE_TIME = 6 -- seconds before the role objective banner fades out
local OBJECTIVES = {
	Thieves = "Hold to steal at a gold diamond, then hold again at a green E to get the loot out.",
	Guards = "Watch the gold diamonds. Hold the beam on moving thieves (2 seconds on a hidden one) and accuse suspicious statues.",
}
local PANEL = Color3.fromRGB(15, 34, 52)
local WHITE = Color3.fromRGB(240, 240, 245)
local GOLD = Color3.fromRGB(255, 208, 108)
local MINT = Color3.fromRGB(115, 237, 200)
local SKY = Color3.fromRGB(129, 209, 255)
local SLATE = Color3.fromRGB(36, 65, 88)
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

-- The take-over prompt is made by the server on every blend prop, with its own key.
local function getPoseKey(): string
	for _, prop in CollectionService:GetTagged("BlendProp") do
		local prompt = prop:FindFirstChild("TakeoverPrompt")
		if prompt and prompt:IsA("ProximityPrompt") then
			local device = Keys.Device()
			if device == "Touch" then
				return "Take over"
			end
			return Keys.Label(if device == "Gamepad" then prompt.GamepadKeyCode else prompt.KeyboardKeyCode)
		end
	end
	return "Take over" -- no figure to take over yet
end

local function key(name: string): string
	return `<b>[{name}]</b>`
end

-- The key strip remains available after closing the card. Keep the five essentials on one screen.
local function getCards(): { [string]: { string } }
	local device = Keys.Device()
	local hold = if device == "Touch" then "Hold the prompt" else `Hold {key(if device == "Gamepad" then "X" else "E")}`
	local tools = if device == "Touch" then "Flashlight" elseif device == "Gamepad" then "L1 / R1" else "Tools 1–3"
	local accuse = Keys.Get("AccuseInput", "Accuse")
	return {
		Thieves = {
			"Get enough loot out before time is up.",
			`{hold} at loot, then at a green E.`,
			`{key(Keys.Get("MovementInput", "Camouflage"))} by a wall, facing any way.`,
			`{key(getPoseKey())} at a statue. Turn until the ring on screen closes, then {key(
				Keys.Get("ThiefInput", "NextPose")
			)} to match its pose.`,
			"Stay still once your pose locks.",
		},
		Guards = {
			"Keep thieves below their loot quota.",
			`{key(tools)} Hold the beam on thieves.`,
			if device == "Touch"
				then `Face a statue up close. Tap {key(accuse)}.`
				else `{key(accuse)} Accuse a statue up close.`,
			`{key(Keys.Get("MovementInput", "Sprint"))} Sprint without tiring.`,
			"Locked poses need an accusation.",
		},
	}
end

local TITLES = { Thieves = "THIEF  /  Steal the loot", Guards = "GUARD  /  Protect the exhibits" }
local OTHER = { Thieves = "Guards", Guards = "Thieves" }

-- Interface ------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "Help"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4 -- above the lobby SHOP button (3), which would cover the card
gui.Enabled = true
gui.Parent = playerGui

local card = Instance.new("Frame")
card.Name = "RoleGuide"
card.BackgroundColor3 = PANEL
card.BackgroundTransparency = 0.025
card.Visible = false
card.Parent = gui
Instance.new("UICorner", card).CornerRadius = UDim.new(0.05, 0)
local border = Instance.new("UIStroke")
border.Color = GOLD
border.Transparency = 0.3
border.Thickness = 2
border.Parent = card
local limit = Instance.new("UISizeConstraint")
limit.Parent = card
local padding = Instance.new("UIPadding")
padding.PaddingTop, padding.PaddingBottom = UDim.new(0.035, 0), UDim.new(0.035, 0)
padding.PaddingLeft, padding.PaddingRight = UDim.new(0.035, 0), UDim.new(0.035, 0)
padding.Parent = card
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0.016, 0)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.VerticalAlignment = Enum.VerticalAlignment.Center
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

local function fitText(label: TextLabel | TextButton, maxSize: number): UITextSizeConstraint
	label.TextScaled = true
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = maxSize
	constraint.Parent = label
	return constraint
end

local title = createLabel(1, 22, Enum.Font.GothamBold, GOLD)
title.AutomaticSize = Enum.AutomaticSize.None
title.Size = UDim2.fromScale(1, 0.12)
local titleSize = fitText(title, 22)

local guide = Instance.new("Frame")
guide.Name = "Steps"
guide.LayoutOrder = 2
guide.BackgroundTransparency = 1
guide.Parent = card
local lineList = Instance.new("UIListLayout")
lineList.SortOrder = Enum.SortOrder.LayoutOrder
lineList.Padding = UDim.new(0.025, 0)
lineList.Parent = guide

local lines: { TextLabel } = {}
local sizes: { UITextSizeConstraint } = {}
local badges: { TextLabel } = {}
for i, icon in { "◆", "1", "2", "3", "★" } do
	local row = Instance.new("Frame")
	row.LayoutOrder = i
	row.Size = UDim2.fromScale(1, 0.18)
	row.BackgroundColor3 = SLATE
	row.BackgroundTransparency = if i == 1 or i == 5 then 0.55 else 0.1
	row.Parent = guide
	Instance.new("UICorner", row).CornerRadius = UDim.new(0.2, 0)
	local badge = createLabel(i, 16, Enum.Font.GothamBold, PANEL)
	badge.AutomaticSize = Enum.AutomaticSize.None
	badge.Position = UDim2.fromScale(0.014, 0.12)
	badge.Size = UDim2.fromScale(0.085, 0.76)
	badge.TextXAlignment = Enum.TextXAlignment.Center
	badge.BackgroundTransparency = 0
	badge.Text = icon
	badge.Parent = row
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0.25, 0)
	fitText(badge, 17)
	badges[i] = badge

	local line = createLabel(i, 16, Enum.Font.GothamMedium, if i == 5 then GOLD else WHITE)
	line.AutomaticSize = Enum.AutomaticSize.None
	line.Position = UDim2.fromScale(0.12, 0.045)
	line.Size = UDim2.fromScale(0.865, 0.91)
	line.Parent = row
	sizes[i] = fitText(line, 17)
	lines[i] = line
end

local function createButton(order: number, text: string): TextButton
	local button = Instance.new("TextButton")
	button.LayoutOrder = order
	button.Size = UDim2.fromScale(1, 0.16)
	button.BackgroundColor3 = SLATE
	button.Font = Enum.Font.GothamBold
	button.TextColor3 = WHITE
	button.Text = text
	button.Parent = card
	Instance.new("UICorner", button).CornerRadius = UDim.new(0.2, 0)
	fitText(button, 16 * Keys.TextScale())
	return button
end

local function pair(order: number, left: TextButton, right: TextButton): Frame
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.Size = UDim2.fromScale(1, 0.145)
	row.BackgroundTransparency = 1
	row.Parent = card
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0.02, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	left.Size, right.Size = UDim2.fromScale(0.51, 1), UDim2.fromScale(0.47, 1)
	left.Parent, right.Parent = row, row
	return row
end

local switchButton = createButton(1, "")
local replayButton = createButton(2, "Replay tutorial")
local lobbyRow = pair(7, switchButton, replayButton)
local closeButton = createButton(1, "Got it")
local settingsButton = createButton(2, "Settings")
closeButton.BackgroundColor3 = Color3.fromRGB(12, 123, 95)
local actions = pair(9, closeButton, settingsButton)

-- On a short phone the title and actions share a row above the five steps.
-- Keep the action area below free for the guard powers and thief pose buttons.
local function layoutCard()
	local area = gui.AbsoluteSize
	local scale = Keys.TextScale()
	local lobby = localPlayer.Team == nil
	local touch = Keys.Device() == "Touch"
	local short = area.Y < 480
	local guard = localPlayer.Team and localPlayer.Team.Name == "Guards"
	local compact = touch and not lobby and short
	-- Match the top edges in GuardPowerClient and TouchControls, with breathing room.
	local controls = if guard then 160 else 170
	local reserve = if touch and not lobby then math.min(controls, area.Y * 0.54) else 0
	local top = if not lobby
			and not touch
			and not guard
			and not short
		then math.ceil(196 * math.min(area.X / 1408, area.Y / 710))
		else 0
	local center = touch or lobby or short or area.X < 800
	local landscape = area.X > area.Y and (touch or short)
	local width = if landscape then 0.54 else 0.94
	local x = if lobby and landscape then 0.58 elseif center then 0.5 else 0.012
	card.AnchorPoint = Vector2.new(if center then 0.5 else 0, 0.5)
	card.Position = UDim2.new(x, 0, 0.5, (top - reserve) * 0.5)
	card.Size = UDim2.new(width, 0, 0.965, -top - reserve)
	limit.MaxSize = Vector2.new(456 * scale, (if lobby then 400 else 344) * scale)
	actions.LayoutOrder = if compact then 1 else 9
	actions.Size = UDim2.fromScale(1, if compact then 0.24 else 0.145)
	title.Parent = if compact then actions else card
	title.LayoutOrder = if compact then 0 else 1
	title.Size = if compact then UDim2.fromScale(0.36, 1) else UDim2.fromScale(1, 0.12)
	if not lobby and guide.Visible then
		title.Text = if compact
			then (if guard then "GUARD" else "THIEF")
			else (if guard then TITLES.Guards else TITLES.Thieves)
	end
	closeButton.Size = UDim2.fromScale(if compact then 0.29 else 0.51, 1)
	settingsButton.Size = UDim2.fromScale(if compact then 0.31 else 0.47, 1)
	guide.Size = UDim2.fromScale(1, if lobby then 0.535 elseif compact then 0.735 else 0.695)
	titleSize.MaxTextSize = 22 * scale
	for _, size in sizes do
		size.MaxTextSize = 17 * scale
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutCard)
localPlayer:GetAttributeChangedSignal("LargeText"):Connect(layoutCard)

local toggles = {}
for i, setting in Keys.SETTINGS do
	local button = createButton(2 + i, "")
	button.Visible = false
	local function draw()
		button.Text = `{setting.label}: {if localPlayer:GetAttribute(setting.name) then "ON" else "OFF"}`
	end
	draw()
	localPlayer:GetAttributeChangedSignal(setting.name):Connect(draw)
	button.Activated:Connect(function()
		local remote = ReplicatedStorage:WaitForChild(Keys.SettingRemote) :: RemoteEvent
		remote:FireServer(setting.name, not localPlayer:GetAttribute(setting.name))
	end)
	table.insert(toggles, button)
end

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
local openedInRound = false -- read at round end, when the team is already gone
local bannerId = 0 -- each banner shown or closed invalidates the earlier one's fade timer

local strip = Instance.new("TextLabel")
strip.AnchorPoint = Vector2.new(0, 1)
strip.Position = UDim2.new(0, 12, 1, -12)
strip.AutomaticSize = Enum.AutomaticSize.XY
strip.BackgroundColor3 = PANEL
strip.BackgroundTransparency = 0.35
strip.Font = Enum.Font.Gotham
strip.TextSize = 13
strip.TextColor3 = WHITE
strip.TextXAlignment = Enum.TextXAlignment.Left
strip.RichText = true
strip.Visible = false
strip.Parent = gui
Instance.new("UICorner", strip).CornerRadius = UDim.new(0, 8)
local stripPadding = Instance.new("UIPadding")
stripPadding.PaddingTop, stripPadding.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
stripPadding.PaddingLeft, stripPadding.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
stripPadding.Parent = strip

local function stripText(role: string): string
	local rows = if role == "Guards"
		then {
			"<b>[1, 2, 3]</b> tools, click to use",
			`{key(Keys.Get("AccuseInput", "Accuse"))} accuse`,
			`{key(Keys.Get("PowerInput", "Power"))} power`,
		}
		else {
			`{key("E")} steal or grab (hold)`,
			`{key(getPoseKey())} take over a figure`,
			`{key(Keys.Get("MovementInput", "Camouflage"))} blend in`,
			`{key(Keys.Get("ThiefInput", "NextPose"))} change pose`,
			`{key(Keys.Get("ThiefInput", "TurnLeft"))} {key(Keys.Get("ThiefInput", "TurnRight"))} turn`,
			`{key(Keys.Get("TauntInput", "Taunt"))} wave`,
		}
	table.insert(rows, `{key(Keys.Get("MovementInput", "Sprint"))} run`)
	table.insert(rows, `{key(Keys.Get("MapInput", "Toggle"))} map`)
	table.insert(rows, `{key(Keys.Get("HelpInput", "Help"))} how to play`)
	return table.concat(rows, "\n")
end

local function placeStrip()
	local team = localPlayer.Team
	local visible = team ~= nil
		and OBJECTIVES[team.Name] ~= nil
		and workspace:GetAttribute("RoundState") == "InGame"
		and Keys.Device() == "Keyboard"
		and not shown
		and not localPlayer:GetAttribute("TabletOpen")
	strip.TextSize = 13 * Keys.TextScale()
	if visible and not strip.Visible then
		strip.Text = stripText((team :: Team).Name)
	end
	strip.Visible = visible
end

local function nameHelpKey()
	local small = localPlayer.Team ~= nil -- in a round: a small "?" for touch screens, which have no Help key
	openButton.Size = if small then UDim2.fromOffset(44, 44) else UDim2.fromOffset(150, 38)
	openButton.Text = if small
		then "?"
		elseif Keys.Device() == "Touch" then "How to play"
		else `How to play  {key(Keys.Get("HelpInput", "Help"))}`
end

-- The button is there in the lobby, and in a round on a touch screen.
local function placeOpenButton()
	openButton.Visible = not shown
		and workspace:GetAttribute("RoundState") ~= nil
		and not localPlayer:GetAttribute("TabletOpen")
		and not localPlayer:GetAttribute("IntroPlaying")
		and not localPlayer:GetAttribute("ShopOpen") -- the button would draw over the shop
		and (localPlayer.Team == nil or Keys.Device() == "Touch")
	if openButton.Visible then
		nameHelpKey()
		-- In the lobby the shop buttons stand in a column on the left edge (LobbyShop, T171), the top one (INVITE) at half
		-- the screen's height: on a touch screen this button goes to the right of the column, on a computer above it
		local lobby = localPlayer.Team == nil
		local beside = lobby and Keys.Device() == "Touch"
		openButton.Position = UDim2.new(0, if beside then 96 else 12, 0.5, if lobby and not beside then -44 else 0)
	end
end

local function hide()
	shown = nil
	card.Visible = false
	placeOpenButton()
end

local function show(role: string)
	local text = getCards()[role]
	local accent = if role == "Thieves" then MINT else SKY
	title.Text = TITLES[role]
	title.TextColor3 = accent
	border.Color = accent
	local size = Keys.TextScale()
	bannerTitle.TextSize, bannerText.TextSize = 15 * size, 14 * size
	for _, button in toggles do
		button.Visible = false
	end
	guide.Visible = true
	settingsButton.Text = "Settings"
	for i, line in lines do
		line.Text = text[i]
		badges[i].BackgroundColor3 = if i == 5 then GOLD else accent
	end
	lobbyRow.Visible = localPlayer.Team == nil
	switchButton.Text = if role == "Thieves" then "Guard guide" else "Thief guide"
	closeButton.Text = if Keys.Device() == "Touch" then "Got it" else `Got it  [{Keys.Get("HelpInput", "Help")}]`
	shown = role
	shownAt = os.clock()
	openedInRound = localPlayer.Team ~= nil
	layoutCard()
	banner.Visible = false
	bannerId += 1
	card.Visible = true
	openButton.Visible = false
end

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
	if shown or localPlayer:GetAttribute("BlendMode") or localPlayer:GetAttribute("IntroPlaying") then
		return -- the open card already says the goal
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
		and not localPlayer:GetAttribute("IntroPlaying")
		and not localPlayer:GetAttribute(`HelpSeen{team.Name}`)
	then
		localPlayer:SetAttribute(`HelpSeen{team.Name}`, true) -- kept for this session only
		show(team.Name)
	end
end

local function toggle()
	if
		localPlayer:GetAttribute("ShopOpen")
		or localPlayer:GetAttribute("TabletOpen")
		or localPlayer:GetAttribute("IntroPlaying")
	then
		return -- D-pad down is the tablet's alerts
	end
	if shown then
		hide()
	else
		show(if localPlayer.Team then localPlayer.Team.Name else "Thieves")
	end
end

closeButton.Activated:Connect(hide)
settingsButton.Activated:Connect(function()
	if not shown then
		return
	elseif not guide.Visible then
		show(shown) -- back to the card
		return
	end
	title.Text = "SETTINGS"
	guide.Visible, lobbyRow.Visible = false, false
	for _, button in toggles do
		button.Visible = true
	end
	settingsButton.Text = "Back"
	shownAt = os.clock()
end)
replayButton.Activated:Connect(function()
	hide()
	localPlayer:SetAttribute("ReplayTutorial", os.clock()) -- Tutorial.client.luau listens
end)
openButton.Activated:Connect(toggle)
switchButton.Activated:Connect(function()
	if shown then
		show(OTHER[shown])
	end
end);
(ReplicatedStorage:WaitForChild("HelpInput"):WaitForChild("Help") :: InputAction).Pressed:Connect(toggle)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	placeOpenButton()
	if shown then
		show(shown)
	end
end)
placeOpenButton()

-- InGame can arrive while the last camera move and Skip button are still on screen.
localPlayer:GetAttributeChangedSignal("IntroPlaying"):Connect(showFirstTime)
workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
	if workspace:GetAttribute("RoundState") ~= "InGame" then
		banner.Visible = false
		bannerId += 1
		if openedInRound then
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
	placeOpenButton()
end)

RunService.Heartbeat:Connect(function()
	placeStrip()
	local tablet = localPlayer:GetAttribute("TabletOpen") -- the cards would draw over it
	if tablet or localPlayer:GetAttribute("BlendMode") then
		banner.Visible = false
	end
	local expired = localPlayer.Team and os.clock() - shownAt > SHOW_TIME
	if shown and (tablet or localPlayer:GetAttribute("ShopOpen") or expired) then
		hide()
	elseif not shown then
		placeOpenButton()
	end
end)
