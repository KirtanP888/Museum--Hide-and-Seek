--!strict
-- The thieves' objective: steal loot from its stands and carry it out through an exit. A thief carries several pieces at
-- once, up to Loot.MAX_CARRY in weight. MuseumSetup places and tags the stands (attributes "Value" and "Weight") and exits.
-- Player attributes: "Carrying" (names of the pieces a thief has, nil when none), "CarryWeight" and "CarryValue".
-- Workspace attribute "MoneyEscaped" adds up the value carried out.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Loot = require(ReplicatedStorage.Loot)
local RoundStats = require(ServerScriptService.RoundStats)

local TEAM_NAME = "Thieves"
local STEAL_TIME, ESCAPE_TIME = 1.5, 1

type Artifact = { model: Model, home: CFrame, prompt: ProximityPrompt, value: number, weight: number }

local ArtifactService = {}

local carried: { [Player]: { Artifact } } = {}

-- Keeps the player's attributes in step with what is on their back.
local function publish(player: Player)
	local load = carried[player] or {}
	local names, weight, value = {}, 0, 0
	for _, artifact in load do
		table.insert(names, artifact.model.Name)
		weight += artifact.weight
		value += artifact.value
	end
	player:SetAttribute("Carrying", if #names > 0 then table.concat(names, ", ") else nil)
	player:SetAttribute("CarryWeight", if weight > 0 then weight else nil)
	player:SetAttribute("CarryValue", if value > 0 then value else nil)
end

local function getWeight(player: Player): number
	return player:GetAttribute("CarryWeight") or 0
end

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

-- Straps the piece to the thief's back, on top of what is already there. It stays outside the character, so posing
-- doesn't plaster over it.
local function carry(player: Player, artifact: Artifact)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if
		not (character and humanoid)
		or humanoid.Health <= 0
		or not artifact.prompt.Enabled -- someone else got there first
		or getWeight(player) + artifact.weight > Loot.MAX_CARRY
		or not (player.Team and player.Team.Name == TEAM_NAME)
		or character:GetAttribute("Pose")
	then
		return
	end
	local load = carried[player] or {}
	carried[player] = load
	local stacked = 0 -- height of the pieces already on the thief's back
	for _, other in load do
		stacked += other.model:GetExtentsSize().Y
	end
	table.insert(load, artifact)
	artifact.prompt.Enabled = false
	publish(player)

	local torso = (character:FindFirstChild("UpperTorso") or humanoid.RootPart) :: BasePart
	local _, size = artifact.model:GetBoundingBox()
	-- The loot's pivots are in their middles. The stack starts at the small of the back and grows upwards.
	local y = -torso.Size.Y / 2 + stacked + size.Y / 2
	artifact.model:PivotTo(torso.CFrame * CFrame.new(0, y, (torso.Size.Z + size.Z) / 2))
	for _, part in artifact.model:GetChildren() do
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = torso, part :: BasePart
		weld.Parent = part
	end
	setLoose(artifact.model, true)
end

local function release(player: Player): { Artifact }
	local load = carried[player] or {}
	carried[player] = nil
	publish(player)
	return load
end

-- Puts everything the player carries back on its stands.
function ArtifactService.Drop(player: Player)
	for _, artifact in release(player) do
		if artifact.model.Parent then
			for _, weld in artifact.model:GetDescendants() do
				if weld:IsA("WeldConstraint") then
					weld:Destroy()
				end
			end
			setLoose(artifact.model, false)
			artifact.model:PivotTo(artifact.home)
			artifact.prompt.Enabled = true
		end
	end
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

-- The loot is the one model inside its stand.
local function addStand(stand: Instance)
	local model = stand:FindFirstChildOfClass("Model") :: Model
	local value, weight = stand:GetAttribute("Value") or 0, stand:GetAttribute("Weight") or 1
	local text = `{model.Name}  {Loot.money(value)}  weight {weight}`
	local prompt = addPrompt(stand, "StealPrompt", "Steal", text, STEAL_TIME)
	local artifact = { model = model, home = model:GetPivot(), prompt = prompt, value = value, weight = weight }
	prompt.Triggered:Connect(function(player)
		carry(player, artifact)
	end)
end

local function addExit(exit: Instance)
	addPrompt(exit, "EscapePrompt", "Smuggle out", "Exit", ESCAPE_TIME).Triggered:Connect(function(player)
		local value, count = 0, 0
		for _, artifact in release(player) do
			artifact.model:Destroy()
			value += artifact.value
			count += 1
		end
		if count > 0 then
			RoundStats.Add(player, "ArtifactsExtracted", count)
		end
		if value > 0 then
			workspace:SetAttribute("MoneyEscaped", (workspace:GetAttribute("MoneyEscaped") or 0) + value)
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
		for player, load in carried do
			for _, artifact in load do
				if not artifact.model.Parent then
					release(player)
					break
				end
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
