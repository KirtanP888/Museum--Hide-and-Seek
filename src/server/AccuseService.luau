--!strict
-- A guard can accuse the figure in front of them: a statue or exhibit figure, or a blended-in thief. A thief is caught;
-- a real exhibit costs the guard their flashlight for a moment. The guard's client is told nothing until then.
-- Remote "Accuse": the client fires it with nothing; the server answers with a line of text.
-- Player attribute "Accusations" is how many a guard has left this round.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Teams = game:GetService("Teams")

local DecoyService = require(ServerScriptService.DecoyService)
local FlashlightService = require(ServerScriptService.FlashlightService)
local SmokeService = require(ServerScriptService.SmokeService)
local RoundRules = require(ReplicatedStorage.RoundRules)
local ThiefController = require(ReplicatedStorage.ThiefController)

local CONFIG = { -- the guard's help card (HelpClient) says these numbers too
	PerRound = 3,
	DazzleSeconds = 4, -- without a flashlight after a wrong guess
	Range = 12, -- studs from the guard to the figure
	Angle = 35, -- degrees either side of where the guard faces
	Height = 7, -- studs above or below the guard that still count
	Cooldown = 1,
}

local caught = Instance.new("BindableEvent")
local ready: { [Player]: number } = {} -- when each guard may accuse again

local AccuseService = {}
AccuseService.Caught = caught.Event -- (guard: Player, thief: Player)

-- The nearest figure the guard is facing with nothing in the way. `thief` is nil for a real exhibit and for a decoy,
-- which is also returned.
local function findFigure(character: Model, root: BasePart): (boolean, Player?, Instance?)
	local look = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local params = RaycastParams.new()
	params.CollisionGroup = "Sight"

	local best, bestThief: Player?, bestDecoy: Instance? = CONFIG.Range, nil, nil
	local found = false
	local function consider(position: Vector3, width: number, thief: Player?, ignore: Instance?, decoy: Instance?)
		local offset = position - root.Position
		local flat = offset * Vector3.new(1, 0, 1)
		-- A wide figure's middle can be well inside it, so its width counts towards the reach
		local distance = flat.Magnitude - width / 2
		if distance > best or math.abs(offset.Y) > CONFIG.Height then
			return
		end
		if flat.Magnitude > 0.1 and math.deg(look:Angle(flat)) > CONFIG.Angle then
			return
		end
		params.FilterDescendantsInstances = if ignore then { character, ignore } else { character }
		local hit = workspace:Raycast(root.Position, offset, params)
		if hit and ((hit.Position - position) * Vector3.new(1, 0, 1)).Magnitude > width / 2 + 1.5 then
			return -- something else is in the way
		end
		best, bestThief, bestDecoy, found = distance, thief, decoy, true
	end

	for _, prop in CollectionService:GetTagged("BlendProp") do
		if
			prop:IsA("BasePart")
			and prop:IsDescendantOf(workspace)
			and not prop:GetAttribute("TakenOver")
			and ThiefController.IsFigure(prop)
		then
			consider(prop.Position, math.min(prop.Size.X, prop.Size.Z), nil, nil)
		end
	end
	for _, thief in ThiefController.GetBlended() do
		local body = thief.Character
		local part = body and body:FindFirstChild("HumanoidRootPart") :: BasePart?
		if body and part then
			consider(part.Position, 2, thief, body)
		end
	end
	for _, decoy in CollectionService:GetTagged(DecoyService.TAG) do
		local part = decoy:FindFirstChild("HumanoidRootPart")
		if part and part:IsA("BasePart") then
			consider(part.Position, 2, nil, decoy, decoy)
		end
	end
	return found, bestThief, bestDecoy
end

local function accuse(guard: Player): string?
	local left = guard:GetAttribute("Accusations")
	local character = guard.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		workspace:GetAttribute("RoundState") ~= "InGame"
		or RoundRules.GuardsHeld(workspace:GetAttribute("GuardsHeldUntil"), workspace:GetServerTimeNow())
		or guard.Team ~= Teams.Guards
		or not (character and root)
		or typeof(left) ~= "number"
		or os.clock() < (ready[guard] or 0)
	then
		return nil
	end
	if left <= 0 then
		return "No accusations left this round"
	end
	if SmokeService.covers(root.Position) then
		return "You can't see anything in the smoke"
	end
	ready[guard] = os.clock() + CONFIG.Cooldown -- a miss waits too: the search is the costly part
	local found, thief, decoy = findFigure(character, root)
	if not found then
		return "Nothing to accuse here. Face a figure up close"
	end
	guard:SetAttribute("Accusations", left - 1)
	if thief then
		caught:Fire(guard, thief)
		return nil -- the shared elimination path sends CatchNotice once
	end
	ready[guard] = os.clock() + CONFIG.DazzleSeconds
	FlashlightService.Dazzle(guard, CONFIG.DazzleSeconds)
	if decoy then
		DecoyService.Break(decoy)
		return `That was a decoy. Flashlight out for {CONFIG.DazzleSeconds} s`
	end
	return `That was a real exhibit. Flashlight out for {CONFIG.DazzleSeconds} s`
end

function AccuseService.Start()
	local remote = ReplicatedStorage.Accuse :: RemoteEvent
	remote.OnServerEvent:Connect(function(player)
		local answer = accuse(player)
		if answer then
			remote:FireClient(player, answer)
		end
	end)
	workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
		local inGame = workspace:GetAttribute("RoundState") == "InGame"
		table.clear(ready)
		for _, player in game:GetService("Players"):GetPlayers() do
			player:SetAttribute("Accusations", if inGame and player.Team == Teams.Guards then CONFIG.PerRound else nil)
		end
	end)
end

return AccuseService
