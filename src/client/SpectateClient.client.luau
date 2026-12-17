--!strict
-- Lets a caught thief (player attribute "Spectating") follow anyone still in the round, and ping the spot they are looking
-- at for the living thieves (GhostService decides whether the ping counts). Otherwise it is only a camera. A player in
-- the lobby while a round runs gets a WATCH HEIST button for the same camera, with no pings (remote "Watch").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Keys = require(ReplicatedStorage:WaitForChild("Keys"))
local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

local PANEL = Color3.fromRGB(17, 22, 33)
local GOLD = Color3.fromRGB(150, 116, 82)
local TEXT = Color3.fromRGB(214, 216, 220)
local ROLES = { Guards = "GUARD", Thieves = "THIEF" }

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local input = ReplicatedStorage:WaitForChild("SpectateInput") :: InputContext
local pingRemote = ReplicatedStorage:WaitForChild("GhostPing") :: RemoteEvent
local mischiefRemote = ReplicatedStorage:WaitForChild("GhostMischief") :: RemoteEvent
local watchRemote = ReplicatedStorage:WaitForChild("Watch") :: RemoteEvent

local RESEND_SECONDS = 2 -- the server may have had no body to watch yet

local gui = Ui.create("ScreenGui", {
	Name = "SpectateHud",
	Enabled = false,
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
local panel = Ui.box(gui, 0, 0, 600, 64, PANEL, 8)
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -24)
Ui.create("UIStroke", { Color = GOLD, Thickness = 2, Parent = panel })

local function text(className: string, x: number, width: number, content: string): any
	return Ui.create(className, {
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.new(0, width, 1, 0),
		BackgroundTransparency = 1,
		FontFace = Font.new("rbxasset://fonts/families/Roboto.json", Enum.FontWeight.Medium),
		Text = content,
		TextSize = 22,
		TextColor3 = TEXT,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = panel,
	})
end
local previousButton = text("TextButton", 0, 70, "< Q")
local label = text("TextLabel", 70, 460, "")
local nextButton = text("TextButton", 530, 70, "E >")
Ui.fit(gui, panel, Vector2.new(1408, 710))

-- The lobby's button, shown above where the bar sits: it starts and stops watching
local watchGui = Ui.create("ScreenGui", {
	Name = "WatchHud",
	Enabled = false,
	ResetOnSpawn = false,
	Parent = player:WaitForChild("PlayerGui"),
})
local watchButton = Ui.create("TextButton", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -100),
	Size = UDim2.fromOffset(220, 48),
	BackgroundColor3 = PANEL,
	FontFace = Font.new("rbxasset://fonts/families/Roboto.json", Enum.FontWeight.Bold),
	TextSize = 20,
	TextColor3 = TEXT,
	Parent = watchGui,
})
Ui.create("UICorner", { CornerRadius = UDim.new(0, 10), Parent = watchButton })
Ui.create("UIStroke", {
	Color = GOLD,
	Thickness = 2,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	Parent = watchButton,
})

local target: Player?
local watching = false
local sentTarget: Player?
local sentAt = 0

local function stopWatching()
	watching = false
	sentTarget = nil
	watchRemote:FireServer(nil)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

watchButton.Activated:Connect(function()
	if watching then
		stopWatching()
	else
		watching = true
	end
end)

-- Moves `step` places through the players still in the round.
local function switch(step: number)
	local targets = {}
	for _, other in Players:GetPlayers() do
		if other.Team then
			table.insert(targets, other)
		end
	end
	local index = target and table.find(targets, target) or 0
	target = targets[(index - 1 + step) % math.max(#targets, 1) + 1]
end

local function switchBack()
	switch(-1)
end
local function switchForward()
	switch(1)
end
previousButton.Activated:Connect(switchBack)
nextButton.Activated:Connect(switchForward);
(input:WaitForChild("Previous") :: InputAction).Pressed:Connect(switchBack);
(input:WaitForChild("Next") :: InputAction).Pressed:Connect(switchForward);
(input:WaitForChild("Ping") :: InputAction).Pressed:Connect(function()
	local ready = player:GetAttribute("GhostPingReadyAt") or 0
	if workspace:GetServerTimeNow() < ready then
		return
	end
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400)
	if hit then
		pingRemote:FireServer(hit.Position)
	end
end)

local mischiefAction = input:WaitForChild("Mischief") :: InputAction
mischiefAction.Pressed:Connect(function()
	if workspace:GetServerTimeNow() < (player:GetAttribute("GhostMischiefReadyAt") or 0) then
		return
	end
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400)
	if hit then
		mischiefRemote:FireServer(hit.Position)
	end
end)

-- What the bar says about a ghost's power: its key and its wait. A touch screen has a button for each, so no keys there.
local function hint(touch: boolean, action: string, word: string, wait: number): string
	if wait > 0 then
		return `  [{if touch then word else Keys.Get("SpectateInput", action)} in {wait}s]`
	end
	return if touch then "" else `  [{Keys.Get("SpectateInput", action)}: {word}]`
end

RunService.Heartbeat:Connect(function()
	local spectating = player:GetAttribute("Spectating") == true
	local canWatch = workspace:GetAttribute("RoundState") == "InGame" and player.Team == nil and not spectating
	watchGui.Enabled = canWatch
	if watching and not canWatch then
		stopWatching()
	end
	watchButton.Text = if watching then "BACK TO LOBBY" else "WATCH HEIST"
	gui.Enabled = spectating or watching
	input.Enabled = spectating or watching
	if not (spectating or watching) then
		target = nil
		return
	end
	if not (target and target.Parent and target.Team) then -- they left or were caught
		switch(1)
	end
	if not (target and target.Team) then
		return
	end
	if watching and (sentTarget ~= target or os.clock() - sentAt > RESEND_SECONDS) then
		sentTarget, sentAt = target, os.clock()
		watchRemote:FireServer(target.UserId)
	end
	local cooldown = math.ceil((player:GetAttribute("GhostPingReadyAt") or 0) - workspace:GetServerTimeNow())
	local mischief = math.ceil((player:GetAttribute("GhostMischiefReadyAt") or 0) - workspace:GetServerTimeNow())
	local touch = Keys.Device() == "Touch"
	previousButton.Text = if touch then "<" else `< {Keys.Get("SpectateInput", "Previous")}`
	nextButton.Text = if touch then ">" else `{Keys.Get("SpectateInput", "Next")} >`
	label.Text = `{target.DisplayName} ({ROLES[target.Team.Name]})`
		.. if watching then "" else hint(touch, "Ping", "ping", cooldown) .. hint(touch, "Mischief", "spook", mischief)
	local humanoid = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and camera.CameraSubject ~= humanoid then -- a new target, or they respawned
		camera.CameraSubject = humanoid
	end
end)
