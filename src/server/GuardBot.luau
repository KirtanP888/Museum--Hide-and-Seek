--!strict
-- A practice guard for a round with no human guard (a lone player). It patrols the museum's rooms on both floors, walks
-- to noises, and goes after a thief its flashlight gives away. It catches with the same rules as a player's flashlight
-- (FlashlightService), and it is never told where a blended-in thief is.

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local ThiefController = require(ReplicatedStorage.ThiefController)
local FlashlightService = require(ServerScriptService.FlashlightService)

local CONFIG = {
	Name = "Practice Guard",
	HeadStart = 10, -- seconds it stands still when the round starts
	PatrolSpeed = 11, -- a thief walks at 16 and sprints faster still, so it can be lost
	ChaseSpeed = 17,
	BeamAngle = 70, -- degrees across
	BeamRange = 26, -- studs
	LookSeconds = 3, -- spent sweeping the beam round at the end of a walk
	LookTurn = math.rad(110), -- how far to each side
	GiveUp = 5, -- seconds after it last saw a thief before it goes back to patrolling
	Uniform = Color3.fromRGB(35, 52, 92),
	Skin = Color3.fromRGB(204, 142, 105),
}
local TICK = 0.1
local ARRIVED = 3 -- studs from a waypoint, across the floor, that count as reaching it
local ARRIVED_HEIGHT = 5 -- and in height, so a waypoint on the floor below (or above) is not reached from here
local ANIMATIONS = { Idle = "rbxassetid://507766388", Walk = "rbxassetid://507777826" } -- Roblox's own R15 defaults

local GuardBot = {}

-- The guard's figure, standing at `at` but not yet in the world, or nil if it could not be made. Yields.
function GuardBot.Create(at: CFrame): Model?
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = CONFIG.Skin
	for _, part in { "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" } do
		(description :: any)[part] = CONFIG.Uniform
	end
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	end)
	if not ok then
		warn(`No practice guard this round: {model}`)
		return nil
	end
	model.Name = CONFIG.Name
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayName = CONFIG.Name
	humanoid.BreakJointsOnDeath = false
	model:PivotTo(at + Vector3.yAxis * 3)
	return model
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- A point on the floor somewhere in a room, clear of its walls.
local function roomPoint(room: MuseumPlan.Room, rng: Random): Vector3
	local margin = 8
	local x = rng:NextNumber(room.X0 + margin, room.X1 - margin)
	local z = rng:NextNumber(room.Z0 + margin, room.Z1 - margin)
	return MuseumPlan.Origin:PointToWorldSpace(Vector3.new(x, room.Storey * MuseumPlan.Storey + 2, z))
end

