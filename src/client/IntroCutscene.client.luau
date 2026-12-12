--!strict
-- The short cutscene that opens a round, played on every client when BreachService announces the breach (workspace
-- attributes "BreachType", "BreachCFrame", "BreachStartsAt"). The camera follows a script, gameplay input is off, and
-- Space (or the button) votes to skip it, and it ends for everyone once a majority of players have voted (BreachService
-- counts them). Everything drawn here is local to this client and removed when it ends; the server
-- builds the real ropes or hole at the same moment.
-- The helicopter breach plays as three shots: the museum from outside at night, the helicopter flying in over it, then a
-- white cut to the atrium floor as it drops in through the glass and the ropes unroll.

local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BreachLayout = require(ReplicatedStorage:WaitForChild("BreachLayout"))
local MuseumPlan = require(ReplicatedStorage:WaitForChild("MuseumPlan"))

local ACTION = "IntroCutscene"
local LATE = 1.5 -- seconds after the start that joining the cutscene is still worth it
local BARS = 0.1 -- of the screen's height, top and bottom
local BARS_IN = 0.6 -- seconds the letterbox takes to slide in (it slides out during the final swoop)
local GAME_FOV = 70 -- the field of view gameplay uses
local FAR_BLUR = 0.35 -- depth of field behind the focal point, only while the cutscene plays
local SWOOP, SWOOP_SKIPPED = 1.2, 0.6 -- seconds of the final move to behind the player's character
local OUTSIDE = 7.5 -- seconds of the helicopter cutscene spent outside, before the drop in
local DROP_HEIGHT = 120 -- studs above its hover that the helicopter starts the drop

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera :: Camera

local rng = Random.new()
local playing = false

-- At `at` seconds the field of view eases to `fov`, taking until the next beat.
type Beat = { at: number, fov: number }

type Scene = {
	beats: { Beat },
	setup: (cleanup: { Instance }) -> (),
	frame: (t: number) -> Vector3, -- places the camera and returns the point it is focused on
}

local function smooth(a: number): number
	return a * a * (3 - 2 * a)
end

local function between(t: number, from: number, to: number): number
	return smooth(math.clamp((t - from) / (to - from), 0, 1))
end

local function makePart(
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	cleanup: { Instance }
): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = workspace
	table.insert(cleanup, part)
	return part
end

-- A little shaking of the camera, `strength` studs.
local function shake(cframe: CFrame, strength: number): CFrame
	return cframe * CFrame.new(rng:NextNumber(-1, 1) * strength, rng:NextNumber(-1, 1) * strength, 0)
end

-- ------------------------------------------------------------------ the screen

local gui = Instance.new("ScreenGui")
gui.Name = "IntroCutscene"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Enabled = false

local function createBar(anchorY: number): Frame
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0, anchorY)
	bar.Position = UDim2.fromScale(0, anchorY)
	bar.Size = UDim2.fromScale(1, 0) -- slid open by `tweenBars`
	bar.BackgroundColor3 = Color3.new(0, 0, 0)
	bar.BorderSizePixel = 0
	bar.Parent = gui
	return bar
end
local bars = { createBar(0), createBar(1) }

local function tweenBars(height: number, seconds: number, style: Enum.EasingStyle)
	for _, bar in bars do
		TweenService:Create(bar, TweenInfo.new(seconds, style, Enum.EasingDirection.InOut), {
			Size = UDim2.fromScale(1, height),
		}):Play()
	end
end

local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BorderSizePixel = 0
flash.BackgroundTransparency = 1
flash.Parent = gui

local caption = Instance.new("TextLabel")
caption.AnchorPoint = Vector2.new(0.5, 1)
caption.Position = UDim2.fromScale(0.5, 1 - BARS - 0.05)
caption.Size = UDim2.fromScale(0.8, 0.06)
caption.BackgroundTransparency = 1
caption.Font = Enum.Font.GothamMedium
caption.Text = "M I D N I G H T"
caption.TextScaled = true
caption.TextColor3 = Color3.fromRGB(235, 238, 245)
caption.TextTransparency = 1
caption.Parent = gui
Instance.new("UITextSizeConstraint", caption).MaxTextSize = 30

local skipButton = Instance.new("TextButton")
skipButton.AnchorPoint = Vector2.new(1, 1)
skipButton.Position = UDim2.new(1, -16, 1 - BARS, -8)
skipButton.Size = UDim2.fromOffset(190, 34)
skipButton.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
skipButton.BackgroundTransparency = 0.7
skipButton.Font = Enum.Font.GothamMedium
skipButton.Text = "[Space / Tap to Skip]"
skipButton.TextTransparency = 0.4
skipButton.TextColor3 = Color3.fromRGB(240, 240, 245)
skipButton.TextSize = 16
skipButton.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

