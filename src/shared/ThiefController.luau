--!strict
-- Blend Mode and sprinting, which share one stamina pool. A thief blends in two ways ("BlendMode"):
--   Wall: the Blend ability (the Camouflage key), always available. The body takes on the look of the wall beside it,
--     whichever way the thief faces; a plain wall hides well, a busy or mixed one badly ("BlendCap" is the best score it
--     allows). With nothing close enough to blend into it does not start, and "BlendMessage" says so.
--   Takeover: in the place of any figure or statue (the V prompt on every blend prop). The figure is hidden, whole, until
--     the thief leaves it, and the thief faces its way. A statue with a known pose (`Poses`) also needs that pose: a wrong
--     one caps the score low enough for a flashlight to catch them. Any other figure (a samurai, an astronaut...) takes any pose.
--     The thief is "locked in" ("BlendLocked") while they face the figure's way in a pose that fits. Only then does posing
--     cost stamina (slower than on a wall), and only then does a flashlight pass over them: a guard has to accuse them.
--     The stone look (or the figure's costume) fades in as they turn to line up ("TakeoverMatch", 0 facing away to 1).
-- The server owns all state; clients send input and draw the pose. What replicates:
--   player "Stamina" (0-100), "BlendScore" (0-100), "BlendAligned", "BlendMode", "BlendCap" and "BlendPoseMatch"
--   (all nil when not blending), "BlendTurn" (takeover only: degrees still to turn, positive is left) and
--   "BlendMessage" (why blending in failed, for a moment)
--   player "BlendLocked", "TakeoverMatch" and "BlendFacing" (takeover only; the facing is where TakeoverRing draws its arc)
--   character "Pose" (pose name, nil when mobile) and "Plastered" (true while it wears the stone look, which outlasts the pose)
--   statue "TakenOver" (true while a thief stands in its place)
-- It reads workspace "ThiefDrainMultiplier", player "SpeedMultiplier" (both 1 if unset) and "CarryWeight" (see Loot).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Keys = require(ReplicatedStorage.Keys)
local Loot = require(ReplicatedStorage.Loot)
local RoundRules = require(ReplicatedStorage.RoundRules)
local SoundBank = require(ReplicatedStorage.SoundBank)
local Poses = require(ReplicatedStorage.Poses)

local TEAM_NAME = "Thieves"
-- CutPrompt is both the camera boxes' and the fuse boxes'. The server refuses guards on its own; this only hides them.
local THIEF_PROMPTS =
	{ TakeoverPrompt = true, StealPrompt = true, GrabPrompt = true, EscapePrompt = true, CutPrompt = true }
local TICK = 0.1
local MAX_STAMINA = 100
local MIN_STAMINA_TO_POSE = 10
local DRAIN_PER_SECOND = 3 -- at complexity 1
local TAKEOVER_DRAIN_FACTOR = 0.6 -- a figure's place can be held longer than a wall
local TAUNT_STAMINA = 10 -- paid back by a taunt that does not end in a catch
local SPRINT_DRAIN_PER_SECOND = 15
local GUARD_SPRINT_DRAIN_PER_SECOND = 12 -- guards tire too, only a little slower (8 s of running against 6.7)
local REGEN_PER_SECOND = 8
local WALK_SPEED = 16
local SPRINT_FACTOR = 1.6
local TURN_STEP = math.rad(8)
local TURN_INTERVAL = 0.1 -- seconds between steps while a turn key is held
local ACTION_COOLDOWN = 0.08 -- a little under TURN_INTERVAL, so network jitter doesn't drop steps
local PLASTER_LINGER = 1.5 -- seconds the plaster look outlasts a pose, so a guard can catch a broken one
local CHAMELEON_FADE = 0.6 -- seconds for the body to take on the statue's colour when posing, and to lose it again

local WALL_REACH = 3.5 -- studs from the thief's middle to a wall they can blend into
local WALL_SLOPE = 0.6 -- how flat a surface may be and still count as a wall: furniture, cases and plinths count, floors do not
local WALL_SAMPLES_ACROSS = { -1.5, 0, 1.5 } -- studs either side of the thief where the wall is sampled
local WALL_SAMPLES_UP = { -2, -0.5, 1 } -- studs above the thief's middle (legs, body, head)
local WALL_BEST = 95 -- the best score a perfectly plain wall allows
local WALL_GAP_PENALTY = 60 -- score lost if none of the samples hit the wall (open space beside the thief)
local WALL_MATERIAL_PENALTY = 20 -- score lost per extra material in the samples
local WALL_COLOR_PENALTY = 160 -- score lost per unit of colour spread (average RGB distance from the mean, 0 to 1)
local WRONG_POSE_CAP = 25 -- best score in a taken-over statue's place without its pose (under FlashlightService's line)
local TAUNT_SECONDS = 1.2 -- how long a taunt's wave lasts, and leaves the thief open to the beam
local TAUNT_COOLDOWN = 6
local MESSAGE_TIME = 2 -- seconds "BlendMessage" stays set

