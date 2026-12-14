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
	Thieves = "Steal loot and carry it out an exit before time runs out, and blend in whenever a guard is near.",
	Guards = "Find and catch every thief before time runs out: statues, props and walls can be thieves.",
}
local PANEL = Color3.fromRGB(18, 20, 26)
local WHITE = Color3.fromRGB(240, 240, 245)
local GOLD = Color3.fromRGB(224, 163, 106)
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
	return "the prompt key" -- no figure to take over yet
end

local function key(name: string): string
	return `<b>[{name}]</b>`
end

-- Every action and its key on the device in use, for the foot of each card. Stealing, grabbing, smuggling, the fuse box
-- and camera cutting are prompts, on the engine's prompt key.
local function keyList(role: string): string
	if Keys.Device() == "Touch" then
		return "Controls: every action has an on-screen button, and prompts and the minimap can be tapped."
	end
	local gamepad = Keys.Device() == "Gamepad"
	local prompt = if gamepad then "X" else "E"
	local shared = `{key(Keys.Get("MovementInput", "Sprint"))} run, {key(Keys.Get("MapInput", "Toggle"))} large map, `
		.. `{key(Keys.Get("HelpInput", "Help"))} this card`
	if role == "Guards" then
		local tools = if gamepad
			then `{key("L1")} {key("R1")} pick a tool, {key("R2")} use it`
			else `number keys pick a tool (flashlight, tablet, sensor), click uses it`
		return `Keys: {tools}, {key(Keys.Get("AccuseInput", "Accuse"))} accuse, {shared}.`
	end
	return `Keys: {key(prompt)} steal, grab and smuggle (hold), {key(getPoseKey())} take over or step out, `
		.. `{key(Keys.Get("MovementInput", "Camouflage"))} blend or stop, {key(Keys.Get("ThiefInput", "NextPose"))} pose, `
		.. `{key(Keys.Get("ThiefInput", "TurnLeft"))} {key(Keys.Get("ThiefInput", "TurnRight"))} turn, `
		.. `{key(Keys.Get("TauntInput", "Taunt"))} wave, {shared}. Caught: `
		.. `{key(Keys.Get("SpectateInput", "Previous"))} {key(Keys.Get("SpectateInput", "Next"))} watch others, `
		.. `{key(Keys.Get("SpectateInput", "Ping"))} ping, {key(Keys.Get("SpectateInput", "Mischief"))} spook.`
end

