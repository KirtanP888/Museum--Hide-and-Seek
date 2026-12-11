--!strict
-- Blend Mode (thieves posing beside a prop) and sprinting, which share one stamina pool.
-- The server owns all state; clients send input and draw the pose. What replicates:
--   player "Stamina" (0-100), "BlendScore" (0-100) and "BlendAligned" (both nil when not blending)
--   character "Pose" (pose name, nil when mobile) and "Plastered" (true while it wears the stone look, which outlasts the pose)
-- It reads workspace "ThiefDrainMultiplier" and player "SpeedMultiplier", both 1 if unset.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Poses = require(ReplicatedStorage.Poses)

local TEAM_NAME = "Thieves"
local THIEF_PROMPTS = { PosePrompt = true, StealPrompt = true, EscapePrompt = true }
local TICK = 0.1
local MAX_STAMINA = 100
local MIN_STAMINA_TO_POSE = 10
local DRAIN_PER_SECOND = 4 -- at complexity 1
local SPRINT_DRAIN_PER_SECOND = 15
local REGEN_PER_SECOND = 8
local WALK_SPEED = 16
local SPRINT_FACTOR = 1.6
local TURN_STEP = math.rad(8)
local TURN_INTERVAL = 0.1 -- seconds between steps while a turn key is held
local ACTION_COOLDOWN = 0.08 -- a little under TURN_INTERVAL, so network jitter doesn't drop steps
local PLASTER_LINGER = 1.5 -- seconds the plaster look outlasts a pose, so a guard can catch a broken one
local STATUE_MATERIAL = Enum.Material.Marble -- what the museum's statues are made of (Palette.Statue in studio/museum)
local STATUE_COLOR = Color3.fromRGB(244, 241, 234)
local CHAMELEON_FADE = 0.6 -- seconds for the body to take on the statue's colour when posing, and to lose it again

local PLINTH_RADIUS = 2 -- studs between the middle of a plinth and of the statue on it, at most

local START_SCORE = 50
local ALIGN_TOLERANCE = 12 -- degrees off the prop's facing that still count as aligned
local ALIGNED_GAIN = 12 -- score per second
local MISALIGNED_LOSS = 6 -- score per second, plus up to MISALIGNED_LOSS_FACTOR when facing backwards
local MISALIGNED_LOSS_FACTOR = 18
local MOTION_LOSS = 0.1 -- score per pixel of mouse movement
local MAX_MOTION = 500 -- pixels accepted per message
local CAMERA_PIXELS = 5 -- pixels one degree of camera movement counts for (sticks, touch, locked mouse)

type ActivePose = { prop: BasePart, character: Model, root: BasePart, index: number, score: number, motion: number }

local ThiefController = {}

-- Server ---------------------------------------------------------------------

local active: { [Player]: ActivePose } = {}
local removePlaster: { [Player]: (immediate: boolean?) -> () } = {}
local lastAction: { [Player]: number } = {}
local sprinting: { [Player]: boolean } = {}

-- Turns the thief to stone. The look comes from the statue they stand beside (a chameleon, not a perfect copy): its
-- material at once and its colour over CHAMELEON_FADE, and the same in reverse when it comes off.
local function plaster(player: Player, character: Model, material: Enum.Material, color: Color3)
	local undo: { () -> () } = {}
	local tweens: { Tween } = {}
	local originalColors: { [BasePart]: Color3 } = {}
	local function set(instance: any, property: string, value: any)
		local old = instance[property]
		instance[property] = value
		table.insert(undo, function()
			instance[property] = old
		end)
	end
	local function fade(part: BasePart, to: Color3)
		local tween = TweenService:Create(part, TweenInfo.new(CHAMELEON_FADE), { Color = to })
		table.insert(tweens, tween)
		tween:Play()
	end

	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") then
			set(item, "Material", material)
			originalColors[item] = item.Color
			table.insert(undo, function()
				item.Color = originalColors[item]
			end)
			fade(item, color)
			if item:IsA("MeshPart") then
				set(item, "TextureID", "")
			end
		elseif item:IsA("SpecialMesh") then
			set(item, "TextureId", "")
		elseif item:IsA("Decal") then
			set(item, "Transparency", 1)
		elseif item:IsA("Clothing") or item:IsA("ShirtGraphic") or item:IsA("SurfaceAppearance") then
			set(item, "Parent", nil)
		end
	end
	character:SetAttribute("Plastered", true)
	table.insert(undo, function()
		character:SetAttribute("Plastered", nil)
	end)

	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		for _, tween in tweens do
			tween:Cancel()
		end
		if character.Parent then
			for _, restore in undo do
				restore()
			end
		end
	end

	local fading = false
	local remove
	remove = function(immediate: boolean?)
		if finished or (fading and not immediate) then
			return
		end
		if immediate then
			if removePlaster[player] == remove then
				removePlaster[player] = nil
			end
			finish()
			return
		end
		-- The guard's window to catch a broken pose is over: lose the statue's colour, then the material.
		fading = true
		character:SetAttribute("Plastered", nil)
		for _, tween in tweens do
			tween:Cancel()
		end
		table.clear(tweens)
		for part, original in originalColors do
			if part.Parent then
				fade(part, original)
			end
		end
		task.delay(CHAMELEON_FADE, function()
			if removePlaster[player] == remove then
				removePlaster[player] = nil
			end
			finish()
		end)
	end
	removePlaster[player] = remove