local START_SCORE = 50
local LINE_UP_TIME = 6 -- seconds after taking a place before a score run down to nothing throws the thief out
local ALIGN_TOLERANCE = 12 -- degrees off the prop's facing that still count as aligned
local ALIGNED_GAIN = 12 -- score per second
local MISALIGNED_LOSS = 6 -- score per second, plus up to MISALIGNED_LOSS_FACTOR when facing backwards
local MISALIGNED_LOSS_FACTOR = 18
local MOTION_LOSS = 0.1 -- score per pixel of mouse movement
local MAX_MOTION = 500 -- pixels accepted per message
local CAMERA_PIXELS = 5 -- pixels one degree of camera movement counts for (sticks, touch, locked mouse)

type Mode = "Wall" | "Takeover"
type ActivePose = {
	mode: Mode,
	prop: BasePart?, -- the taken-over figure
	facing: Vector3, -- the way the thief should face
	cap: number, -- best score this spot allows (before weight)
	character: Model,
	root: BasePart,
	index: number,
	score: number,
	motion: number,
	started: number, -- os.clock() when the pose began
	undoTakeover: (() -> ())?,
	fade: (strength: number) -> (), -- how much of the look shows, 0 to 1
}

local ThiefController = {}
ThiefController.ALIGN_TOLERANCE = ALIGN_TOLERANCE

-- Server ---------------------------------------------------------------------

local active: { [Player]: ActivePose } = {}
local removePlaster: { [Player]: (immediate: boolean?) -> () } = {}
local lastAction: { [Player]: number } = {}
local lastTaunt: { [Player]: number } = {}
local sprinting: { [Player]: boolean } = {}

