--!strict
-- Round timer, role and loadout text at the top of the screen, and the Silent Footsteps perk.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local TITLES = {
	Intermission = "INTERMISSION",
	RoleSelection = "CHOOSING ROLES",
	Cutscene = "THE BREACH",
	InGame = "HEIST IN PROGRESS",
	PostGame = "ROUND OVER",
}
local ROLES = { Guards = "You are a GUARD", Thieves = "You are a THIEF" }
local LOADOUT_NAMES = {
	WideBeam = "Wide-Beam",
	Spotlight = "Spotlight",
	SilentFootsteps = "Silent Footsteps",
	CoinFlip = "Coin Flip",
}
local SWEEP_TIME = 60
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

-- The round's awards, under the panel while the round-over screen is up. The server sends them as JSON in "RoundAwards".
local awardsPanel = Instance.new("Frame")
awardsPanel.AnchorPoint = Vector2.new(0.5, 0)
awardsPanel.Position = UDim2.new(0.5, 0, 0, 64)
awardsPanel.Size = UDim2.fromScale(0.8, 0)
awardsPanel.AutomaticSize = Enum.AutomaticSize.Y
awardsPanel.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
awardsPanel.BackgroundTransparency = 0.25
awardsPanel.Visible = false
awardsPanel.Parent = gui
Instance.new("UICorner", awardsPanel).CornerRadius = UDim.new(0, 10)
local awardsLimit = Instance.new("UISizeConstraint")
awardsLimit.MaxSize = Vector2.new(340, math.huge)
awardsLimit.Parent = awardsPanel
local awardsPadding = Instance.new("UIPadding")
awardsPadding.PaddingTop, awardsPadding.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
awardsPadding.PaddingLeft, awardsPadding.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
awardsPadding.Parent = awardsPanel
local awardsList = Instance.new("UIListLayout")
awardsList.Padding = UDim.new(0, 4)
awardsList.SortOrder = Enum.SortOrder.LayoutOrder
awardsList.Parent = awardsPanel

-- Display names are typed by players, so their markup characters are escaped.
local function escape(text: string): string
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function showAwards()
	for _, child in awardsPanel:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local json = workspace:GetAttribute("RoundAwards")
	local ok, awards = pcall(HttpService.JSONDecode, HttpService, json or "[]")
	if not ok or type(awards) ~= "table" then
		awards = {}
	end
	for i, award in awards do
		local label = Instance.new("TextLabel")
		label.LayoutOrder = i
		label.Size = UDim2.fromScale(1, 0)
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.Gotham
		label.TextSize = 15
		label.TextColor3 = WHITE
		label.TextWrapped = true
		label.RichText = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = `<font color="#e0a36a"><b>{award.title}</b></font>  {escape(award.name)}: {award.detail}`
		label.Parent = awardsPanel
	end
	awardsPanel.Visible = #awards > 0 and workspace:GetAttribute("RoundState") == "PostGame"
end
workspace:GetAttributeChangedSignal("RoundAwards"):Connect(showAwards)
workspace:GetAttributeChangedSignal("RoundState"):Connect(showAwards)

local function getDetail(state: string): string
	if state == "PostGame" then
		return workspace:GetAttribute("RoundResult") or ""
	elseif localPlayer.Team then
		return ROLES[localPlayer.Team.Name]
	elseif localPlayer:GetAttribute("Spectating") then
		return "You were caught! Spectating"
	elseif state == "InGame" then
		return "You'll join the next round"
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
	gui.Enabled = state ~= nil
	if not state then
		return
	end
	local endsAt = workspace:GetAttribute("RoundEndsAt")
	local left = endsAt and math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
	local sweeping = state == "InGame" and left ~= nil and left <= SWEEP_TIME

	local alarm = workspace:GetServerTimeNow() < (workspace:GetAttribute("AlarmEndsAt") or 0)

	-- Only touch a label when its text changed: this runs every frame
	local titleText = if alarm
		then "ALARM! THIEVES, BLEND IN"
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
	clock.TextColor3 = if alarm or sweeping then RED else WHITE
	local detailText = if left then getDetail(state) else getWaitingText()
	if detail.Text ~= detailText then
		detail.Text = detailText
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
		local silent = team and team.Name == "Thieves" and player:GetAttribute("ThiefPerk") == "SilentFootsteps"
		running.Volume = if silent then 0 else volume
	end
	update()
	player:GetPropertyChangedSignal("Team"):Connect(update)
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