end

local function stopPosing(player: Player)
	local pose = active[player]
	if not pose then
		return
	end
	active[player] = nil
	pose.character:SetAttribute("Pose", nil)
	player:SetAttribute("BlendScore", nil)
	player:SetAttribute("BlendAligned", nil)
	pose.root.Anchored = false

	local remove = removePlaster[player]
	task.delay(PLASTER_LINGER, function()
		if removePlaster[player] == remove then
			remove()
		end
	end)
end

-- Shows every guard where a noise came from, or where the alarm spotted a thief.
function ThiefController.PingGuards(position: Vector3, isThief: boolean?)
	for _, player in Players:GetPlayers() do
		if player.Team and player.Team.Name == "Guards" then
			ReplicatedStorage.NoisePing:FireClient(player, position, isThief)
		end
	end
end

-- The statue the thief stands beside: the prop itself, or the statue standing on it when it is a plinth (the prop a thief
-- beside a statue is usually closest to). Nil when the prop is no statue.
local function findStatue(prop: BasePart): BasePart?
	if prop:GetAttribute("Statue") then
		return prop
	end
	local ground = Vector3.new(1, 0, 1)
	for _, other in CollectionService:GetTagged("BlendProp") do
		if
			other:IsA("BasePart")
			and other:GetAttribute("Statue")
			and ((other.Position - prop.Position) * ground).Magnitude < PLINTH_RADIUS
		then
			return other
		end
	end
	return nil
end

-- The pose of the statue the thief stands beside, or the first pose when the prop isn't a statue.
local function getStartingPose(statue: BasePart?): number
	local name = statue and statue:GetAttribute("Statue")
	for index, pose in Poses do
		if pose.Statue == name then
			return index
		end
	end
	return 1
end

-- Blends in where the thief stands, facing whichever way they face: lining up with the prop is up to them.
local function startPosing(player: Player, prop: BasePart)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if
		not (character and humanoid and root)
		or humanoid.Health <= 0
		or humanoid.FloorMaterial == Enum.Material.Air
		or player:GetAttribute("Stamina") < MIN_STAMINA_TO_POSE
	then
		return
	end
	if removePlaster[player] then -- still fading from the last pose
		removePlaster[player](true)
	end

	root.Anchored = true
	local statue = findStatue(prop)
	plaster(
		player,
		character,
		if statue then statue.Material else STATUE_MATERIAL,
		if statue then statue.Color else STATUE_COLOR
	)
	local index = getStartingPose(statue)
	active[player] = { prop = prop, character = character, root = root, index = index, score = START_SCORE, motion = 0 }
	player:SetAttribute("BlendScore", START_SCORE)
	character:SetAttribute("Pose", Poses[index].Name)
end

-- Degrees between the way the thief faces and the way the prop does.
local function getMisalignment(pose: ActivePose): number
	local facing = pose.prop.CFrame * CFrame.Angles(0, math.rad(pose.prop:GetAttribute("Facing") or 0), 0)
	return math.deg(facing.LookVector:Angle(pose.root.CFrame.LookVector))
end