-- ------------------------------------------------------------------ helicopter

local function helicopterScene(entry: CFrame): Scene
	local oculus = MuseumPlan.Origin * CFrame.new(0, 124, 0) -- the glass
	local ropes = BreachLayout.GetRopes(entry, MuseumPlan.Origin)
	local height = BreachLayout.HELICOPTER_HEIGHT
	local body: Part, tail: Part, fin: Part, rotor: Part, rotor2: Part, beam: Part, spot: SpotLight
	local ropeParts: { Part } = {}

	local function setup(cleanup: { Instance })
		local dark, metal = Color3.fromRGB(38, 42, 48), Enum.Material.Metal
		body = makePart(Vector3.new(7, 6, 12), CFrame.identity, dark, metal, cleanup)
		body.Shape = Enum.PartType.Ball
		tail = makePart(Vector3.new(1.2, 1.2, 12), CFrame.identity, dark, metal, cleanup)
		fin = makePart(Vector3.new(0.4, 4, 2), CFrame.identity, dark, metal, cleanup)
		rotor = makePart(Vector3.new(30, 0.15, 1.4), CFrame.identity, Color3.fromRGB(20, 20, 20), metal, cleanup)
		rotor2 = makePart(Vector3.new(1.4, 0.15, 30), CFrame.identity, Color3.fromRGB(20, 20, 20), metal, cleanup)
		-- The searchlight: a faint cone of light under the helicopter, and a real light on whatever it shines on.
		beam = makePart(
			Vector3.new(270, 34, 34),
			CFrame.identity,
			Color3.fromRGB(255, 238, 190),
			Enum.Material.Neon,
			cleanup
		)
		beam.Shape = Enum.PartType.Cylinder
		beam.Transparency = 1
		spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Bottom
		spot.Angle = 40
		spot.Range = 320
		spot.Brightness = 6
		spot.Color = Color3.fromRGB(255, 238, 190)
		spot.Shadows = false
		spot.Parent = body
		for i = 1, #ropes do
			ropeParts[i] = makePart(
				Vector3.new(0.3, 0.3, 0.1),
				CFrame.identity,
				Color3.fromRGB(176, 150, 98),
				Enum.Material.Fabric,
				cleanup
			)
		end
	end

	-- The helicopter is built round `body`; its other parts are placed from it each frame.
	local function place(at: CFrame, t: number)
		body.CFrame = at
		tail.CFrame = at * CFrame.new(0, 0.6, 9)
		fin.CFrame = at * CFrame.new(0, 2.6, 14.5)
		local spin = at * CFrame.new(0, 4, 0) * CFrame.Angles(0, t * 40, 0)
		rotor.CFrame = spin
		rotor2.CFrame = spin
	end

	local broke = false
	local function breakGlass(cleanup: { Instance })
		broke = true
		flash.BackgroundTransparency = 0
		for _ = 1, 70 do
			local angle = rng:NextNumber(0, math.pi * 2)
			local radius = rng:NextNumber(0, 11)
			local size = rng:NextNumber(0.4, 1.4)
			local shard = makePart(
				Vector3.new(size, size * 0.2, size * rng:NextNumber(0.6, 1.2)),
				oculus * CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius),
				Color3.fromRGB(190, 225, 240),
				Enum.Material.Glass,
				cleanup
			)
			shard.Transparency = 0.4
			shard.Anchored = false
			shard.AssemblyLinearVelocity =
				Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-20, 0), rng:NextNumber(-8, 8))
			shard.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-6, 6), 0)
			Debris:AddItem(shard, 3.5)
		end
	end

	local liveCleanup: { Instance }

	-- Shot 1 and 2, from outside: the museum at night, then the helicopter flying in over it. Ends over the glass, where
	-- the drop in begins.
	local from = Vector3.new(-340, 38, 335)
	local to = Vector3.new(-300, 64, 322)
	local domeLook = MuseumPlan.Origin.Position + Vector3.new(0, 92, 0)
	local arrive = MuseumPlan.Origin.Position + Vector3.yAxis * (height + DROP_HEIGHT)
	local depart = Vector3.new(-720, 330, -220) -- far off to the left, a speck with a light
	local flyDirection = (arrive - depart).Unit

	local function outside(t: number): Vector3
		local flown = math.clamp(t / OUTSIDE, 0, 1)
		local eased = 1 - (1 - flown) ^ 1.7 -- fast at first, then slowing down over the glass
		local bob = Vector3.new(0, math.sin(t * 2.1) * 1.2, 0) * flown
		local position = depart:Lerp(arrive, eased) + bob
		local bank = CFrame.Angles(0, 0, -0.28 * (1 - flown) * (1 - flown))
		place(CFrame.lookAt(position, position + flyDirection) * bank, t)
		beam.Transparency = 0.9
		beam.CFrame = body.CFrame * CFrame.new(0, -135, 0) * CFrame.Angles(0, 0, math.rad(90))
		spot.Enabled = true

		caption.TextTransparency = 1 - math.min(between(t, 0.5, 1.4), 1 - between(t, 3, 3.9))
		flash.BackgroundTransparency = 1 - between(t, OUTSIDE - 0.45, OUTSIDE)
		for _, part in ropeParts do
			part.Size = Vector3.new(0.3, 0.3, 0.1)
			part.CFrame = CFrame.new(0, -500, 0)
		end

		local camera_ = from:Lerp(to, between(t, 0, OUTSIDE))
		local look = domeLook:Lerp(position, between(t, 2.4, 5.4))
		camera.CFrame = shake(CFrame.lookAt(camera_, look), 0.04 + 0.12 * flown * flown)
		return look
	end

	-- Shot 3, from the atrium floor: the helicopter drops through the glass and the ropes unroll.
	local function inside(t: number, since: number): Vector3
		local hover = MuseumPlan.Origin.Position + Vector3.yAxis * height -- over the oculus
		local descent = between(t, 1.4, 3.4)
		local at = CFrame.new(hover + Vector3.yAxis * DROP_HEIGHT * (1 - descent)) * CFrame.Angles(0, since * 0.15, 0)
		place(at, since)
		beam.Transparency = 1 -- the cone would wash out the view up through the well
		spot.Enabled = false
		caption.TextTransparency = 1
		if t >= 1.4 and not broke then
			breakGlass(liveCleanup)
		end
		flash.BackgroundTransparency = if t < 1.4 then between(t, 0, 0.35) else math.clamp((t - 1.4) / 0.5, 0, 1)

		local unroll = between(t, 3.4, 5.4)
		for i, rope in ropes do
			local tip = rope.Top:Lerp(rope.Base, unroll)
			local part = ropeParts[i]
			part.Size = Vector3.new(0.3, 0.3, math.max(0.1, (rope.Top - tip).Magnitude))
			part.CFrame = CFrame.lookAt((rope.Top + tip) / 2, tip)
		end

		-- From the floor looking up through the well, then down to where the ropes land.
		local eye = Vector3.new(0, 10, 40) + MuseumPlan.Origin.Position
		local lookUp = MuseumPlan.Origin.Position + Vector3.new(0, 105, 0)
		local lookDown = entry.Position + Vector3.new(0, 6, 0)
		local look = lookUp:Lerp(lookDown, between(t, 4.6, 6.4))
		local rumble = if t > 1.2 and t < 3.6 then 0.5 else 0.05
		camera.CFrame = shake(CFrame.lookAt(eye, look), rumble)
		return look
	end

	local function frame(t: number)
		if t < OUTSIDE then
			return outside(t)
		end
		return inside(t - OUTSIDE, t)
	end

	return {
		beats = {
			{ at = 0, fov = 56 },
			{ at = 2.4, fov = 48 },
			{ at = 4.4, fov = 38 }, -- a long lens on the helicopter
			{ at = OUTSIDE, fov = 64 },
			{ at = OUTSIDE + 1.4, fov = 56 },
			{ at = OUTSIDE + 3.4, fov = 60 },
			{ at = OUTSIDE + 4.6, fov = 52 },
		},
		setup = function(cleanup)
			liveCleanup = cleanup
			setup(cleanup)
		end,
		frame = frame,
	}
