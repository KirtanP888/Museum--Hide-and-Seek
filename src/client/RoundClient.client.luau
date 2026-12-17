--!strict
-- Round timer, role and loadout text at the top of the screen, and the Silent Footsteps perk.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Teams = game:GetService("Teams")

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
	Guards = "Getaway! Stop a carrier",
	Thieves = "Getaway! Reach an exit",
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
local WHITE, RED = Color3.fromRGB(255, 249, 228), Color3.fromRGB(255, 132, 121)
local BRASS = Color3.fromRGB(255, 209, 112)
local SAPPHIRE = Color3.fromRGB(14, 43, 80)

local localPlayer = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "RoundHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true -- sits in the top bar, clear of the role HUDs

local panel = Instance.new("Frame")
panel.Name = "RoundBanner"
panel.BackgroundColor3 = SAPPHIRE
panel.BackgroundTransparency = 0.04
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0.2, 0)
local trim = Instance.new("UIStroke")
trim.Color = BRASS
trim.Transparency = 0.18
trim.Parent = panel

local row = Instance.new("UIListLayout")
row.FillDirection = Enum.FillDirection.Horizontal
row.VerticalAlignment = Enum.VerticalAlignment.Center
row.HorizontalAlignment = Enum.HorizontalAlignment.Center
row.SortOrder = Enum.SortOrder.LayoutOrder
row.Padding = UDim.new(0.025, 0)
row.Parent = panel

local function createLabel(parent: Instance, name: string, size: UDim2, limit: number, order: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.LayoutOrder = order
	label.BackgroundTransparency = 1
	label.Size = size
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = WHITE
	label.Text = ""
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = limit
	constraint.Parent = label
	label.Parent = parent
	return label
end

local clock = createLabel(panel, "Clock", UDim2.fromScale(0.29, 0.78), 30, 1)
clock.BackgroundTransparency = 0.12
clock.BackgroundColor3 = Color3.fromRGB(6, 20, 44)
Instance.new("UICorner", clock).CornerRadius = UDim.new(0.2, 0)
local copy = Instance.new("Frame")
copy.Name = "Objective"
copy.LayoutOrder = 2
copy.Size = UDim2.fromScale(0.62, 0.82)
copy.BackgroundTransparency = 1
copy.Parent = panel
local title = createLabel(copy, "Phase", UDim2.fromScale(1, 0.48), 16, 1)
title.TextColor3 = BRASS
local detail = createLabel(copy, "Detail", UDim2.fromScale(1, 0.45), 15, 2)
detail.Position = UDim2.fromScale(0, 0.55)
detail.Font = Enum.Font.GothamMedium
gui.Parent = localPlayer:WaitForChild("PlayerGui")

local function sizeClock()
	-- Leave the right-hand objective and the Roblox menu clear, including when chat expands.
	local width = gui.AbsoluteSize.X
	local inset = GuiService.TopbarInset
	local edge = math.max(inset.Min.X + 6, width * 0.335)
	local right = math.min(inset.Max.X - 6, width * 0.665)
	local available = right - edge
	if available < 150 and gui.AbsoluteSize.Y > width then
		-- Below the menu, beside the loot counter on portrait phones.
		panel.Position = UDim2.new(0.35, 0, 0, inset.Height + 3)
		panel.Size = UDim2.new(0.62, 0, 0, 42)
	else
		local span = math.clamp(available, 100, 340)
		panel.Position = UDim2.fromOffset(math.max(edge, (edge + right - span) / 2), 4)
		panel.Size = UDim2.fromOffset(span, math.clamp(inset.Height - 8, 40, 54))
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeClock)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(sizeClock)
sizeClock()

local function getDetail(state: string): string
	if state == "PostGame" then
		return workspace:GetAttribute("RoundResult") or ""
	elseif localPlayer:GetAttribute("Spectating") then
		return "Caught • Spectating"
	elseif localPlayer.Team then
		return ROLES[localPlayer.Team.Name] or "Watch the heist"
	elseif state == "InGame" then
		return "You'll join the next round"
	elseif state == "Intermission" and #Players:GetPlayers() == 1 then
		return "Tap INVITE to add friends" -- the lobby's INVITE button (T167); a bot guard fills in meanwhile
	end
	local guard = LOADOUT_NAMES[localPlayer:GetAttribute("GuardLoadout")]
	local thief = LOADOUT_NAMES[localPlayer:GetAttribute("ThiefPerk")]
	if not guard or not thief then
		return "Choose your loadout"
	end
	return `{guard}  •  {thief}`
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
		elseif alarm then "ALARM!"
		elseif sweeping then "THE SWEEP"
		elseif left then TITLES[state]
		else "WAITING FOR PLAYERS"
	if state == "InGame" then -- both sides see how many thieves are still in it, in place of the phase name
		local thieves = Teams:FindFirstChild("Thieves") :: Team?
		local count = if thieves then #thieves:GetPlayers() else 0
		local remaining = `{count} {if count == 1 then "THIEF" else "THIEVES"} LEFT`
		titleText = if special or alarm or sweeping then `{titleText} • {remaining}` else remaining
	end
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
		elseif special then "Crown fills the quota"
		elseif alarm and team and team.Name == "Thieves" then "Blend in now!"
		elseif left then getDetail(state)
		else getWaitingText()
	detail.TextColor3 = if getaway then Color3.fromRGB(255, 220, 145) else WHITE
	panel.BackgroundColor3 = if getaway
		then Color3.fromRGB(99, 23, 30)
		elseif special then Color3.fromRGB(9, 53, 68)
		else SAPPHIRE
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
