--!strict
-- The guard's flashlight. Its beam catches any thief who isn't disguised, and disguised ones who move or blend in badly
-- (a blend score under EXPOSED_BELOW; in a figure's place, not being locked in), once it has been on them for a moment
-- or the guard is close. A thief who is camouflaged and still, even one locked into a statue, is caught only if the beam
-- stays on them for CAMOUFLAGE_HOLD_TIME (an accusation is the faster way). A passing flash catches nobody. Loot on a thief's back makes them a bigger target: the beam reaches a little further around them.
-- A practice guard (GuardBot) carries the same beam and catches by the same rules.

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Teams = game:GetService("Teams")

local BeamHold = require(script.Parent.BeamHold)
local DecoyService = require(script.Parent.DecoyService)
local GuardPowers = require(script.Parent.GuardPowers)
local PingService = require(script.Parent.PingService)
local SmokeService = require(script.Parent.SmokeService)
local CosmeticCatalogue = require(ReplicatedStorage.CosmeticCatalogue)
local FlashlightSkin = require(ReplicatedStorage.FlashlightSkin)
local Loot = require(ReplicatedStorage.Loot)
local RoundRules = require(ReplicatedStorage.RoundRules)
local SoundBank = require(ReplicatedStorage.SoundBank)

local TICK = 0.1
local MOVE_TOLERANCE = 0.05 -- studs per tick
local TURN_TOLERANCE = math.rad(1)
local HOLD_TIME = 0.5 -- seconds the beam must stay on a thief before it can catch them
local CLOSE_RANGE = 10 -- studs within which it catches them at once
local CAMOUFLAGE_HOLD_TIME = 2 -- seconds the beam must stay on a camouflaged, still thief (statue takeover too) to catch them
local DECOY_HOLD_TIME = 2 -- seconds in the beam that show a thief's decoy up
local DECOY_DAZZLE = 4 -- seconds without a flashlight for the guard who shows one up
local EXPOSED_BELOW = 30 -- blend score under which a still, disguised thief can be caught (see ThiefController)
local MAX_PITCH = math.rad(80)
local BEAMS = { -- by player attribute "GuardLoadout"; 60 is the longest range the engine allows
	WideBeam = { Angle = 80, Range = 35 },
	Spotlight = { Angle = 30, Range = 60 },
	-- The Motion Sensor and Fast Alarm guards give up the extremes: a middling beam for the gadget they chose
	MotionSensor = { Angle = 55, Range = 45 },
	FastAlarm = { Angle = 55, Range = 45 },
}
local SIGHT_GROUP = "Sight" -- collision group of the sight rays
local SEE_THROUGH_GROUP = "SeeThrough" -- solid to players but not to sight, like the atrium railings
local LIGHT_VISUAL = "GuardLightVisual" -- replicated to the aim and visibility clients
local CONE_SEGMENTS = 5 -- stacked cylinders that approximate the visible beam cone
local CONE_TRANSPARENCY = 0.99 -- barely there: the light on the floor and walls is what shows where a guard looks

type Sample = { cframe: CFrame, pose: string? }

local FlashlightService = {}

local detected = Instance.new("BindableEvent")
FlashlightService.Detected = detected.Event -- (guard: Player?, thief: Player); no guard for a practice guard

local samples: { [Player]: Sample } = {}
local previousScan = BeamHold.new(0)
local cones: { [Player]: { welds: { Weld }, folder: Folder } } = {} -- the visible beam of each guard holding a flashlight
local bots: { [Model]: (thief: Player) -> () } = {} -- practice guards, and what to tell each when its beam gives a thief away

-- Thieves without plaster on, plaster ones that blend in badly, and ones that moved, turned or changed pose since the last tick.
local function getExposedThieves(): { [Player]: boolean }
	local exposed = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if character and root and character:GetAttribute("Plastered") then
			local pose = character:GetAttribute("Pose") :: string?
			local last = samples[player]
			samples[player] = { cframe = root.CFrame, pose = pose }
			if last then
				local _, angle = last.cframe:ToObjectSpace(root.CFrame):ToAxisAngle()
				local distance = (root.Position - last.cframe.Position).Magnitude
				if distance > MOVE_TOLERANCE or math.abs(angle) > TURN_TOLERANCE or pose ~= last.pose then
					exposed[player] = true
				end
			end
			local score = player:GetAttribute("BlendScore")
			local faint = typeof(score) == "number" and score < EXPOSED_BELOW
			-- In a figure's place the score does not matter: not locked in is in the open; locked in, the beam needs
			-- CAMOUFLAGE_HOLD_TIME (see scan) and an accusation catches at once
			if player:GetAttribute("BlendMode") == "Takeover" then
				faint = not player:GetAttribute("BlendLocked")
			end
			if character:GetAttribute("Taunting") or faint then
				exposed[player] = true
			end
		else
			samples[player] = nil
			if root and player.Team and player.Team.Name == "Thieves" then
				exposed[player] = true
			end
		end
	end
	return exposed
end

-- True if the thief's head or torso is inside the beam with nothing in the way. Only targets inside the beam cost a ray,
-- so a ray is never longer than the light's range however far the room stretches. `flood` is the reach of a Flood, which
-- lights all round the guard instead.
local function isLit(beam: Attachment, thief: Model, params: RaycastParams, widen: number, flood: number?): boolean
	local light = beam:FindFirstChildOfClass("SpotLight") :: SpotLight
	local origin = (beam.Parent :: BasePart).Position -- the guard's body, as the beam itself can poke through a wall
	local halfAngle = math.rad(light.Angle / 2 + widen)
	if not light.Enabled then
		return false -- out (see Dazzle)
	end

	for _, name in { "Head", "HumanoidRootPart" } do
		local target = thief:FindFirstChild(name) :: BasePart?
		if target then
			local offset = target.Position - beam.WorldPosition
			local inBeam = if flood
				then offset.Magnitude <= flood
				else offset.Magnitude <= light.Range and beam.WorldCFrame.LookVector:Angle(offset) <= halfAngle
			local hit = inBeam and workspace:Raycast(origin, target.Position - origin, params)
			if hit and hit.Instance:IsDescendantOf(thief) then
				return true
			end
		end
	end
	return false
end

local function scan()
	local exposed = getExposedThieves()
	local current = BeamHold.new(os.clock())
	local params = RaycastParams.new()
	params.CollisionGroup = SIGHT_GROUP
	local guards: { [Instance]: Model? } = {} -- each player or practice guard, and the body that holds the beam
	for _, player in Players:GetPlayers() do
		guards[player] = player.Character
	end
	for bot in bots do
		guards[bot] = bot
	end
	local held = RoundRules.GuardsHeld(workspace:GetAttribute("GuardsHeldUntil"), workspace:GetServerTimeNow())
	for guard, character in guards do
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local beam = root and root:FindFirstChild("Beam") :: Attachment?
		-- The thieves' head start: no human guard's beam catches until the countdown ends (the practice guard has its own)
		local holding = held and guard:IsA("Player")
		if character and beam and not holding and not SmokeService.covers((root :: BasePart).Position) then
			params.FilterDescendantsInstances = { character }
			local player = if guard:IsA("Player") then guard else nil
			local flood = if player and GuardPowers.Flooding(player) then GuardPowers.FLOOD_RANGE else nil
			local focused = player ~= nil and GuardPowers.Focused(player)
			for _, thief in Teams.Thieves:GetPlayers() do
				local target = thief.Character
				local widen = Loot.BEAM_WIDEN_PER_WEIGHT * (thief:GetAttribute("CarryWeight") or 0)
				if target and isLit(beam, target, params, widen, flood) then
					local distance = (target:GetPivot().Position - character:GetPivot().Position).Magnitude
					local onSpotted = bots[guard :: any]
					if onSpotted and exposed[thief] then
						onSpotted(thief)
					end
					if player then
						PingService.Backup(player, target:GetPivot().Position)
					end
					local seconds = if focused or distance <= CLOSE_RANGE then 0 else HOLD_TIME
					local caught = BeamHold.ready(previousScan, current, beam, target, seconds, exposed[thief] == true)
					-- A camouflaged thief that stays hidden is still caught by a beam that does not leave them; a
					-- missed scan resets this hold, and a catch above settles the thief for this scan
					if not caught and exposed[thief] ~= true then
						caught = BeamHold.ready(previousScan, current, beam, target, CAMOUFLAGE_HOLD_TIME, true)
					end
					if caught then
						detected:Fire(if guard:IsA("Player") then guard else nil, thief)
					end
				end
			end
			for _, decoy in CollectionService:GetTagged(DecoyService.TAG) do
				if decoy:IsA("Model") and isLit(beam, decoy, params, 0, flood) then
					if BeamHold.ready(previousScan, current, beam, decoy, DECOY_HOLD_TIME, true) then
						DecoyService.Break(decoy)
						if guard:IsA("Player") then
							FlashlightService.Dazzle(guard, DECOY_DAZZLE)
							local message = `That was a decoy. Flashlight out for {DECOY_DAZZLE} s`
							ReplicatedStorage.Accuse:FireClient(guard, message)
						end
					end
				end
			end
		end
	end
	previousScan = current
end

local hideCone

-- Offset of each cone segment from the guard's root, following the beam's current aim.
local function placeCone(player: Player, beam: Attachment)
	local cone = cones[player]
	if not cone then
		return
	end
	local length = (beam:FindFirstChildOfClass("SpotLight") :: SpotLight).Range / CONE_SEGMENTS
	for i, weld in cone.welds do
		weld.C0 = beam.CFrame * CFrame.new(0, 0, -(i - 0.5) * length) * CFrame.Angles(0, math.pi / 2, 0)
	end
end

-- A faint cone along the beam, so thieves round a corner see the light sweep the floor before the guard arrives.
-- Purely visual: it can't be touched, collided with or hit by a ray (the sight rays must not stop on it).
local function showCone(player: Player, root: BasePart, beam: Attachment, color: Color3)
	hideCone(player)
	local light = beam:FindFirstChildOfClass("SpotLight") :: SpotLight
	local length = light.Range / CONE_SEGMENTS
	local tan = math.tan(math.rad(light.Angle / 2))
	local skin = CosmeticCatalogue.Resolve(player:GetAttribute("EquippedFlashlight"), "Flashlight")
	local far = FlashlightSkin.ConeEnd(skin.Id) or color
	local folder = Instance.new("Folder")
	folder.Name = "BeamCone"
	local welds = {}
	for i = 1, CONE_SEGMENTS do
		local radius = (i - 0.5) * length * tan
		local segment = Instance.new("Part")
		segment.Shape = Enum.PartType.Cylinder
		segment.Size = Vector3.new(length, 2 * radius, 2 * radius)
		segment.Material = Enum.Material.Neon
		segment.Color = color:Lerp(far, (i - 1) / (CONE_SEGMENTS - 1))
		segment.Transparency = CONE_TRANSPARENCY
		segment.CastShadow = false
		segment.CanCollide = false
		segment.CanQuery = false
		segment.CanTouch = false
		segment.Massless = true
		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = segment
		weld.Parent = segment
		segment.Parent = folder
		welds[i] = weld
	end
	cones[player] = { welds = welds, folder = folder }
	placeCone(player, beam)
	CollectionService:AddTag(folder, LIGHT_VISUAL)
	folder.Parent = root.Parent
end

hideCone = function(player: Player)
	local cone = cones[player]
	if cone then
		cones[player] = nil
		cone.folder:Destroy()
	end
end

-- Discover equipped lights the same way on player characters and practice guards.
local function newFlashlight()
	local flashlight = ServerStorage.Flashlight:Clone()
	CollectionService:AddTag(flashlight, LIGHT_VISUAL)
	return flashlight
end

-- While held, the beam sits on the guard's root: arm animations differ per avatar and would throw off the aim.
function FlashlightService.Give(player: Player)
	local flashlight = newFlashlight()
	local beam = flashlight.Handle.Beam
	local loadout = BEAMS[player:GetAttribute("GuardLoadout")]
	beam.Light.Angle = loadout.Angle
	beam.Light.Range = loadout.Range
	-- The skin the guard equipped in the lobby shop: looks only, never the beam's range, angle or brightness
	local skin = CosmeticCatalogue.Resolve(player:GetAttribute("EquippedFlashlight"), "Flashlight")
	beam.Light.Color = skin.Color
	if skin.Handle then
		flashlight.Handle.Color = skin.Handle
	end
	FlashlightSkin.Dress(flashlight.Handle, skin.Id, skin.Color)
	flashlight.Equipped:Connect(function()
		local root = flashlight.Parent.HumanoidRootPart
		beam.Parent = root
		if beam.Light.Enabled then
			showCone(player, root, beam, skin.Color)
		end
		SoundBank.PlayOnce("FlashlightClick", root)
	end)
	flashlight.Unequipped:Connect(function()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			SoundBank.PlayOnce("FlashlightClick", root)
		end
		previousScan.started[beam] = nil
		beam.Parent = flashlight.Handle
		hideCone(player)
	end)
	flashlight.Destroying:Connect(function()
		-- A tool destroyed while equipped has left its beam on the root, outside the tool.
		if beam.Parent then
			beam:Destroy()
		end
		hideCone(player)
	end)
	flashlight.Parent = player:WaitForChild("Backpack")
end

-- Puts a guard's flashlight out for a while: no light, no cone, and nobody caught by it.
function FlashlightService.Dazzle(player: Player, seconds: number)
	local character = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not character then
		return
	end
	local tool = character:FindFirstChild("Flashlight") or (backpack and backpack:FindFirstChild("Flashlight"))
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local beam = (root and root:FindFirstChild("Beam") or tool and tool:FindFirstChild("Beam", true)) :: Attachment?
	if not beam then
		return
	end
	local light = beam:FindFirstChildOfClass("SpotLight") :: SpotLight
	previousScan.started[beam] = nil
	light.Enabled = false
	hideCone(player)
	task.delay(seconds, function()
		if not light.Parent then
			return
		end
		light.Enabled = true
		if root and beam.Parent == root then -- still in hand
			showCone(player, root, beam, light.Color)
		end
	end)
end

-- Puts a torch in a practice guard's hand and a beam on its root, and watches that beam until the model is destroyed.
-- Returns the beam, for the guard to tilt.
function FlashlightService.AddBot(
	model: Model,
	angle: number,
	range: number,
	onSpotted: (thief: Player) -> ()
): Attachment
	local flashlight = newFlashlight()
	local beam = flashlight.Handle.Beam :: Attachment
	local light = beam:FindFirstChildOfClass("SpotLight") :: SpotLight
	light.Angle = angle
	light.Range = range
	beam.Parent = model:FindFirstChild("HumanoidRootPart")
	flashlight.Parent = model -- a Humanoid holds a Tool put inside it
	bots[model] = onSpotted
	model.Destroying:Connect(function()
		bots[model] = nil
	end)
	return beam
end

-- A character only turns left and right, so the guard's client reports how far up or down it is looking.
local function aimBeam(player: Player, pitch: unknown)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local beam = root and root:FindFirstChild("Beam") :: Attachment?
	if beam and typeof(pitch) == "number" and pitch == pitch then
		beam.CFrame = CFrame.new(beam.Position) * CFrame.Angles(math.clamp(pitch, -MAX_PITCH, MAX_PITCH), 0, 0)
		placeCone(player, beam)
	end
end

function FlashlightService.Start()
	for _, group in { SIGHT_GROUP, SEE_THROUGH_GROUP } do
		if not PhysicsService:IsCollisionGroupRegistered(group) then
			PhysicsService:RegisterCollisionGroup(group)
		end
	end
	PhysicsService:CollisionGroupSetCollidable(SIGHT_GROUP, SEE_THROUGH_GROUP, false)
	ReplicatedStorage.FlashlightAim.OnServerEvent:Connect(aimBeam)

	Players.PlayerRemoving:Connect(function(player)
		samples[player] = nil
		hideCone(player)
	end)

	task.spawn(function()
		while true do
			task.wait(TICK)
			scan()
		end
	end)
end

return FlashlightService