end

-- ------------------------------------------------------------------ wall blast

local function wallBlastScene(wall: CFrame): Scene
	local into = wall.RightVector
	local centre = wall.Position + Vector3.yAxis * 5
	local blast: Part, crater: Part
	local fired = false
	local liveCleanup: { Instance }

	local function explode()
		fired = true
		blast.Transparency = 0
		crater.Transparency = 0
		flash.BackgroundTransparency = 0.2
		for _ = 1, 28 do
			local size = rng:NextNumber(0.6, 2)
			local chunk = makePart(
				Vector3.one * size,
				CFrame.new(
					centre
						- into * 1.5
						+ Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), rng:NextNumber(-3, 3))
				) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0),
				Color3.fromRGB(110, 106, 100),
				Enum.Material.Concrete,
				liveCleanup
			)
			chunk.Anchored = false
			chunk.CanCollide = true
			chunk.AssemblyLinearVelocity = -into * rng:NextNumber(30, 65)
				+ Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(8, 28), rng:NextNumber(-12, 12))
			chunk.AssemblyAngularVelocity =
				Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8))
			Debris:AddItem(chunk, 4)
		end
		local smoke = Instance.new("Smoke")
		smoke.Size = 12
		smoke.Opacity = 0.5
		smoke.RiseVelocity = 6
		smoke.Parent = crater
	end

	return {
		beats = { { at = 0, fov = 64 }, { at = 2.6, fov = 56 }, { at = 4.2, fov = 52 } },
		setup = function(cleanup)
			liveCleanup = cleanup
			blast = makePart(
				Vector3.one * 2,
				CFrame.new(centre - into),
				Color3.fromRGB(255, 160, 40),
				Enum.Material.Neon,
				cleanup
			)
			blast.Shape = Enum.PartType.Ball
			blast.Transparency = 1
			-- The hole as seen from outside the wall.
			crater = makePart(
				Vector3.new(0.6, 10, 9),
				wall * CFrame.new(-0.4, 5, 0),
				Color3.fromRGB(22, 20, 20),
				Enum.Material.Slate,
				cleanup
			)
			crater.Transparency = 1
		end,
		frame = function(t: number)
			if t >= 2.6 and not fired then
				explode()
			end
			if fired then
				local age = t - 2.6
				blast.Size = Vector3.one * (2 + 40 * between(age, 0, 0.5))
				blast.Transparency = math.clamp(age / 0.8, 0, 1)
				flash.BackgroundTransparency = math.clamp(0.2 + age / 0.6, 0, 1)
			end
			-- A slow push-in towards the wall from outside, which the blast then rocks.
			local back = 52 - 14 * between(t, 0, 5.5)
			local from = centre - into * back + Vector3.yAxis * 6
			local rock = if fired then 0.9 * math.exp(-(t - 2.6) * 1.2) else 0.05
			camera.CFrame = shake(CFrame.lookAt(from, centre), rock)
			return centre
		end,
	}