local function updateBlend(player: Player, pose: ActivePose, deltaTime: number)
	local misalignment = getMisalignment(pose)
	local aligned = misalignment <= ALIGN_TOLERANCE
	local rate = if aligned then ALIGNED_GAIN else -MISALIGNED_LOSS - MISALIGNED_LOSS_FACTOR * misalignment / 180
	pose.score = math.clamp(pose.score + rate * deltaTime - pose.motion * MOTION_LOSS, 0, 100)
	pose.motion = 0
	player:SetAttribute("BlendScore", pose.score)
	player:SetAttribute("BlendAligned", aligned)
	if pose.score == 0 then
		stopPosing(player)
		ThiefController.PingGuards(pose.root.Position)
	end
end

local function onMotion(player: Player, pixels: unknown)
	local pose = active[player]
	if pose and typeof(pixels) == "number" and pixels > 0 then -- NaN fails the comparison
		pose.motion += math.min(pixels, MAX_MOTION)
	end
end

local function onAction(player: Player, action: unknown)
	if action == "SprintStart" or action == "SprintStop" then
		sprinting[player] = action == "SprintStart"
		return
	end
	local pose = active[player]
	local now = os.clock()
	if not pose or now - (lastAction[player] or 0) < ACTION_COOLDOWN then
		return
	end
	lastAction[player] = now

	if action == "NextPose" then
		pose.index = pose.index % #Poses + 1
		pose.character:SetAttribute("Pose", Poses[pose.index].Name)
	elseif action == "TurnLeft" then
		pose.root.CFrame *= CFrame.Angles(0, TURN_STEP, 0)
	elseif action == "TurnRight" then
		pose.root.CFrame *= CFrame.Angles(0, -TURN_STEP, 0)
	end
end

-- Breaks off anyone blending in beside a prop that is about to be taken away.
function ThiefController.Release(container: Instance)
	for player, pose in active do
		if pose.prop:IsDescendantOf(container) then
			stopPosing(player)
		end
	end
end

local function addPrompt(prop: Instance)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PosePrompt"
	prompt.ActionText = "Blend in / break off"
	prompt.KeyboardKeyCode = Enum.KeyCode.G -- not E, which steals: artifact stands are often beside a prop
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonB
	prompt.RequiresLineOfSight = false
	prompt.Parent = prop
	prompt.Triggered:Connect(function(player)
		if active[player] then
			stopPosing(player)
		elseif player.Team and player.Team.Name == TEAM_NAME then
			startPosing(player, prop :: BasePart)
		end
	end)
end

local function addPlayer(player: Player)
	player:SetAttribute("Stamina", MAX_STAMINA)
	local function addCharacter(character: Model)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.Died:Connect(function()
			stopPosing(player)
		end)
	end
	player.CharacterAdded:Connect(addCharacter)
	player.CharacterRemoving:Connect(function()
		stopPosing(player)
		removePlaster[player] = nil
	end)
	if player.Character then
		addCharacter(player.Character)
	end
end

