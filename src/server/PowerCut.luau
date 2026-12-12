--!strict
-- Thieves can cut the lights in a wing for a while. A fuse box hangs on a wall in a few wings (FUSE_BOXES) and carries
-- a "Cut the lights" prompt. The server alone decides whether a cut works: every museum lamp inside that room is
-- switched off, and back on after DURATION or when the round leaves InGame. A lamp it has switched off has the attribute
-- "PowerCut", so nothing else turns it back on. The guard's flashlight is not a museum lamp, so it still works.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local SoundBank = require(ReplicatedStorage.SoundBank)

local TEAM_NAME = "Thieves"
local HOLD_TIME = 2.5 -- seconds the thief holds the prompt
local DURATION = 15 -- seconds the wing stays dark
local COOLDOWN = 45 -- seconds from a cut until the same box can be tripped again

-- At: a point in the room (museum x and z) in front of the wall the box hangs on; Wall: the way to that wall.
local FUSE_BOXES = {
	{ Room = "Giants", At = Vector3.new(130, 0, 32), Wall = Vector3.zAxis },
	{ Room = "Court", At = Vector3.new(-150, 0, 32), Wall = Vector3.zAxis },
	{ Room = "Discovery", At = Vector3.new(-40, 0, -138), Wall = -Vector3.zAxis },
}

local LED_ON = Color3.fromRGB(80, 255, 110)
local LED_OFF = Color3.fromRGB(40, 20, 20)

local PowerCut = {}

type Box = { room: MuseumPlan.Room, led: BasePart, prompt: ProximityPrompt, dark: { Light }, cut: number }

local boxes: { Box } = {}

local function lampsIn(room: MuseumPlan.Room): { Light }
	local found = {}
	local floor = room.Storey * MuseumPlan.Storey
	local height = MuseumPlan.Storey * (if room.Tall then 2 else 1)
	local museum = workspace:FindFirstChild("Museum")
	for _, light in if museum then museum:GetDescendants() else {} do
		local parent = light.Parent
		if not (light:IsA("Light") and parent) then
			continue
		end
		local position = if parent:IsA("BasePart")
			then parent.Position
			elseif parent:IsA("Attachment") then parent.WorldPosition
			else nil
		if not position then
			continue
		end
		local at = MuseumPlan.Origin:PointToObjectSpace(position)
		if
			at.X >= room.X0
			and at.X <= room.X1
			and at.Z >= room.Z0
			and at.Z <= room.Z1
			and at.Y >= floor - 1
			and at.Y < floor + height
		then
			table.insert(found, light)
		end
	end
	return found
end

local function restore(box: Box)
	for _, light in box.dark do
		light:SetAttribute("PowerCut", nil)
		light.Enabled = true
	end
	table.clear(box.dark)
	box.cut += 1 -- a timer still waiting belongs to an old cut
end

local function reset(box: Box)
	restore(box)
	box.led.Color = LED_ON
	box.prompt.Enabled = true
end

local function cut(player: Player, box: Box)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if
		not (character and humanoid)
		or humanoid.Health <= 0
		or workspace:GetAttribute("RoundState") ~= "InGame"
		or not (player.Team and player.Team.Name == TEAM_NAME)
		or character:GetAttribute("Pose")
		or not box.prompt.Enabled
	then
		return
	end
	box.prompt.Enabled = false
	box.led.Color = LED_OFF
	for _, light in lampsIn(box.room) do
		if light.Enabled then
			light:SetAttribute("PowerCut", true)
			light.Enabled = false
			table.insert(box.dark, light)
		end
	end
	SoundBank.PlayOnce("FuseTrip", box.led)

	box.cut += 1
	local this = box.cut
	task.delay(DURATION, function()
		if box.cut ~= this then
			return
		end
		restore(box)
		local recharging = box.cut
		task.delay(COOLDOWN - DURATION, function()
			if box.cut == recharging then
				reset(box)
			end
		end)
	end)
end

local function part(name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Size = size
	made.CFrame = cframe
	made.Color = color
	made.Material = material
	made.Anchored = true
	made.CanCollide = false
	made.CanQuery = false
	made.CastShadow = false
	return made
end

local function addBox(spec: { Room: string, At: Vector3, Wall: Vector3 }, museum: Instance)
	local room = MuseumPlan.GetRoom(spec.Room)
	if not room then
		return
	end
	local from = MuseumPlan.Origin:PointToWorldSpace(spec.At + Vector3.yAxis * (room.Storey * MuseumPlan.Storey + 4))
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { museum }
	local hit = workspace:Raycast(from, spec.Wall * 30, params)
	if not hit then
		warn(`PowerCut: no wall for the fuse box in {spec.Room}`)
		return
	end
	local at = hit.Position - spec.Wall * 0.35
	local facing = CFrame.lookAt(at, at - spec.Wall) -- its front looks back into the room

	local body = part("FuseBox", Vector3.new(2.4, 3, 0.7), facing, Color3.fromRGB(70, 74, 80), Enum.Material.Metal)
	local led = part("Led", Vector3.new(0.5, 0.5, 0.2), facing * CFrame.new(0, 0.9, -0.4), LED_ON, Enum.Material.Neon)
	led.Parent = body

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CutPrompt"
	prompt.ActionText = "Cut the lights"
	prompt.ObjectText = "Fuse box"
	prompt.HoldDuration = HOLD_TIME
	prompt.RequiresLineOfSight = false
	prompt.Parent = body

	local box: Box = { room = room, led = led, prompt = prompt, dark = {}, cut = 0 }
	table.insert(boxes, box)
	prompt.Triggered:Connect(function(player)
		cut(player, box)
	end)
	body.Parent = workspace
end

function PowerCut.Start()
	local museum = workspace:WaitForChild("Museum")
	for _, spec in FUSE_BOXES do
		addBox(spec, museum)
	end
	workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
		if workspace:GetAttribute("RoundState") ~= "InGame" then
			for _, box in boxes do
				reset(box)
			end
		end
	end)
end

return PowerCut