-- Turns the thief to stone. The look comes from the statue they stand beside (a chameleon, not a perfect copy): its
-- material at once and its colour over CHAMELEON_FADE, and the same in reverse when it comes off. Returns a function that
-- sets how much of the look shows (a thief lining up in a figure's place).
local function plaster(player: Player, character: Model, material: Enum.Material, color: Color3): (number) -> ()
	local undo: { () -> () } = {}
	local tweens: { Tween } = {}
	local originalColors: { [BasePart]: Color3 } = {}
	local originalMaterials: { [BasePart]: Enum.Material } = {}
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

	-- The engine draws the standard figure's head smooth whatever its Material says (seen in a play test, T189), so while
	-- disguised it wears a bare copy of its own mesh, which does take the material. The loop below gives the copy the look.
	local head = character:FindFirstChild("Head")
	if head and head:IsA("MeshPart") then
		local mask = head:Clone()
		mask:ClearAllChildren() -- no joints, face or wrap: only the shape
		mask.Name = "StoneHead"
		mask.Anchored = false
		mask.CanCollide = false
		mask.CanQuery = false -- sight rays still hit the hidden head behind it
		mask.CanTouch = false
		mask.Massless = true
		local weld = Instance.new("Weld")
		weld.Part0 = head
		weld.Part1 = mask
		weld.Parent = mask
		mask.Parent = character
		set(head, "Transparency", 1)
		table.insert(undo, function()
			mask:Destroy()
		end)
	end

	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") then
			originalMaterials[item] = item.Material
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
		elseif
			item:IsA("Clothing")
			or item:IsA("ShirtGraphic")
			or item:IsA("SurfaceAppearance")
			or item:IsA("FaceControls") -- a dynamic head's face: its smile and eye shapes still show through a flat colour
		then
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

	local shown: number? = nil
	return function(strength: number)
		strength = math.round(strength * 50) / 50
		if finished or fading or strength == shown then
			return
		end
		shown = strength
		for _, tween in tweens do
			tween:Cancel()
		end
		table.clear(tweens)
		for part, original in originalColors do
			part.Color = original:Lerp(color, strength)
			part.Material = if strength >= 0.5 then material else originalMaterials[part]
		end
	end
end

local function stopPosing(player: Player)
	local pose = active[player]
	if not pose then
		return
	end
	active[player] = nil
	pose.character:SetAttribute("Pose", nil)
	for _, attribute in
		{
			"BlendScore",
			"BlendAligned",
			"BlendMode",
			"BlendCap",
			"BlendPoseMatch",
			"BlendTurn",
			"BlendLocked",
			"BlendFacing",
			"TakeoverMatch",
		}
	do
		player:SetAttribute(attribute, nil)
	end
	if pose.undoTakeover then
		pose.undoTakeover() -- before unanchoring, so the thief steps off the plinth where they got on
	end
	pose.root.Anchored = false

	local remove = removePlaster[player]
	task.delay(PLASTER_LINGER, function()
		if removePlaster[player] == remove then
			remove()
		end
	end)
end

-- The lobby fallback may keep the old character if Roblox cannot load a replacement.
function ThiefController.ResetMovement(player: Player)
	sprinting[player] = nil
	stopPosing(player)
end

local noise = Instance.new("BindableEvent")
ThiefController.Noise = noise.Event -- (position: Vector3); the server's practice guard listens for it
local taunted = Instance.new("BindableEvent")
ThiefController.Taunted = taunted.Event -- (thief: Player); RoundManager pays for the risky ones

-- Whether a thief is running flat out, which a Silent Footsteps thief has to be for a motion sensor to hear them.
function ThiefController.IsSprinting(player: Player): boolean
	return sprinting[player] == true and Loot.canSprint(player:GetAttribute("CarryWeight") or 0)
end

-- Shows every guard where a noise came from, or where the alarm spotted a thief.
function ThiefController.PingGuards(position: Vector3, isThief: boolean?, tag: string?)
	noise:Fire(position)
	for _, player in Players:GetPlayers() do
		if player.Team and player.Team.Name == "Guards" then
			ReplicatedStorage.NoisePing:FireClient(player, position, isThief, tag)
		end
	end
end

-- Whether a thief counts as hidden: blended on a wall, or locked in to a figure's place.
function ThiefController.IsHidden(player: Player): boolean
	local mode = player:GetAttribute("BlendMode")
	return mode ~= nil and (mode ~= "Takeover" or player:GetAttribute("BlendLocked") == true)
end

-- The statue the thief stands beside: the prop itself, or the statue standing on it when it is a plinth (the prop a thief
-- beside a statue is usually closest to). Nil when the prop is no statue.
local function tell(player: Player, message: string)
	player:SetAttribute("BlendMessage", message)
	task.delay(MESSAGE_TIME, function()
		if player:GetAttribute("BlendMessage") == message then
			player:SetAttribute("BlendMessage", nil)
		end
	end)
end
ThiefController.Tell = tell

-- The character, humanoid and root of a thief who is able to start blending in, or nil.
local function getReadyBody(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if
		not (character and humanoid and root)
		or humanoid.Health <= 0
		or humanoid.FloorMaterial == Enum.Material.Air
		or not (player.Team and player.Team.Name == TEAM_NAME)
	then
		return nil, nil, nil
	end
	if player:GetAttribute("Stamina") < MIN_STAMINA_TO_POSE then
		tell(player, "Too tired to hold still")
		return nil, nil, nil
	end
	return character, humanoid, root
end

-- Freezes the thief, gives them the look and starts scoring how well they blend in.
local function begin(
	player: Player,
	character: Model,
	root: BasePart,
	mode: Mode,
	prop: BasePart?,
	facing: Vector3,
	cap: number,
	look: { material: Enum.Material, color: Color3 },
	index: number
): ActivePose
	if removePlaster[player] then -- still fading from the last pose
		removePlaster[player](true)
	end
	root.Anchored = true
	local fade = plaster(player, character, look.material, look.color)
	local score = math.min(START_SCORE, cap)
	local pose = {
		mode = mode,
		prop = prop,
		facing = facing,
		cap = cap,
		character = character,
		root = root,
		index = index,
		score = score,
		motion = 0,
		started = os.clock(),
		undoTakeover = nil,
		fade = fade,
	}
	active[player] = pose
	player:SetAttribute("BlendMode", mode)
	player:SetAttribute("BlendCap", cap)
	player:SetAttribute("BlendScore", score)
	character:SetAttribute("Pose", Poses[index].Name)
	return pose
end

-- The way a prop faces (its Facing attribute is measured from the part).
local function getFacing(prop: BasePart): Vector3
	return (prop.CFrame * CFrame.Angles(0, math.rad(prop:GetAttribute("Facing") or 0), 0)).LookVector
end

-- Looks at the wall nearest the thief, on any side: the way out of it, the look to take on, and the best score it allows.
-- Nil when no wall is close enough.
local function readWall(
	character: Model,
	root: BasePart
): (Vector3?, { material: Enum.Material, color: Color3 }?, number)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local nearest: RaycastResult? = nil
	for i = 0, 7 do
		local direction = (root.CFrame * CFrame.Angles(0, i * math.pi / 4, 0)).LookVector * WALL_REACH
		local hit = workspace:Raycast(root.Position, direction, params)
		if hit and math.abs(hit.Normal.Y) < WALL_SLOPE and (not nearest or hit.Distance < nearest.Distance) then
			nearest = hit
		end
	end
	if not nearest then
		return nil, nil, 0
	end

	local normal = (nearest.Normal * Vector3.new(1, 0, 1)).Unit
	local across = normal:Cross(Vector3.yAxis)
	local materials: { [Enum.Material]: { Color3 } } = {}
	local colors: { Color3 } = {}
	local misses, samples = 0, 0
	for _, side in WALL_SAMPLES_ACROSS do
		for _, up in WALL_SAMPLES_UP do
			samples += 1
			local origin = root.Position + across * side + Vector3.yAxis * up
			local hit = workspace:Raycast(origin, -normal * (WALL_REACH + 1), params)
			if hit and hit.Instance:IsA("BasePart") and math.abs(hit.Normal.Y) < WALL_SLOPE then
				local part = hit.Instance :: BasePart
				local material = hit.Material
				materials[material] = materials[material] or {}
				table.insert(materials[material], part.Color)
				table.insert(colors, part.Color)
			else
				misses += 1
			end
		end
	end
	if #colors == 0 then
		return nil, nil, 0
	end

	local mean = Vector3.zero
	for _, color in colors do
		mean += Vector3.new(color.R, color.G, color.B)
	end
	mean /= #colors
	local spread = 0
	for _, color in colors do
		spread += (Vector3.new(color.R, color.G, color.B) - mean).Magnitude
	end
	spread /= #colors

	local kinds, main, mainCount = 0, nearest.Material, 0
	for material, list in materials do
		kinds += 1
		if #list > mainCount then
			main, mainCount = material, #list
		end
	end
	local mainColor = Vector3.zero
	for _, color in materials[main] do
		mainColor += Vector3.new(color.R, color.G, color.B)
	end
	mainColor /= mainCount

	local cap = WALL_BEST
		- WALL_GAP_PENALTY * misses / samples
		- WALL_MATERIAL_PENALTY * (kinds - 1)
		- WALL_COLOR_PENALTY * spread
	return normal,
		{ material = main, color = Color3.new(mainColor.X, mainColor.Y, mainColor.Z) },
		math.clamp(cap, 0, WALL_BEST)
end

-- Blends into the nearest wall around the thief, whichever way they face.
local function startWallBlend(player: Player)
	local character, _, root = getReadyBody(player)
	if not (character and root) then
		return
	end
	local normal, look, cap = readWall(character, root)
	if not (normal and look) then
		tell(player, "Nothing near you to blend into. Get close to a wall or an object")
		return
	end
	-- A score of 0 would throw them straight out again and ping the guards
	if math.min(cap, Loot.blendCap(player:GetAttribute("CarryWeight") or 0)) < 1 then
		tell(player, "Too busy here to blend in. Try a plainer wall")
		return
	end
	begin(player, character, root, "Wall", nil, normal, cap, look, 1)
end

-- Steps into a statue's place: the statue is hidden (kept, not destroyed) and put back exactly as it was when the thief
-- leaves, however that happens. The thief keeps the way they face and starts standing: the pose is up to them.
-- The thieves who are blended in right now.
function ThiefController.GetBlended(): { Player }
	local thieves = {}
	for player in active do
		table.insert(thieves, player)
	end
	return thieves
end

local function startTakeover(player: Player, statue: BasePart)
	if statue:GetAttribute("TakenOver") then
		return
	end
	local character, humanoid, root = getReadyBody(player)
	if not (character and humanoid and root) then
		return
	end

	local hidden: { [Instance]: { [string]: any } } = {}
	local function hide(instance: Instance, properties: { [string]: any })
		local old = {}
		for property, value in properties do
			old[property] = (instance :: any)[property];
			(instance :: any)[property] = value
		end
		hidden[instance] = old
	end
	local function hidePart(part: BasePart)
		hide(part, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	end
	-- The whole figure goes, not only the part that carries the prompt: a samurai or an astronaut is made of several parts.
	-- Parts that sit below the figure's feet (its plinth) stay.
	-- The same folder can also hold other figures and the room itself, so only parts standing on the figure's own spot count.
	local feet = statue.Position.Y - statue.Size.Y / 2
	local footprint = math.max(statue.Size.X, statue.Size.Z)
	local figure: { Instance } = { statue }
	local piece = statue.Parent
	if piece and piece:IsA("Model") then
		for _, other in piece:GetChildren() do
			if other ~= statue and other:IsA("BasePart") and other.Position.Y > feet then
				local apart = (other.Position - statue.Position) * Vector3.new(1, 0, 1)
				if apart.Magnitude <= footprint + 1.5 and math.max(other.Size.X, other.Size.Z) <= footprint * 2 + 2 then
					table.insert(figure, other)
				end
			end
		end
	end
	for _, part in figure do
		hidePart(part :: BasePart)
		for _, item in part:GetDescendants() do
			if item:IsA("BasePart") then
				hidePart(item)
			elseif item:IsA("Decal") then
				hide(item, { Transparency = 1 })
			end
		end
	end
	statue:SetAttribute("TakenOver", true)

	local returnTo = root.CFrame
	local bottom = statue.Position - Vector3.yAxis * statue.Size.Y / 2
	local standAt = bottom + Vector3.yAxis * (humanoid.HipHeight + root.Size.Y / 2)
	local pose = begin(
		player,
		character,
		root,
		"Takeover",
		statue,
		getFacing(statue),
		100,
		{ material = statue.Material, color = statue.Color },
		1
	)
	root.CFrame = root.CFrame.Rotation + standAt
	player:SetAttribute("BlendFacing", pose.facing)

	-- A figure that is not a statue (a samurai, an astronaut) is worn: copies of its parts ride on the thief, fixed so that
	-- they sit exactly where the figure stood when the thief faces the way it does, and the thief's own body is hidden.
	local costume: Folder? = nil
	local bodyParts: { [BasePart]: number } = {}
	if not statue:GetAttribute("Statue") then
		costume = Instance.new("Folder")
		costume.Name = "Costume"
		local facing = getFacing(statue)
		local aligned = CFrame.lookAt(standAt, standAt + Vector3.new(facing.X, 0, facing.Z))
		for _, part in figure do
			local copy = (part :: BasePart):Clone()
			for _, tag in CollectionService:GetTags(copy) do
				CollectionService:RemoveTag(copy, tag) -- a copy is not another prop
			end
			for _, item in copy:GetDescendants() do
				if item:IsA("BasePart") or item:IsA("ProximityPrompt") then
					item:Destroy()
				end
			end
			-- a clone of a part that has been hidden above would be invisible: show it as it was
			local old = hidden[part]
			if old and old.Transparency ~= nil then
				copy.Transparency = old.Transparency
			end
			copy.Anchored = false
			copy.CanCollide = false
			copy.CanQuery = false
			copy.CanTouch = false
			copy.Massless = true
			copy.CastShadow = true
			local weld = Instance.new("Weld")
			weld.Name = "CostumeWeld"
			weld.Part0 = root
			weld.Part1 = copy
			weld.C0 = aligned:Inverse() * (part :: BasePart).CFrame
			weld.Parent = copy
			copy.Parent = costume
		end
		costume.Parent = character
		for _, item in character:GetDescendants() do
			if item:IsA("BasePart") and item ~= root and item.Transparency < 1 and not costume:IsAncestorOf(item) then
				bodyParts[item] = item.Transparency
			end
		end

		-- Lining up swaps the plain figure for the costume, a little at a time
		local costumeParts: { [BasePart]: number } = {}
		for _, part in costume:GetChildren() do
			costumeParts[part :: BasePart] = (part :: BasePart).Transparency
		end
		local fadeBody = pose.fade
		pose.fade = function(strength: number)
			fadeBody(strength)
			for part, transparency in costumeParts do
				part.Transparency = 1 - (1 - transparency) * strength
			end
			for part, transparency in bodyParts do
				part.Transparency = transparency + (1 - transparency) * strength
			end
		end
	end

	pose.undoTakeover = function()
		if costume then
			costume:Destroy()
		end
		for part, transparency in bodyParts do
			part.Transparency = transparency
		end
		if character.Parent and root.Parent then
			root.CFrame = returnTo
		end
		for instance, old in hidden do
			for property, value in old do
				(instance :: any)[property] = value
			end
		end
		statue:SetAttribute("TakenOver", nil)
	end
end

-- Degrees between the way the thief faces and the way they should.
local function getMisalignment(pose: ActivePose): number
	return math.deg(pose.facing:Angle(pose.root.CFrame.LookVector))
end

local function updateBlend(player: Player, pose: ActivePose, deltaTime: number)
	-- A wall blend looks the same facing any way; only a figure's place has a way to face.
	local misalignment = if pose.mode == "Wall" then 0 else getMisalignment(pose)
	local aligned = misalignment <= ALIGN_TOLERANCE
	local rate = if aligned then ALIGNED_GAIN else -MISALIGNED_LOSS - MISALIGNED_LOSS_FACTOR * misalignment / 180
	local cap = pose.cap
	if pose.mode == "Takeover" and pose.prop then
		local nearness = RoundRules.TakeoverMatch(misalignment, ALIGN_TOLERANCE)
		player:SetAttribute("TakeoverMatch", nearness)
		pose.fade(nearness)
		local match = RoundRules.PoseFits(Poses, pose.prop:GetAttribute("Statue") :: string?, pose.index)
		player:SetAttribute("BlendPoseMatch", match)
		player:SetAttribute("BlendLocked", aligned and match)
		player:SetAttribute(
			"BlendTurn",
			math.round(math.deg(pose.root.CFrame.LookVector:Angle(pose.facing, Vector3.yAxis)))
		)
		if not match then
			cap = math.min(cap, WRONG_POSE_CAP)
		end
	end
	cap = math.min(cap, Loot.blendCap(player:GetAttribute("CarryWeight") or 0)) -- loot on the back is a tell
	-- Time to turn and find the pose: the score stays low enough to be caught, but does not end the takeover yet.
	local lining = pose.mode == "Takeover" and os.clock() - pose.started < LINE_UP_TIME
	local least = if lining then math.min(1, cap) else 0
	pose.score = math.clamp(pose.score + rate * deltaTime - pose.motion * MOTION_LOSS, least, cap)
	pose.motion = 0
	player:SetAttribute("BlendScore", pose.score)
	player:SetAttribute("BlendAligned", aligned)
	if pose.score == 0 then
		stopPosing(player) -- silently: leaving a disguise never pings the guards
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
	if pose and workspace:GetAttribute("RoundState") == "PostGame" then
		return -- held for the end-of-round reveal
	end
	local now = os.clock()
	if now - (lastAction[player] or 0) < ACTION_COOLDOWN then
		return
	end
	if action == "Camouflage" then
		lastAction[player] = now
		if pose then
			stopPosing(player)
		elseif workspace:GetAttribute("RoundState") == "InGame" then -- not while still waiting in the lobby
			startWallBlend(player)
		end
		return
	end
	if not pose then
		return
	end
	lastAction[player] = now

	if action == "Taunt" then
		if now - (lastTaunt[player] or 0) >= TAUNT_COOLDOWN then
			lastTaunt[player] = now
			local character = pose.character
			character:SetAttribute("Taunting", true) -- clients draw the wave; a beam on them now catches them
			task.delay(TAUNT_SECONDS, function()
				character:SetAttribute("Taunting", nil)
				if active[player] == pose and character.Parent then -- still posed, so the wave did not get them caught
					local stamina = player:GetAttribute("Stamina") + TAUNT_STAMINA
					player:SetAttribute("Stamina", math.min(MAX_STAMINA, stamina))
				end
			end)
			SoundBank.PlayOnce("Taunt", pose.root)
			taunted:Fire(player)
		end
	elseif action == "NextPose" then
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
		if pose.prop and pose.prop:IsDescendantOf(container) then
			stopPosing(player)
		end
	end
end

-- Props that are not figures, in the exhibits: a thief can blend in beside them (and steal them) but not take their place.
local NOT_FIGURES = {
	"Lantern",
	"Barrel",
	"Trunk",
	"Chest",
	"Luggage",
	"Churns",
	"Easel",
	"Stela",
	"Microscope",
	"Molecule",
	"Skull",
	"Samples",
	"Specimen",
	"Crate",
}

-- Whether a prop is a statue or a figure (a samurai, an astronaut, a suit of armour): the things a thief can take the place
-- of. Benches, plants, cases and the like are not. `Piece` (the kit piece, set by the museum builder) says it outright; for
-- a museum built before that, a statue has the `Statue` attribute and an exhibit's figure has its own name.
local function isFigure(prop: BasePart): boolean
	if prop:GetAttribute("Statue") then
		return true
	end
	local piece = prop:GetAttribute("Piece")
	if typeof(piece) == "string" then
		return piece:find("^Statue_") ~= nil or piece:find("^Armour") ~= nil
	end
	if prop.Name == "Main" then
		return false -- a furniture or decor piece of a room
	end
	for _, word in NOT_FIGURES do
		if prop.Name:find(word) then
			return false
		end
	end
	return true
end
ThiefController.IsFigure = isFigure

-- Every statue and figure gets a prompt to take its place.
local function addPrompt(prop: Instance)
	if not prop:IsA("BasePart") or not isFigure(prop) then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TakeoverPrompt"
	prompt.ActionText = "Take over / step out"
	prompt.KeyboardKeyCode = Enum.KeyCode.V
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.RequiresLineOfSight = false
	prompt.Parent = prop
	prompt.Triggered:Connect(function(player)
		local pose = active[player]
		if pose then
			stopPosing(player)
		elseif player.Team and player.Team.Name == TEAM_NAME then
			startTakeover(player, prop)
			local taken = active[player]
			if taken then
				updateBlend(player, taken, 0) -- a thief already facing the right way is locked in from the first moment
			end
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
		character.Destroying:Connect(function() -- a caught thief's character is destroyed, not killed
			stopPosing(player)
		end)
	end
	player.CharacterAdded:Connect(addCharacter)
	player.CharacterRemoving:Connect(function()
		ThiefController.ResetMovement(player)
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
	local weight = player:GetAttribute("CarryWeight") or 0
	local sprint = sprinting[player] and Loot.canSprint(weight)
	local guard = player.Team ~= nil and player.Team.Name == "Guards"
	if pose and (pose.character ~= character or not pose.character.Parent) then
		stopPosing(player) -- the body it was on is gone
		pose = nil
	end
	if pose and workspace:GetAttribute("RoundState") == "PostGame" then
		return -- held for the end-of-round reveal
	end

	local rate = REGEN_PER_SECOND
	if pose then
		rate = -DRAIN_PER_SECOND * Poses[pose.index].Complexity
		if pose.mode == "Takeover" then
			-- no cost until locked in
			rate = if player:GetAttribute("BlendLocked") then rate * TAKEOVER_DRAIN_FACTOR else 0
		end
	elseif sprint and velocity.Magnitude > 1 then
		rate = -(if guard then GUARD_SPRINT_DRAIN_PER_SECOND else SPRINT_DRAIN_PER_SECOND)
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
		-- Guards stand still for the thieves' head start (RoundRules.HEAD_START)
		local held = guard
			and RoundRules.GuardsHeld(workspace:GetAttribute("GuardsHeldUntil"), workspace:GetServerTimeNow())
		humanoid.WalkSpeed = if held
			then 0
			else WALK_SPEED * (player:GetAttribute("SpeedMultiplier") or 1) * Loot.speedFactor(weight) * (if sprint
				then SPRINT_FACTOR
				else 1)
		humanoid.JumpHeight = if held then 0 else 7.2 -- Roblox's default
		humanoid.JumpPower = if held then 0 else 50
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
		lastTaunt[player] = nil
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
-- A taunt's wave: the right arm up, its forearm going side to side.
local function getWave(joint: string): CFrame?
	if joint == "RightShoulder" then
		return CFrame.Angles(0, 0, math.rad(150))
	elseif joint == "RightElbow" then
		return CFrame.Angles(0, 0, math.sin(os.clock() * 14) * math.rad(40))
	end
	return nil
end

-- A figure that is worn has no limbs to wave, so a taunt rocks and hops the whole costume. Drawn by each client, on C1,
-- which the server never changes.
local function wobbleCostume(character: Instance, taunting: boolean)
	local costume = character:FindFirstChild("Costume")
	if not costume then
		return
	end
	local beat = os.clock() * 9
	local wobble = if taunting
		then CFrame.new(0, math.abs(math.sin(beat)) * 0.35, 0) * CFrame.Angles(0, 0, math.sin(beat) * math.rad(10))
		else CFrame.identity
	for _, part in costume:GetChildren() do
		local weld = part:FindFirstChild("CostumeWeld")
		if weld and weld:IsA("Weld") then
			weld.C1 = weld.C0:Inverse() * wobble:Inverse() * weld.C0
		end
	end
end

local function drawPoses()
	local figures: { Instance } = CollectionService:GetTagged("Decoy") -- a thief's decoy holds a pose too
	for _, player in Players:GetPlayers() do
		table.insert(figures, player.Character)
	end
	for _, character in figures do
		local name = character and character:GetAttribute("Pose")
		local pose = name and getPose(name :: string)
		if character and pose then
			local taunting = character:GetAttribute("Taunting")
			wobbleCostume(character, taunting == true)
			for _, joint in character:GetDescendants() do
				if joint:IsA("AnimationConstraint") or joint:IsA("Motor6D") then -- Motor6D rigs end Feb 2027
					local wave = if taunting then getWave(joint.Name) else nil
					joint.Transform = wave or pose.Joints[joint.Name] or CFrame.identity
				end
			end
		end
	end
end

-- Camera turns count on every device. Only consecutive mouse samples represent pointer movement.
-- On touch, GetMouseLocation jumps from the previous tap to the POSE button even when the camera is still.
local getMotion: () -> number
do
	local lastMouse: Vector2? = nil
	local lastLook = Vector3.zAxis
	function getMotion(): number
		local look = workspace.CurrentCamera.CFrame.LookVector
		local pixels = math.deg(look:Angle(lastLook)) * CAMERA_PIXELS
		lastLook = look
		if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			local mouse = UserInputService:GetMouseLocation()
			if lastMouse then
				pixels += (mouse - lastMouse).Magnitude
			end
			lastMouse = mouse
		else
			lastMouse = nil
		end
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

	local tauntInput = ReplicatedStorage:WaitForChild("TauntInput") :: InputContext
	local taunt = tauntInput:WaitForChild("Taunt") :: InputAction
	taunt.Pressed:Connect(function()
		remote:FireServer("Taunt")
	end)
	nextPose.Pressed:Connect(function()
		remote:FireServer("NextPose")
	end)
	sprint.Pressed:Connect(function()
		remote:FireServer("SprintStart")
	end)
	sprint.Released:Connect(function()
		remote:FireServer("SprintStop")
	end)
	local camouflage = ReplicatedStorage:WaitForChild("MovementInput"):WaitForChild("Camouflage") :: InputAction
	camouflage.Pressed:Connect(function()
		local team = Players.LocalPlayer.Team
		if team and team.Name == TEAM_NAME then
			remote:FireServer("Camouflage")
		end
	end)

	-- A line under the blend meter while posed, saying how to get out and what else can be done
	local hintGui = Instance.new("ScreenGui")
	hintGui.Name = "PoseHint"
	hintGui.ResetOnSpawn = false
	hintGui.Enabled = false
	local hintLabel = Instance.new("TextLabel")
	hintLabel.AnchorPoint = Vector2.new(0.5, 0)
	hintLabel.Position = UDim2.fromScale(0.5, 0.28) -- until the meter is there to sit under
	hintLabel.AutomaticSize = Enum.AutomaticSize.XY
	hintLabel.BackgroundColor3 = Color3.new(0, 0, 0)
	hintLabel.BackgroundTransparency = 0.45
	hintLabel.TextColor3 = Color3.new(1, 1, 1)
	hintLabel.Font = Enum.Font.GothamMedium
	hintLabel.TextSize = 16
	hintLabel.RichText = true
	local hintPadding = Instance.new("UIPadding")
	hintPadding.PaddingTop, hintPadding.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	hintPadding.PaddingLeft, hintPadding.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	hintPadding.Parent = hintLabel
	hintLabel.Parent = hintGui
	hintGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local function poseHint(): string
		local takeover = Players.LocalPlayer:GetAttribute("BlendMode") == "Takeover"
		local wrongPose = Players.LocalPlayer:GetAttribute("BlendPoseMatch") == false
		if Keys.Device() == "Touch" then
			return "<b>STOP</b> steps out" -- the buttons are labelled already
		end
		local out =
			`<b>[{Keys.Get("MovementInput", "Camouflage")}]</b> {if takeover then "step out" else "stop blending"}`
		local rest = `<b>[{Keys.Get("ThiefInput", "NextPose")}]</b> change pose   `
			.. `<b>[{Keys.Get("ThiefInput", "TurnLeft")}]</b> <b>[{Keys.Get("ThiefInput", "TurnRight")}]</b> turn   `
			.. `<b>[{Keys.Get("TauntInput", "Taunt")}]</b> wave`
		return `{out}   {rest}{if takeover and wrongPose then "\n(a statue needs its own pose)" else ""}`
	end

	RunService.PreSimulation:Connect(function()
		local character = Players.LocalPlayer.Character
		input.Enabled = character ~= nil and character:GetAttribute("Pose") ~= nil
		local team = Players.LocalPlayer.Team
		hintGui.Enabled = input.Enabled and team ~= nil and team.Name == TEAM_NAME
		if hintGui.Enabled then
			hintLabel.Text = poseHint()
			local meter = Players.LocalPlayer.PlayerGui:FindFirstChild("BlendScore")
			local panel = meter and meter:FindFirstChildOfClass("Frame")
			if panel then
				hintLabel.Position = UDim2.new(0.5, 0, 0, panel.AbsolutePosition.Y + panel.AbsoluteSize.Y + 8)
			end
		end
		tauntInput.Enabled = input.Enabled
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

	-- Blending in, stealing and cutting are no use to guards. Enabled belongs to the server, so this hides prompts by distance.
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