-- Puts the guard in the world and runs it until the returned function is called, which also removes it.
function GuardBot.Run(model: Model): () -> ()
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local rng = Random.new()

	local seen: { thief: Player, at: Vector3, time: number }?
	local noise: Vector3?

	model.Parent = workspace
	root:SetNetworkOwner(nil)

	local beam = FlashlightService.AddBot(model, CONFIG.BeamAngle, CONFIG.BeamRange, function(thief)
		local character = thief.Character
		if character then
			seen = { thief = thief, at = character:GetPivot().Position, time = os.clock() }
		end
	end)
	local noiseHeard = ThiefController.Noise:Connect(function(position)
		noise = position
	end)

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local tracks = {}
	for name, id in ANIMATIONS do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		tracks[name] = animator:LoadAnimation(animation)
	end
	tracks.Idle:Play()
	humanoid.Running:Connect(function(speed)
		if speed > 0.5 then
			if not tracks.Walk.IsPlaying then
				tracks.Walk:Play()
			end
			tracks.Walk:AdjustSpeed(speed / 12)
		else
			tracks.Walk:Stop()
		end
	end)

	-- Tilts the beam at a height, as a human guard does with their camera; level when there is nothing to look at.
	local function aim(target: Vector3?)
		local pitch = 0
		if target then
			local offset = target - beam.WorldPosition
			pitch = math.clamp(math.atan2(offset.Y, flat(offset).Magnitude), -1, 1)
		end
		beam.CFrame = CFrame.new(beam.Position) * CFrame.Angles(pitch, 0, 0)
	end

	local function seeing(): boolean
		return seen ~= nil and os.clock() - seen.time < CONFIG.GiveUp
	end

	-- Sets the speed, which the last-minute Sweep raises as it does for player guards.
	local function setSpeed(speed: number)
		humanoid.WalkSpeed = speed * (model:GetAttribute("SpeedMultiplier") or 1)
	end

	-- Whether the guard is at a point on the floor.
	local function at(point: Vector3): boolean
		local feet = root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight
		return flat(point - root.Position).Magnitude <= ARRIVED and math.abs(point.Y - feet) <= ARRIVED_HEIGHT
	end

	-- Walks one path to `goal`. Stops early if `interrupted` says so; false if there is no path or the guard is stuck.
	local function walkTo(goal: Vector3, speed: number, interrupted: () -> boolean): boolean
		local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(function()
			path:ComputeAsync(root.Position - Vector3.yAxis * 2, goal)
		end)
		if not ok or path.Status ~= Enum.PathStatus.Success then
			return false
		end
		for _, waypoint in path:GetWaypoints() do
			setSpeed(speed)
			if waypoint.Action == Enum.PathWaypointAction.Jump then
				humanoid.Jump = true
			end
			humanoid:MoveTo(waypoint.Position)
			local from, since = root.Position, os.clock()
			while not at(waypoint.Position) do
				task.wait(TICK)
				if interrupted() or not model.Parent then
					return true
				end
				if (root.Position - from).Magnitude > 1 then
					from, since = root.Position, os.clock()
				elseif os.clock() - since > 2.5 then
					return false
				elseif os.clock() - since > 1 then
					humanoid.Jump = true
					humanoid:MoveTo(waypoint.Position)
				end
			end
		end
		return true
	end

	-- Stands and sweeps the beam from side to side.
	local function lookAround(interrupted: () -> boolean)
		humanoid:MoveTo(root.Position)
		local facing = root.CFrame.Rotation
		local started = os.clock()
		while os.clock() - started < CONFIG.LookSeconds and not interrupted() and model.Parent do
			local turn = math.sin((os.clock() - started) / CONFIG.LookSeconds * 2 * math.pi) * CONFIG.LookTurn
			root.CFrame = CFrame.new(root.Position) * facing * CFrame.Angles(0, turn, 0)
			task.wait(TICK)
		end
	end

	-- Goes after the thief it saw: straight at them while the beam has them, then to where it lost them.
	local function chase()
		local last = seen :: { thief: Player, at: Vector3, time: number }
		if os.clock() - last.time < 3 * TICK then
			setSpeed(CONFIG.ChaseSpeed)
			humanoid:MoveTo(last.at)
			local towards = flat(last.at - root.Position)
			if towards.Magnitude > 1 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + towards)
			end
			aim(last.at)
			task.wait(TICK)
		else
			aim(nil)
			local function seenAgain(): boolean
				return seen ~= last
			end
			walkTo(last.at, CONFIG.ChaseSpeed, seenAgain)
			if not seenAgain() then
				lookAround(seenAgain)
			end
			if not seenAgain() then
				seen = nil
			end
		end
	end

	local thread = task.spawn(function()
		task.wait(CONFIG.HeadStart)
		noise = nil
		local stuck = 0
		while model.Parent do
			if seeing() then
				chase()
				continue
			end
			aim(nil)
			local heard = noise
			noise = nil
			local function distracted(): boolean
				return seeing() or noise ~= nil
			end
			local room = MuseumPlan.Rooms[rng:NextInteger(1, #MuseumPlan.Rooms)]
			local goal = heard or roomPoint(room, rng)
			if walkTo(goal, if heard then CONFIG.ChaseSpeed else CONFIG.PatrolSpeed, distracted) then
				stuck = 0
				if not distracted() then
					lookAround(distracted)
				end
			else
				stuck += 1
				humanoid.Jump = true
				-- Some corner it can't walk out of: put it back on its round, but never next to a thief
				if stuck >= 6 then
					local point = roomPoint(room, rng) + Vector3.yAxis * 2
					local clear = true
					for _, player in Players:GetPlayers() do
						local character = player.Character
						if character and (character:GetPivot().Position - point).Magnitude < 60 then
							clear = false
						end
					end
					if clear then
						model:PivotTo(CFrame.new(point))
						stuck = 0
					end
				end
				task.wait(TICK)
			end
		end
	end)

	return function()
		task.cancel(thread)
		noiseHeard:Disconnect()
		model:Destroy()
	end
end

return GuardBot
