--!strict
-- First-time tutorial (T108): five short slides when a player loads into the lobby, about 75 seconds in all. It never
-- takes over the screen: it sits at the bottom and does not block movement. Skip is always on screen, and works from the
-- keyboard (Escape, Backspace, Enter, Space) and the gamepad (B). It only shows in the lobby: while the player is on a team
-- or a round is ending it is hidden and its timer stops. Once it is skipped or finished the server saves `TutorialSeen`
-- (remote "TutorialDone"), so it does not return on the next visit. The help card replays it by changing the player
-- attribute "ReplayTutorial" on this client. Key names come from the input actions (see `Keys`), not written here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Keys = require(ReplicatedStorage:WaitForChild("Keys"))
local TutorialDone = ReplicatedStorage:WaitForChild("TutorialDone") :: RemoteEvent

local DATA_WAIT = 10 -- seconds to wait for the saved data before showing it anyway

local PANEL = Color3.fromRGB(18, 20, 26)
local WHITE = Color3.fromRGB(240, 240, 245)
local GOLD = Color3.fromRGB(224, 163, 106)
local SKIP_KEYS = {
	[Enum.KeyCode.Escape] = true,
	[Enum.KeyCode.Backspace] = true,
	[Enum.KeyCode.Return] = true,
	[Enum.KeyCode.Space] = true,
	[Enum.KeyCode.ButtonB] = true,
}

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

