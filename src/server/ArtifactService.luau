--!strict
-- The thieves' objective: steal artifacts from their stands and carry them out through an exit, one at a time.
-- MapGenerator places and tags the stands and exits. Player attribute "Carrying" names the artifact a thief has;
-- workspace attribute "ArtifactsStolen" counts the ones carried out.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local TEAM_NAME = "Thieves"
local STEAL_TIME, ESCAPE_TIME = 1.5, 1

type Artifact = { model: Model, home: CFrame, prompt: ProximityPrompt }

local ArtifactService = {}

local carried: { [Player]: Artifact } = {}

local function setLoose(model: Model, loose: boolean)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = not loose
			part.CanCollide = not loose
			part.CanQuery = not loose -- so the flashlight still reaches the thief behind it
			part.Massless = loose
		end
	end
end

-- Straps the artifact to the thief's back. It stays outside the character, so posing doesn't plaster over it.
local function carry(player: Player, artifact: Artifact)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if
		not (character and humanoid)
		or humanoid.Health <= 0
		or carried[player]
		or not (player.Team and player.Team.Name == TEAM_NAME)
		or character:GetAttribute("Pose")
	then
		return
	end
	carried[player] = artifact
	artifact.prompt.Enabled = false
	player:SetAttribute("Carrying", artifact.model.Name)

	local torso = (character:FindFirstChild("UpperTorso") or humanoid.RootPart) :: BasePart
	local _, size = artifact.model:GetBoundingBox()
	-- The artifacts' pivots are in their middles.
	artifact.model:PivotTo(torso.CFrame * CFrame.new(0, 0, (torso.Size.Z + size.Z) / 2))
	for _, part in artifact.model:GetChildren() do
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = torso, part :: BasePart
		weld.Parent = part
	end
	setLoose(artifact.model, true)
end

local function release(player: Player): Artifact?
	local artifact = carried[player]
	carried[player] = nil
	player:SetAttribute("Carrying", nil)
	return artifact
end

-- Puts what the player carries back on its stand.
function ArtifactService.Drop(player: Player)
	local artifact = release(player)
	if not artifact or not artifact.model.Parent then
		return
	end
	for _, weld in artifact.model:GetDescendants() do
		if weld:IsA("WeldConstraint") then
			weld:Destroy()
		end
	end
	setLoose(artifact.model, false)
	artifact.model:PivotTo(artifact.home)
	artifact.prompt.Enabled = true
end

local function addPrompt(parent: Instance, name: string, action: string, object: string, hold: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = hold
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	return prompt
end

-- The artifact is the one model inside its stand.
local function addStand(stand: Instance)
	local model = stand:FindFirstChildOfClass("Model") :: Model
	local prompt = addPrompt(stand, "StealPrompt", "Steal", model.Name, STEAL_TIME)
	local artifact = { model = model, home = model:GetPivot(), prompt = prompt }
	prompt.Triggered:Connect(function(player)
		carry(player, artifact)
	end)
end

local function addExit(exit: Instance)
	addPrompt(exit, "EscapePrompt", "Smuggle out", "Exit", ESCAPE_TIME).Triggered:Connect(function(player)
		local artifact = release(player)
		if artifact then
			artifact.model:Destroy()
			workspace:SetAttribute("ArtifactsStolen", workspace:GetAttribute("ArtifactsStolen") + 1)
		end
	end)
end

local function forEachTagged(tag: string, callback: (Instance) -> ())
	CollectionService:GetInstanceAddedSignal(tag):Connect(callback)
	for _, instance in CollectionService:GetTagged(tag) do
		callback(instance)
	end
end

function ArtifactService.Start()
	forEachTagged("ArtifactStand", addStand)
	forEachTagged("ThiefExit", addExit)
	-- A new map takes the old artifacts with it, along with any still on a thief's back.
	CollectionService:GetInstanceRemovedSignal("ArtifactStand"):Connect(function()
		for player, artifact in carried do
			if not artifact.model.Parent then
				release(player)
			end
		end
	end)

	local function addPlayer(player: Player)
		local function addCharacter(character: Model)
			local humanoid = character:WaitForChild("Humanoid") :: Humanoid
			humanoid.Died:Connect(function()
				ArtifactService.Drop(player)
			end)
		end
		player.CharacterAdded:Connect(addCharacter)
		player.CharacterRemoving:Connect(function()
			ArtifactService.Drop(player)
		end)
		if player.Character then
			addCharacter(player.Character)
		end
	end
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(addPlayer, player)
	end
	Players.PlayerRemoving:Connect(ArtifactService.Drop)
end

return ArtifactService