end

-- ------------------------------------------------------------------ playing it

-- The final move: the camera arcs round to the side of the local character and settles behind it, where the default
-- camera sits, while the bars slide away and the field of view returns to the game's.
local function swoopBehindCharacter(seconds: number)
	-- The server moves everyone into the museum as the game starts, so the swoop waits for that and follows the character.
	local waited = os.clock()
	while workspace:GetAttribute("RoundState") ~= "InGame" and os.clock() - waited < 2 do
		RunService.RenderStepped:Wait()
	end
	local function getRoot(): BasePart?
		local character = player.Character
		return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	if not getRoot() then
		return
	end
	local start = camera.CFrame

	tweenBars(0, seconds, Enum.EasingStyle.Sine)
	TweenService:Create(camera, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		FieldOfView = GAME_FOV,
	}):Play()
	local began = os.clock()
	while true do
		local a = math.clamp((os.clock() - began) / seconds, 0, 1)
		local eased = smooth(a)
		local root = getRoot()
		if not root then
			break
		end
		local focus = root.Position + Vector3.yAxis * 2
		local behind = root.Position - root.CFrame.LookVector * 12 + Vector3.yAxis * 5
		local side = root.Position + root.CFrame.RightVector * 14 + Vector3.yAxis * 10 -- the bend of the arc
		local goal = CFrame.lookAt(behind, focus)
		local position = start.Position:Lerp(side, eased):Lerp(side:Lerp(behind, eased), eased) -- quadratic Bezier
		camera.CFrame = CFrame.new(position) * start.Rotation:Lerp(goal.Rotation, eased)
		if a >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	end
end

