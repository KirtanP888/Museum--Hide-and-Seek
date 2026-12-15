--!strict
-- Round timer, role and loadout text at the top of the screen, and the Silent Footsteps perk.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LightingConfig = require(ReplicatedStorage:WaitForChild("LightingConfig"))

local TITLES = {
	Intermission = "INTERMISSION",
	RoleSelection = "CHOOSING ROLES",
	Cutscene = "THE BREACH",
	InGame = "HEIST IN PROGRESS",
	PostGame = "ROUND OVER",
}
local ROLES = { Guards = "You are a GUARD", Thieves = "You are a THIEF" }
local GETAWAY: { [string]: string } = {
	Guards = "GETAWAY! Stop a carrier",
	Thieves = "GETAWAY! Take the loot to an exit",
}
local LOADOUT_NAMES = {
	WideBeam = "Wide-Beam",
	Spotlight = "Spotlight",
	SilentFootsteps = "Silent Footsteps",
	CoinFlip = "Coin Flip",
	Distraction = "Noise Canister",
	SmokeBomb = "Smoke Bomb",
	QuickHands = "Quick Hands",
	MotionSensor = "Motion Sensor",
	FastAlarm = "Fast Alarm",
}
local SWEEP_TIME = 60
local SPECIAL_TIME = 6
local SPECIAL_COLOR = Color3.fromRGB(105, 246, 255)
local specialUntil: number? = nil
local WHITE, RED = Color3.fromRGB(240, 240, 245), Color3.fromRGB(255, 70, 70)

local localPlayer = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "RoundHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true -- sits in the top bar, clear of the role HUDs

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 2)
panel.Size = UDim2.fromOffset(300, 56)
panel.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
panel.BackgroundTransparency = 0.25
panel.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = panel

local function createLabel(y: number, height: number, font: Enum.Font): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(10, y)
	label.Size = UDim2.new(1, -20, 0, height)
	label.Font = font
	label.TextScaled = true
	label.TextColor3 = WHITE
	label.Parent = panel
	return label
end
local title = createLabel(4, 12, Enum.Font.GothamMedium)
local clock = createLabel(16, 23, Enum.Font.GothamBold)
local detail = createLabel(39, 13, Enum.Font.Gotham)
gui.Parent = localPlayer:WaitForChild("PlayerGui")

local function sizeClock()
	local compact = workspace:GetAttribute("RoundState") == "InGame"
	panel.Size = UDim2.fromOffset(if compact then math.min(300, gui.AbsoluteSize.X * 0.38) else 300, 56)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeClock)
workspace:GetAttributeChangedSignal("RoundState"):Connect(sizeClock)
sizeClock()

local function getDetail(state: string): string
	if state == "PostGame" then
		return workspace:GetAttribute("RoundResult") or ""
	elseif localPlayer.Team then
		return ROLES[localPlayer.Team.Name]
	elseif localPlayer:GetAttribute("Spectating") then
		return "You were caught! Spectating"
	elseif state == "InGame" then
		return "You'll join the next round"
	elseif state == "Intermission" and #Players:GetPlayers() == 1 then
		return "Playing alone? Tap INVITE for friends" -- the lobby's INVITE button (T167); a bot guard fills in meanwhile
	end
	local guard = LOADOUT_NAMES[localPlayer:GetAttribute("GuardLoadout")]
	local thief = LOADOUT_NAMES[localPlayer:GetAttribute("ThiefPerk")]
	return `Guard: {guard}  |  Thief: {thief}`
end