-- The key a player presses to steal, grab or smuggle (the engine's prompt key: E, or X on a gamepad).
local function promptKey(): string
	return if Keys.Device() == "Gamepad" then "X" else "E"
end

local function touch(): boolean
	return Keys.Device() == "Touch" -- a phone has no keys to name
end

-- Each slide: a title, its text, and how long it stays up (seconds).
local SLIDES: { { title: string, seconds: number, body: () -> string } } = {
	{
		title = "THE HEIST",
		seconds = 14,
		body = function()
			return "Thieves steal artifacts and get them out through an exit. Guards try to catch them before they leave."
		end,
	},
	{
		title = "THIEVES: BLEND IN",
		seconds = 16,
		body = function()
			local pose = Keys.Get("ThiefInput", "NextPose")
			return `Use Take over beside a statue. Turn until the ring on screen closes, and match its pose with [{pose}]. `
				.. "Once locked in, stay still. Only an accusation can catch you."
		end,
	},
	{
		title = "GUARDS: SEARCH",
		seconds = 16,
		body = function()
			local pick = if Keys.Device() == "Keyboard" then "with the number keys" else "from the toolbar"
			local accuse = if touch() then "the ACCUSE button" else `[{Keys.Get("AccuseInput", "Accuse")}]`
			return `Pick a tool {pick} (flashlight, tablet, sensor). The flashlight catches thieves in the open. `
				.. `Face a suspicious statue up close and use {accuse}. You get three guesses.`
		end,
	},
	{
		title = "LOOT AND EXITS",
		seconds = 14,
		body = function()
			local rest = if touch()
				then "Hold to steal and again to smuggle. Tap the map to expand it."
				else `Hold [{promptKey()}] at both. Expand the map with [{Keys.Get("MapInput", "Toggle")}].`
			return `Follow the gold diamond to loot, then the green E to an exit. {rest}`
		end,
	},
	{
		title = "ANY TIME",
		seconds = 12,
		body = function()
			local open = if touch()
				then "Tap How to play (? in a round) to see your controls"
				else `Press [{Keys.Get("HelpInput", "Help")}] to see your keys`
			return `{open} and role again. You can replay this tutorial from that card.`
		end,
	},
}

local function build(): (ScreenGui, TextLabel, TextLabel, TextLabel, TextButton, TextButton)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Tutorial"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 40
	gui.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.BackgroundColor3 = PANEL
	panel.BackgroundTransparency = 0.1
	panel.BorderSizePixel = 0
	panel.Parent = gui
	local panelSize = Instance.new("UISizeConstraint")
	local textScale = Keys.TextScale()
	panelSize.MaxSize = Vector2.new(640, 230) * textScale
	panelSize.MinSize = Vector2.new(280, 150)
	panelSize.Parent = panel
	local function layout()
		local size = gui.AbsoluteSize
		if size.X < 540 then
			-- Above the lobby buttons and clear of both thumbs in portrait.
			panel.AnchorPoint = Vector2.new(0.5, 0)
			panel.Position = UDim2.new(0.5, 0, 0, 68)
			panel.Size = UDim2.new(0.94, 0, 0, math.clamp(size.Y * 0.3, 150, 225))
		elseif size.Y < 500 then
			-- Leave the left menu and the jump button usable on a short phone.
			panel.AnchorPoint = Vector2.new(0.5, 1)
			panel.Position = UDim2.new(0.5, 55, 1, -10)
			panel.Size = UDim2.new(1, -360, 0, math.min(size.Y - 62, 180 * textScale))
		else
			panel.AnchorPoint = Vector2.new(0.5, 1)
			panel.Position = UDim2.fromScale(0.5, 0.97)
			panel.Size = UDim2.fromScale(0.6, 0.3 * textScale)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = panel

	local progress = Instance.new("TextLabel")
	progress.BackgroundTransparency = 1
	progress.Position = UDim2.fromScale(0.04, 0.06)
	progress.Size = UDim2.fromScale(0.5, 0.1)
	progress.Font = Enum.Font.GothamMedium
	progress.TextColor3 = GOLD
	progress.TextScaled = true
	progress.TextXAlignment = Enum.TextXAlignment.Left
	progress.Parent = panel

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromScale(0.04, 0.16)
	title.Size = UDim2.fromScale(0.92, 0.14)
	title.Font = Enum.Font.GothamBold
	title.TextColor3 = WHITE
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel

	local body = Instance.new("TextLabel")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromScale(0.04, 0.32)
	body.Size = UDim2.fromScale(0.92, 0.36)
	body.Font = Enum.Font.GothamMedium
	body.TextColor3 = WHITE
	body.TextScaled = true
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.Parent = panel
	local bodySize = Instance.new("UITextSizeConstraint")
	bodySize.MaxTextSize = 18 * textScale
	bodySize.MinTextSize = 11
	bodySize.Parent = body

	local function makeButton(text: string, x: number, width: number): TextButton
		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(1, 1)
		button.Position = UDim2.fromScale(x, 0.94)
		button.Size = UDim2.fromScale(width, 0.23)
		button.BackgroundColor3 = Color3.fromRGB(40, 44, 56)
		button.BorderSizePixel = 0
		button.Font = Enum.Font.GothamBold
		button.Text = text
		button.TextColor3 = WHITE
		button.TextScaled = true
		button.AutoButtonColor = true
		button.Parent = panel
		local buttonSize = Instance.new("UITextSizeConstraint")
		buttonSize.MaxTextSize = 16 * textScale
		buttonSize.MinTextSize = 10
		buttonSize.Parent = button
		return button
	end

	local skip = makeButton("SKIP", 0.96, 0.25)
	local nextButton = makeButton("NEXT", 0.68, 0.25)
	return gui, progress, title, body, skip, nextButton
end

-- Only in the lobby: during a round the help card already says what to do, and the end of a round has its own screens.
-- It also steps aside while the shop is open, so it doesn't cover it.
local function inLobby(): boolean
	return localPlayer.Team == nil
		and workspace:GetAttribute("RoundState") ~= "PostGame"
		and not localPlayer:GetAttribute("ShopOpen")
end

local running = false

local function run()
	running = true
	local gui, progress, title, body, skip, nextButton = build()
	local index = 0
	local finished = false
	local connection: RBXScriptConnection? = nil
	local slideId = 0
	gui.Enabled = inLobby()

	local function finish()
		if finished then
			return
		end
		finished = true
		slideId += 1 -- stops any slide timer still running
		if connection then
			connection:Disconnect()
		end
		localPlayer:SetAttribute("TutorialSeen", true)
		TutorialDone:FireServer()
		gui:Destroy()
		running = false
	end

	local function show(i: number)
		index = i
		if index > #SLIDES then
			finish()
			return
		end
		slideId += 1
		local id = slideId
		local slide = SLIDES[index]
		progress.Text = `{index} / {#SLIDES}`
		title.Text = slide.title
		body.Text = slide.body()
		nextButton.Text = if index == #SLIDES then "DONE" else "NEXT"
		task.spawn(function()
			local left = slide.seconds
			while id == slideId and not finished do
				gui.Enabled = inLobby()
				local passed = task.wait(0.2)
				if gui.Enabled then
					left -= passed
				end
				if left <= 0 and id == slideId and not finished then
					show(index + 1)
				end
			end
		end)
	end

	skip.Activated:Connect(finish)
	nextButton.Activated:Connect(function()
		if not finished then
			show(index + 1)
		end
	end)
	connection = UserInputService.InputBegan:Connect(function(input)
		if finished or not gui.Enabled or input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		if SKIP_KEYS[input.KeyCode] then
			finish()
		elseif input.KeyCode == Enum.KeyCode.ButtonA then
			show(index + 1)
		end
	end)

	show(1)
end

localPlayer:GetAttributeChangedSignal("ReplayTutorial"):Connect(function()
	if not running then
		run()
	end
end)

task.spawn(function()
	local waited = 0
	while localPlayer:GetAttribute("DataReady") == nil and waited < DATA_WAIT do
		waited += task.wait(0.2)
	end
	task.wait(2) -- let the lobby and any intro settle first
	if not localPlayer:GetAttribute("TutorialSeen") and not running then
		run()
	end
end)