local function play(kind: string, entry: CFrame)
	local scene = if kind == "Helicopter" then helicopterScene(entry) else wallBlastScene(entry)
	local cleanup: { Instance } = {}
	local skipped = workspace:GetAttribute("IntroSkipped") == true -- set by the server once a majority has voted
	local voted = false
	local fovTween: Tween? = nil

	-- The key sink below stops the keys; this also stops touch and gamepad movement when the default controls exist.
	local voteRemote = ReplicatedStorage:WaitForChild("IntroSkipVote") :: RemoteEvent
	local function refreshButton()
		local needed = workspace:GetAttribute("IntroSkipNeeded") or 1
		local count = if needed > 1 then ` {workspace:GetAttribute("IntroSkipVotes") or 0}/{needed}` else ""
		skipButton.Text = (if voted then "Voted to skip" else "[Space / Tap to Skip]") .. count
	end
	local function vote()
		if not voted then
			voted = true
			voteRemote:FireServer()
			refreshButton()
		end
	end
	refreshButton()
	local watching = {
		workspace:GetAttributeChangedSignal("IntroSkipped"):Connect(function()
			skipped = workspace:GetAttribute("IntroSkipped") == true
		end),
		workspace:GetAttributeChangedSignal("IntroSkipVotes"):Connect(refreshButton),
		workspace:GetAttributeChangedSignal("IntroSkipNeeded"):Connect(refreshButton),
	}

	local module = player:WaitForChild("PlayerScripts"):FindFirstChild("PlayerModule")
	local controls = if module then (require(module :: ModuleScript) :: any):GetControls() else nil
	if controls then
		controls:Disable()
	end
	ContextActionService:BindActionAtPriority(ACTION, function(_, state, input)
		if
			state == Enum.UserInputState.Begin
			and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA)
		then
			vote()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.UserInputType.Keyboard, Enum.UserInputType.Gamepad1)
	table.insert(
		watching,
		skipButton.Activated:Connect(function()
			vote()
		end)
	)

	-- Only exists while the cutscene does: `endScene` destroys it, so it never runs in a round, skipped or not.
	local blur = Instance.new("DepthOfFieldEffect")
	blur.Name = "IntroCutsceneBlur"
	blur.FarIntensity = FAR_BLUR
	blur.NearIntensity = 0
	blur.InFocusRadius = 40
	blur.FocusDistance = 60
	blur.Parent = Lighting

	-- Everything the scene drew or changed, undone. The one cleanup for the end and for a skip.
	local function endScene()
		for _, connection in watching do
			connection:Disconnect()
		end
		if fovTween then
			fovTween:Cancel()
		end
		blur:Destroy()
		for _, instance in cleanup do
			instance:Destroy()
		end
		flash.BackgroundTransparency = 1
	end

	camera.CameraType = Enum.CameraType.Scriptable
	gui.Enabled = true
	flash.BackgroundTransparency = 1
	tweenBars(BARS, BARS_IN, Enum.EasingStyle.Sine)

	local ok, err = pcall(function()
		scene.setup(cleanup)
		local started = os.clock()
		local beat = 1
		while not skipped do
			local t = os.clock() - started
			if t >= BreachLayout.IntroTime(kind) then
				break
			end
			-- Each waypoint eases the field of view towards its own until the next one.
			local beats = scene.beats
			while beat <= #beats and t >= beats[beat].at do
				local nextAt = if beats[beat + 1] then beats[beat + 1].at else beats[beat].at + 1.5
				local tween = TweenService:Create(
					camera,
					TweenInfo.new(nextAt - beats[beat].at, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
					{ FieldOfView = beats[beat].fov }
				)
				fovTween = tween
				tween:Play()
				beat += 1
			end
			local focus = scene.frame(t)
			blur.FocusDistance = (camera.CFrame.Position - focus).Magnitude
			RunService.RenderStepped:Wait()
		end
	end)
	if not ok then
		warn(`Intro cutscene failed: {err}`)
	end

	endScene()
	local swooped, swoopError = pcall(swoopBehindCharacter, if skipped then SWOOP_SKIPPED else SWOOP)
	if not swooped then
		warn(`Intro cutscene swoop failed: {swoopError}`)
	end

	ContextActionService:UnbindAction(ACTION)
	if controls then
		controls:Enable()
	end
	gui.Enabled = false
	for _, bar in bars do
		bar.Size = UDim2.fromScale(1, 0)
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	camera.FieldOfView = GAME_FOV
	camera.CameraType = Enum.CameraType.Custom
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

local function onBreach()
	local kind = workspace:GetAttribute("BreachType")
	local entry = workspace:GetAttribute("BreachCFrame")
	local startsAt = workspace:GetAttribute("BreachStartsAt")
	if playing or not (kind and entry and startsAt) then
		return
	end
	if workspace:GetServerTimeNow() - startsAt > LATE then -- joined too late to see it
		return
	end
	playing = true
	play(kind, entry)
	playing = false
end

workspace:GetAttributeChangedSignal("BreachStartsAt"):Connect(onBreach)
task.spawn(onBreach)
