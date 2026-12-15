--!strict
-- After a round, replays the last thief caught: the camera slowly dollies round and in on the spot where they were taken,
-- with a caption, for a few seconds, before the results card. The server sends it once as JSON in the workspace attribute
-- "RoundReplay" (where, who was caught, by whom). It waits until the hiding-place reveal is done. While it plays, the
-- player attribute "Replaying" (set here, so only this client sees it) holds the results card back. Space or the button skips it.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer

local CONFIG = {
	Seconds = 5, -- how long the shot lasts
	StartDistance = 22, -- studs from the spot at the start, so the camera moves in
	EndDistance = 12, -- studs from the spot at the end
	Height = 5, -- studs above the spot
	Sweep = math.rad(35), -- how far round the spot the camera moves during the shot
}

local gui = Instance.new("ScreenGui")
gui.Name = "CatchReplay"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = localPlayer:WaitForChild("PlayerGui")

local caption = Instance.new("TextLabel")
caption.AnchorPoint = Vector2.new(0.5, 1)
caption.Position = UDim2.fromScale(0.5, 0.9)
caption.Size = UDim2.new(0.8, 0, 0, 44)
caption.BackgroundColor3 = Color3.new(0, 0, 0)
caption.BackgroundTransparency = 0.4
caption.TextColor3 = Color3.fromRGB(255, 230, 160)
caption.Font = Enum.Font.GothamBold
caption.TextScaled = true
caption.Parent = gui

local playing = false
local tween: Tween? = nil
local lastPlayed: string? = nil

local function stop()
	if tween then
		tween:Cancel()
		tween = nil
	end
	if playing then
		playing = false
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		-- Everyone respawns in the lobby while this plays, and the camera does not move to the new character by itself.
		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
	gui.Enabled = false
	localPlayer:SetAttribute("Replaying", nil)
end

local function play(replay: any)
	stop()
	local spot = Vector3.new(replay.x, replay.y, replay.z)
	local camera = workspace.CurrentCamera
	-- A catch can be close to a wall, so the camera is pulled in to stay on the near side of anything solid.
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local characters = {}
	for _, player in Players:GetPlayers() do
		table.insert(characters, player.Character)
	end
	params.FilterDescendantsInstances = characters
	local function viewFrom(distance: number): CFrame
		local offset = Vector3.new(math.sin(CONFIG.Sweep), 0, math.cos(CONFIG.Sweep)) * distance
		local target = spot + Vector3.yAxis * 2
		local position = spot + offset + Vector3.yAxis * CONFIG.Height
		local hit = workspace:Raycast(target, position - target, params)
		if hit then
			position = hit.Position + (target - position).Unit
		end
		return CFrame.lookAt(position, target)
	end
	playing = true
	localPlayer:SetAttribute("Replaying", true)
	local outcome = if replay.by then `was caught by {replay.by}` else "was caught"
	caption.Text = `LAST CATCH: {replay.thief} {outcome} (Space skips)`
	gui.Enabled = true
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = viewFrom(CONFIG.StartDistance)
	local shot = TweenService:Create(
		camera,
		TweenInfo.new(CONFIG.Seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{ CFrame = viewFrom(CONFIG.EndDistance) }
	)
	tween = shot
	shot:Play()
	-- The final frame can arrive after the deadline. A skipped shot must never stop a newer replay.
	task.delay(CONFIG.Seconds, function()
		if tween == shot then
			stop()
		end
	end)
end

-- Plays the replay once per round, at the end, and only after the hiding-place reveal has finished.
local function refresh()
	local json = workspace:GetAttribute("RoundReplay")
	if workspace:GetAttribute("RoundState") ~= "PostGame" or type(json) ~= "string" or json == lastPlayed then
		return
	end
	if localPlayer:GetAttribute("Revealing") then
		return
	end
	lastPlayed = json
	play(HttpService:JSONDecode(json))
end

workspace:GetAttributeChangedSignal("RoundReplay"):Connect(refresh)
workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
	if workspace:GetAttribute("RoundState") ~= "PostGame" then
		stop()
	end
	refresh()
end)
localPlayer:GetAttributeChangedSignal("Revealing"):Connect(refresh)
UserInputService.InputBegan:Connect(function(input)
	if playing and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
		stop()
	end
end)
