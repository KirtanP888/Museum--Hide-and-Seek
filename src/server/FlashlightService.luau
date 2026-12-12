--!strict
-- The guard's flashlight. Its beam catches any thief who isn't disguised, and disguised ones who move or blend in badly
-- (a blend score under EXPOSED_BELOW), once it has been on them for a moment or the guard is close. A passing flash
-- catches nobody. Loot on a thief's back makes them a bigger target: the beam reaches a little further around them.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Teams = game:GetService("Teams")

local Loot = require(ReplicatedStorage.Loot)

local TICK = 0.1
local MOVE_TOLERANCE = 0.05 -- studs per tick
local TURN_TOLERANCE = math.rad(1)
local HOLD_TIME = 0.5 -- seconds the beam must stay on a thief before it can catch them
local CLOSE_RANGE = 10 -- studs within which it catches them at once
local EXPOSED_BELOW = 30 -- blend score under which a still, disguised thief can be caught (see ThiefController)
local MAX_PITCH = math.rad(80)
local BEAMS = { -- by player attribute "GuardLoadout"; 60 is the longest range the engine allows
	WideBeam = { Angle = 80, Range = 35 },
	Spotlight = { Angle = 30, Range = 60 },
}
local SIGHT_GROUP = "Sight" -- collision group of the sight rays
local SEE_THROUGH_GROUP = "SeeThrough" -- solid to players but not to sight, like the atrium railings

type Sample = { cframe: CFrame, pose: string? }

local FlashlightService = {}

local detected = Instance.new("BindableEvent")
FlashlightService.Detected = detected.Event -- (guard: Player, thief: Player)

local samples: { [Player]: Sample } = {}
local litSince: { [Player]: number } = {} -- thieves in a beam now, and when it reached them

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
			if typeof(score) == "number" and score < EXPOSED_BELOW then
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
-- so a ray is never longer than the light's range however far the room stretches.
local function isLit(beam: Attachment, thief: Model, params: RaycastParams, widen: number): boolean
	local light = beam:FindFirstChildOfClass("SpotLight") :: SpotLight
	local origin = (beam.Parent :: BasePart).Position -- the guard's body, as the beam itself can poke through a wall
	local halfAngle = math.rad(light.Angle / 2 + widen)

	for _, name in { "Head", "HumanoidRootPart" } do
		local target = thief:FindFirstChild(name) :: BasePart?
		if target then
			local offset = target.Position - beam.WorldPosition
			local inBeam = offset.Magnitude <= light.Range and beam.WorldCFrame.LookVector:Angle(offset) <= halfAngle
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
	local now = os.clock()
	local lit = {}
	local params = RaycastParams.new()
	params.CollisionGroup = SIGHT_GROUP
	for _, guard in Players:GetPlayers() do
		local character = guard.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local beam = root and root:FindFirstChild("Beam") :: Attachment?
		if character and beam then
			params.FilterDescendantsInstances = { character }
			for _, thief in Teams.Thieves:GetPlayers() do
				local target = thief.Character
				local widen = Loot.BEAM_WIDEN_PER_WEIGHT * (thief:GetAttribute("CarryWeight") or 0)
				if target and isLit(beam, target, params, widen) then
					lit[thief] = litSince[thief] or now
					local distance = (target:GetPivot().Position - character:GetPivot().Position).Magnitude
					if exposed[thief] and (now - lit[thief] >= HOLD_TIME or distance <= CLOSE_RANGE) then
						detected:Fire(guard, thief)
					end
				end
			end
		end
	end
	litSince = lit
end

-- While held, the beam sits on the guard's root: arm animations differ per avatar and would throw off the aim.
function FlashlightService.Give(player: Player)
	local flashlight = ServerStorage.Flashlight:Clone()
	local beam = flashlight.Handle.Beam
	local loadout = BEAMS[player:GetAttribute("GuardLoadout")]
	beam.Light.Angle = loadout.Angle
	beam.Light.Range = loadout.Range
	flashlight.Equipped:Connect(function()
		beam.Parent = flashlight.Parent.HumanoidRootPart
	end)
	flashlight.Unequipped:Connect(function()
		beam.Parent = flashlight.Handle
	end)
	flashlight.Parent = player:WaitForChild("Backpack")
end

-- A character only turns left and right, so the guard's client reports how far up or down it is looking.
local function aimBeam(player: Player, pitch: unknown)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local beam = root and root:FindFirstChild("Beam") :: Attachment?
	if beam and typeof(pitch) == "number" and pitch == pitch then
		beam.CFrame = CFrame.new(beam.Position) * CFrame.Angles(math.clamp(pitch, -MAX_PITCH, MAX_PITCH), 0, 0)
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
	end)

	task.spawn(function()
		while true do
			task.wait(TICK)
			scan()
		end
	end)
end

return FlashlightService
