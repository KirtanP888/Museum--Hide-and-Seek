--!strict
-- After a round, shows everyone where the thieves still blended in were hiding: the camera glides in on each place in
-- turn, names them, and outlines them halfway through. The server sends the places once in the workspace attribute
-- "RoundReveal" (JSON) and keeps the thieves there meanwhile. While it plays, the player attribute "Revealing" (set
-- here, so only this client sees it) holds the results card back. Space or the button skips it.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer

local CONFIG = {
	Distance = 11, -- studs from the thief that the camera starts at, where there is room
	Height = 3, -- and above them
	Approach = 4, -- studs it glides in during a shot
	Angles = { 0, 45, -45, 90, -90, 180 }, -- ways round the thief to try, from the way they face
	OutlineAfter = 0.5, -- of a shot: time to spot them unaided first
	OutlineColor = Color3.fromRGB(255, 210, 90),
	Hidden = { "ThiefHud", "BlendScore", "Minimap", "SpectateHud" }, -- HUD panels that would cover the view
}

local HOW = { Wall = "was blended into the wall", Takeover = "was standing in for an exhibit" }

local gui = Instance.new("ScreenGui")
gui.Name = "Reveal"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Enabled = false
gui.Parent = localPlayer:WaitForChild("PlayerGui")

local function round(instance: GuiObject)
	Instance.new("UICorner", instance).CornerRadius = UDim.new(0, 8)
end

local caption = Instance.new("TextLabel")
caption.AnchorPoint = Vector2.new(0.5, 1)
caption.Position = UDim2.new(0.5, 0, 1, -72)
caption.Size = UDim2.new(0.8, 0, 0, 44)
caption.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
caption.BackgroundTransparency = 0.15
caption.Font = Enum.Font.GothamBold
caption.TextSize = 19
caption.TextColor3 = Color3.fromRGB(240, 240, 245)
caption.TextWrapped = true
caption.Parent = gui
round(caption)
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(460, math.huge)
limit.Parent = caption

local skip = Instance.new("TextButton")
skip.AnchorPoint = Vector2.new(0.5, 1)
skip.Position = UDim2.new(0.5, 0, 1, -22)
skip.Size = UDim2.fromOffset(150, 40)
skip.BackgroundColor3 = Color3.fromRGB(45, 50, 62)
skip.Font = Enum.Font.GothamMedium
skip.TextSize = 15
skip.TextColor3 = Color3.fromRGB(240, 240, 245)
skip.Text = "Skip"
skip.Modal = true -- frees the mouse of a guard, who is locked in first person
skip.Parent = gui
round(skip)

local showing = 0 -- goes up whenever a reveal starts or stops, so an older one gives up
local hidden: { ScreenGui } = {}
local sideWas: string? = nil

-- The team or spectating state the HUD panels are showing for. They redo themselves when it changes.
local function getSide(): string
	return `{localPlayer.Team} {localPlayer:GetAttribute("Spectating")}`
end

local function hideHud()
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui") :: PlayerGui
	sideWas = getSide()
	for _, name in CONFIG.Hidden do
		local panel = playerGui:FindFirstChild(name)
		if panel and panel:IsA("ScreenGui") and panel.Enabled then
			panel.Enabled = false
			table.insert(hidden, panel)
		end
	end
end

local function showHud()
	if getSide() == sideWas then -- not already back in the lobby
		for _, panel in hidden do
			panel.Enabled = true
		end
	end
	table.clear(hidden)
end

local function stop()
	showing += 1
	if not gui.Enabled then
		return
	end
	gui.Enabled = false
	showHud()
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
	localPlayer:SetAttribute("Revealing", nil)
end

-- From the thief to where the camera starts: the first way round them with nothing in the way, else the roomiest.
local function viewOffset(target: Vector3, look: Vector3): Vector3
	local flat = look * Vector3.new(1, 0, 1)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	local characters = {}
	for _, player in Players:GetPlayers() do
		table.insert(characters, player.Character)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = characters

	local best, bestDistance = flat, 0
	for _, angle in CONFIG.Angles do
		local direction = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(flat)
		local offset = direction * CONFIG.Distance + Vector3.yAxis * CONFIG.Height
		local hit = workspace:Raycast(target, offset, params)
		local distance = if hit then hit.Distance - 0.5 else offset.Magnitude
		if distance > bestDistance then
			best, bestDistance = offset.Unit, distance
		end
		if not hit then
			break
		end
	end
	return best * bestDistance
end

local function play(reveal: any)
	showing += 1
	local mine = showing
	gui.Enabled = true
	localPlayer:SetAttribute("Revealing", true)
	hideHud()

	for _, spot in reveal.spots do
		local camera = workspace.CurrentCamera
		if showing ~= mine or not camera then
			return
		end
		local target = Vector3.new(table.unpack(spot.position))
		local offset = viewOffset(target, Vector3.new(table.unpack(spot.look)))
		local nearest = target + offset.Unit * math.max(4, offset.Magnitude - CONFIG.Approach)
		caption.Text = `{spot.name} {HOW[spot.mode] or "was posing"}`

		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(target + offset, target)
		local glide = TweenService:Create(
			camera,
			TweenInfo.new(reveal.seconds, Enum.EasingStyle.Sine),
			{ CFrame = CFrame.lookAt(nearest, target) }
		)
		glide:Play()

		-- A lamp of this client's own, as guards see the museum dark
		local lamp = Instance.new("Part")
		lamp.Anchored = true
		lamp.CanCollide = false
		lamp.CanQuery = false
		lamp.CanTouch = false
		lamp.Transparency = 1
		lamp.Size = Vector3.one
		lamp.Position = target + offset.Unit * 4 + Vector3.yAxis
		local light = Instance.new("PointLight")
		light.Range = 14
		light.Brightness = 0.8
		light.Parent = lamp
		lamp.Parent = workspace

		local thief = Players:GetPlayerByUserId(spot.userId)
		local outline = Instance.new("Highlight")
		outline.FillTransparency = 1
		outline.OutlineColor = CONFIG.OutlineColor
		outline.DepthMode = Enum.HighlightDepthMode.Occluded
		outline.Adornee = thief and thief.Character
		outline.Enabled = false
		outline.Parent = gui

		local started = os.clock()
		while showing == mine and os.clock() - started < reveal.seconds do
			outline.Enabled = os.clock() - started >= reveal.seconds * CONFIG.OutlineAfter
			task.wait()
		end
		glide:Cancel()
		lamp:Destroy()
		outline:Destroy()
	end
	if showing == mine then
		stop()
	end
end

workspace:GetAttributeChangedSignal("RoundReveal"):Connect(function()
	local json = workspace:GetAttribute("RoundReveal")
	if type(json) == "string" then
		play(HttpService:JSONDecode(json))
	else
		stop()
	end
end)
workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
	if workspace:GetAttribute("RoundState") ~= "PostGame" then
		stop()
	end
end)
skip.Activated:Connect(stop)
UserInputService.InputBegan:Connect(function(input)
	if gui.Enabled and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
		stop()
	end
end)