-- No round clock means the round is waiting for enough players.
local function getWaitingText(): string
	local missing = math.max(1, (workspace:GetAttribute("MinPlayers") or 2) - #Players:GetPlayers())
	return `{missing} more {if missing == 1 then "player" else "players"} needed to start`
end

RunService.Heartbeat:Connect(function()
	local state = workspace:GetAttribute("RoundState")
	gui.Enabled = state ~= nil and not localPlayer:GetAttribute("IntroPlaying")
	if not state then
		return
	end
	local endsAt = workspace:GetAttribute("RoundEndsAt")
	local left = endsAt and math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
	local getaway = state == "InGame" and workspace:GetAttribute("Getaway") == true
	local sweeping = state == "InGame" and left ~= nil and left <= SWEEP_TIME

	-- Reuse the clock banner so it cannot overlap the controls or obscure the museum on a phone.
	if state ~= "InGame" then
		specialUntil = nil
	elseif not specialUntil and gui.Enabled and workspace:GetAttribute("SpecialLootPosition") then
		specialUntil = os.clock() + SPECIAL_TIME
	end
	local special = specialUntil ~= nil and os.clock() < specialUntil and not getaway
	local alarm = workspace:GetServerTimeNow() < (workspace:GetAttribute("AlarmEndsAt") or 0)

	-- Only touch a label when its text changed: this runs every frame
	local titleText = if special
		then "SPECIAL ROUND"
		elseif alarm then "ALARM! THIEVES, BLEND IN"
		elseif sweeping then "THE SWEEP"
		elseif left then TITLES[state]
		else "WAITING FOR PLAYERS"
	if title.Text ~= titleText then
		title.Text = titleText
	end
	local clockText = if left then string.format("%d:%02d", left // 60, left % 60) else "--:--"
	if clock.Text ~= clockText then
		clock.Text = clockText
	end
	clock.TextColor3 = if special then SPECIAL_COLOR elseif alarm or sweeping then RED else WHITE
	local team = localPlayer.Team
	local detailText = if getaway
		then (team and GETAWAY[team.Name]) or "GETAWAY! Thieves can win now"
		elseif special then "One crown fills the quota"
		elseif left then getDetail(state)
		else getWaitingText()
	detail.TextColor3 = if getaway then Color3.fromRGB(255, 220, 145) else WHITE
	panel.BackgroundColor3 = if getaway
		then Color3.fromRGB(99, 23, 30)
		elseif special then Color3.fromRGB(9, 53, 68)
		else Color3.fromRGB(18, 20, 26)
	if detail.Text ~= detailText then
		detail.Text = detailText
	end

	-- the countdown board on the lobby wall (missing until the lobby is rebuilt)
	local lobby = workspace:FindFirstChild("Lobby")
	local board = lobby and lobby:FindFirstChild("Countdown", true)
	local wall = board and board:FindFirstChild("Time", true)
	if wall and wall:IsA("TextLabel") then
		local text = if state == "Intermission" and left
			then `NEXT HEIST IN {clockText}`
			elseif left then `HEIST UNDER WAY {clockText}`
			else "WAITING FOR PLAYERS"
		if wall.Text ~= text then
			wall.Text = text
		end
	end
end)

-- Footsteps are played by each client for every character, so each client mutes them for thieves with the perk.
local function addCharacter(player: Player, character: Model)
	local running = character:WaitForChild("HumanoidRootPart"):WaitForChild("Running", 10) :: Sound?
	if not running then
		return
	end
	local volume = running.Volume
	local function update()
		local team = player.Team
		local isThief = team ~= nil and team.Name == "Thieves"
		local silent = isThief and player:GetAttribute("ThiefPerk") == "SilentFootsteps"
		local rain = if isThief and workspace:GetAttribute("StormActive") then LightingConfig.StormFootstepVolume else 1
		running.Volume = if silent then 0 else volume * rain
	end
	update()
	local connections = {
		player:GetPropertyChangedSignal("Team"):Connect(update),
		workspace:GetAttributeChangedSignal("StormActive"):Connect(update),
	}
	character.Destroying:Once(function()
		for _, connection in connections do
			connection:Disconnect()
		end
	end)
end

local function addPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		addCharacter(player, character)
	end)
	if player.Character then
		addCharacter(player, player.Character)
	end
end
Players.PlayerAdded:Connect(addPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(addPlayer, player)
end