local function updatePlayer(player: Player, deltaTime: number)
	local pose = active[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	local velocity = if root then root.AssemblyLinearVelocity * Vector3.new(1, 0, 1) else Vector3.zero

	local rate = REGEN_PER_SECOND
	if pose then
		rate = -DRAIN_PER_SECOND * Poses[pose.index].Complexity
	elseif sprinting[player] and velocity.Magnitude > 1 then
		rate = -SPRINT_DRAIN_PER_SECOND
	end
	if rate < 0 and player.Team and player.Team.Name == TEAM_NAME then
		rate *= workspace:GetAttribute("ThiefDrainMultiplier") or 1
	end

	local stamina = math.clamp((player:GetAttribute("Stamina") or MAX_STAMINA) + rate * deltaTime, 0, MAX_STAMINA)
	player:SetAttribute("Stamina", stamina)
	if stamina == 0 then
		sprinting[player] = nil -- out of breath until the key is pressed again
		stopPosing(player)
	elseif pose then
		updateBlend(player, pose, deltaTime)
	end

	if humanoid then
		humanoid.WalkSpeed = WALK_SPEED
			* (player:GetAttribute("SpeedMultiplier") or 1)
			* (if sprinting[player] then SPRINT_FACTOR else 1)
	end
end

function ThiefController.StartServer()
	CollectionService:GetInstanceAddedSignal("BlendProp"):Connect(addPrompt)
	for _, prop in CollectionService:GetTagged("BlendProp") do
		addPrompt(prop)
	end

	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(addPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		stopPosing(player)
		removePlaster[player] = nil
		lastAction[player] = nil
		sprinting[player] = nil
	end)

	ReplicatedStorage.ThiefAction.OnServerEvent:Connect(onAction)
	ReplicatedStorage.BlendMotion.OnServerEvent:Connect(onMotion)
	task.spawn(function()
		while true do
			local deltaTime = task.wait(TICK)
			for _, player in Players:GetPlayers() do
				updatePlayer(player, deltaTime)
			end
		end
	end)
end

-- Client ---------------------------------------------------------------------

local function getPose(name: string): Poses.Pose?
	for _, pose in Poses do
		if pose.Name == name then
			return pose
		end
	end
	return nil
end

-- Overrides the animated joints each frame, which also freezes any idle animation.
local function drawPoses()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local name = character and character:GetAttribute("Pose")
		local pose = name and getPose(name :: string)
		if character and pose then
			for _, joint in character:GetDescendants() do
				if joint:IsA("AnimationConstraint") or joint:IsA("Motor6D") then -- Motor6D rigs end Feb 2027
					joint.Transform = pose.Joints[joint.Name] or CFrame.identity
				end
			end
		end
	end
end

-- Pixels the mouse moved since the last call. Camera turns count too, which covers sticks, touch and a locked mouse.
local getMotion: () -> number
do
	local lastMouse, lastLook = Vector2.zero, Vector3.zAxis
	function getMotion(): number
		local mouse, look = UserInputService:GetMouseLocation(), workspace.CurrentCamera.CFrame.LookVector
		local pixels = (mouse - lastMouse).Magnitude + math.deg(look:Angle(lastLook)) * CAMERA_PIXELS
		lastMouse, lastLook = mouse, look
		return if pixels < 0.5 then 0 else pixels
	end
end

function ThiefController.StartClient()
	local input = ReplicatedStorage:WaitForChild("ThiefInput") :: InputContext
	local sprint = ReplicatedStorage:WaitForChild("MovementInput"):WaitForChild("Sprint") :: InputAction
	local remote = ReplicatedStorage:WaitForChild("ThiefAction") :: RemoteEvent
	local motionRemote = ReplicatedStorage:WaitForChild("BlendMotion") :: UnreliableRemoteEvent
	local nextPose = input:WaitForChild("NextPose") :: InputAction
	local turnLeft, turnRight =
		input:WaitForChild("TurnLeft") :: InputAction, input:WaitForChild("TurnRight") :: InputAction

	nextPose.Pressed:Connect(function()
		remote:FireServer("NextPose")
	end)
	sprint.Pressed:Connect(function()
		remote:FireServer("SprintStart")
	end)
	sprint.Released:Connect(function()
		remote:FireServer("SprintStop")
	end)

	RunService.PreSimulation:Connect(function()
		local character = Players.LocalPlayer.Character
		input.Enabled = character ~= nil and character:GetAttribute("Pose") ~= nil
		drawPoses()
	end)

	task.spawn(function()
		while true do
			task.wait(TURN_INTERVAL)
			local motion = getMotion()
			if input.Enabled then
				if motion > 0 then
					motionRemote:FireServer(motion)
				end
				if turnLeft:GetState() then
					remote:FireServer("TurnLeft")
				elseif turnRight:GetState() then
					remote:FireServer("TurnRight")
				end
			end
		end
	end)

	-- Blending in and stealing are no use to guards. Enabled belongs to the server, so this hides prompts by distance.
	local hidden: { [ProximityPrompt]: number } = {}
	ProximityPromptService.PromptShown:Connect(function(prompt)
		local team = Players.LocalPlayer.Team
		if THIEF_PROMPTS[prompt.Name] and not (team and team.Name == TEAM_NAME) then
			hidden[prompt] = prompt.MaxActivationDistance
			prompt.MaxActivationDistance = 0
		end
	end)
	Players.LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function()
		for prompt, distance in hidden do
			prompt.MaxActivationDistance = distance
		end
		table.clear(hidden)
	end)
end

return ThiefController