local function getCards(): { [string]: { string } }
	local pose, left, right, nextPose =
		getPoseKey(),
		Keys.Get("ThiefInput", "TurnLeft"),
		Keys.Get("ThiefInput", "TurnRight"),
		Keys.Get("ThiefInput", "NextPose")
	local sprint = Keys.Get("MovementInput", "Sprint")
	local camouflage = Keys.Get("MovementInput", "Camouflage")
	local feed, zoom, map =
		Keys.Get("TabletInput", "SwitchFeed"), Keys.Get("TabletInput", "Zoom"), Keys.Get("TabletInput", "Map")
	local alerts, alarm = Keys.Get("TabletInput", "Alerts"), Keys.Get("TabletInput", "Alarm")
	return {
		Thieves = {
			"Steal loot (hold the prompt on a stand) and carry it out an exit until the team reaches the money quota. Almost anything else can be grabbed for a little cash: vases, lanterns, even benches. You can carry several pieces; heavy loot slows you and is easier to spot.",
			`Take the place of any statue or figure (not furniture): walk up and press {key(pose)}. Face the way it faces: {key(
				left
			)} and {key(right)} turn, {key(nextPose)} changes pose (a statue needs its own pose). Turn until your marker on the floor ring is in the green arc: you are then locked in, stamina starts to run, and no flashlight can catch you unless you move or wave.`,
			`Blend in anywhere: press {key(camouflage)} next to a wall or any object and you take on its colours (plain walls hide best). It does nothing with nothing near you.`,
			`Run with {key(sprint)}. It uses stamina, and so does posing.`,
			"A guard's flashlight catches you in the open, and catches a posed thief who moves or is not lined up.",
			`Feeling bold? While posed, press {Keys.Get("TauntInput", "Taunt")} to wave. Do it near a guard and stay free 5 seconds for Gems (three a round). The beam catches you mid-wave. A wave you get away with gives back some stamina.`,
			"Your lobby perk shows top left. Smoke bombs, decoys and coins: hold it and click. Smoke and decoys work twice.",
			"Surprise: moving your camera while posed wears the disguise down. Stay still.",
			keyList("Thieves"),
		},
		Guards = {
			"Catch every thief before time runs out. If the thieves carry out enough money in loot, they win.",
			"Flashlight: aim with your camera. A thief is caught when the beam stays on them, or at once when you are close.",
			"Statues and walls can be thieves. Look for a statue that turned, changed or went missing, and for a shape on a wall.",
			"Your flashlight does not catch a thief who is lined up in a statue's or figure's place. Find the right one and accuse it.",
			`Sure of one? Face it up close and press {Keys.Get("AccuseInput", "Accuse")} to accuse it: three a round, and a wrong guess puts your flashlight out for 4 seconds.`,
			`Your lobby choice shows by the ACCUSE button. Flood lights all round you and Focus catches at once: {Keys.Get(
				"PowerInput",
				"Power"
			)}.`,
			`Tablet (pick it from your toolbar): {key(feed)} next feed, {key(zoom)} zoom, {key(map)} map, {key(alerts)} latest noise.`,
			`Surprise: the alarm ({key(alarm)} on the tablet) marks every thief who isn't posed, so they have to freeze.`,
			keyList("Guards"),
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

local CARD_CHROME = 232 -- what the card's title, buttons and padding take, plus a margin around the card
-- How far down the thief HUD's top-left panels reach (HudController draws them at 1408 x 710 and scales them), so the
-- card can start below them. 0 when they are not up, or on a phone, where the card sits in the middle.
local function hudClearance(): number
	local team = localPlayer.Team
	if not team or team.Name ~= "Thieves" or Keys.Device() == "Touch" then
		return 0
	end
	local viewport = (workspace.CurrentCamera :: Camera).ViewportSize
	return math.ceil(196 * math.min(viewport.X / 1408, viewport.Y / 710))
end

-- On a phone a guard's tool slots lie over the bottom 105 px and would cover Got it, so their card goes to the top and
-- is kept short (its lines scroll). By role, not by tool: the card opens before the tools arrive.
local function underSlots(): boolean
	local team = localPlayer.Team
	local viewport = (workspace.CurrentCamera :: Camera).ViewportSize
	return team ~= nil and team.Name == "Guards" and Keys.Device() == "Touch" and viewport.Y <= 500
end

local function fitLines()
	local camera = workspace.CurrentCamera :: Camera
	local room = if underSlots() then 96 else math.max(100, camera.ViewportSize.Y - CARD_CHROME - hudClearance())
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
local replayButton = createButton(8, "Replay the tutorial")
local closeButton = createButton(9, "Got it")
local settingsButton = createButton(10, "Settings")
local buttonRow = Instance.new("Frame")
buttonRow.LayoutOrder = 9
buttonRow.Size = UDim2.new(1, 0, 0, 34)
buttonRow.BackgroundTransparency = 1
buttonRow.Parent = card
local rowList = Instance.new("UIListLayout")
rowList.FillDirection = Enum.FillDirection.Horizontal
rowList.Padding = UDim.new(0, 8)
rowList.SortOrder = Enum.SortOrder.LayoutOrder
rowList.Parent = buttonRow
closeButton.Size, settingsButton.Size = UDim2.new(0.65, -4, 1, 0), UDim2.new(0.35, -4, 1, 0)
closeButton.Parent, settingsButton.Parent = buttonRow, buttonRow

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
		and not shown -- the open card already lists them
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
		and not localPlayer:GetAttribute("ShopOpen") -- the button would draw over the shop
		and (localPlayer.Team == nil or Keys.Device() == "Touch")
	if openButton.Visible then
		nameHelpKey()
	end
end

local function hide()
	shown = nil
	card.Visible = false
	placeOpenButton()
end

local function show(role: string)
	local text = getCards()[role]
	title.Text = TITLES[role]
	local size = Keys.TextScale()
	title.TextSize, bannerTitle.TextSize, bannerText.TextSize = 18 * size, 15 * size, 14 * size
	for _, line in lines do
		line.TextSize = 15 * size
	end
	for _, button in toggles do
		button.Visible = false
	end
	scroller.Visible = true
	settingsButton.Text = "Settings"
	for i, line in lines do
		line.Text = text[i] or ""
		line.Visible = text[i] ~= nil
	end
	scroller.CanvasPosition = Vector2.zero
	switchButton.Visible = localPlayer.Team == nil -- in the lobby you can read the other role's card
	switchButton.Text = if role == "Thieves" then "Show the guard card" else "Show the thief card"
	replayButton.Visible = localPlayer.Team == nil -- the tutorial only shows in the lobby
	-- A guard's mouse is locked in first person, so the button has to name its key.
	closeButton.Text = if Keys.Device() == "Touch" then "Got it" else `Got it  [{Keys.Get("HelpInput", "Help")}]`
	shown = role
	shownAt = os.clock()
	openedInRound = localPlayer.Team ~= nil
	-- A phone has no room for the card beside the movement stick, or for the goal banner on top of the card.
	local touch = Keys.Device() == "Touch"
	card.AnchorPoint = Vector2.new(if touch then 0.5 else 0, 0.5)
	card.Position = if touch then UDim2.fromScale(0.5, 0.5) else UDim2.new(0, 12, 0.5, 0)
	local clearance = hudClearance()
	if clearance > 0 then
		card.AnchorPoint = Vector2.zero
		card.Position = UDim2.fromOffset(12, clearance)
	end
	if underSlots() then
		card.AnchorPoint = Vector2.new(0.5, 0)
		card.Position = UDim2.fromScale(0.5, 0)
	end
	fitLines()
	if touch then
		banner.Visible = false
		bannerId += 1
	end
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
	if shown and Keys.Device() == "Touch" then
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
settingsButton.Activated:Connect(function()
	if not shown then
		return
	elseif not scroller.Visible then
		show(shown) -- back to the card
		return
	end
	title.Text = "SETTINGS"
	scroller.Visible, switchButton.Visible, replayButton.Visible = false, false, false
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
	if tablet then
		banner.Visible = false
	end
	if shown and (tablet or (localPlayer.Team and os.clock() - shownAt > SHOW_TIME)) then -- a lobby card stays
		hide()
	elseif not shown then
		placeOpenButton()
	end
end)
