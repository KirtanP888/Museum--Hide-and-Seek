--!strict
-- The thieves' objective: steal loot from its stands and carry it out through an exit. A thief carries several pieces at
-- once, up to Loot.MAX_CARRY in weight. MuseumSetup places and tags the stands (attributes "Value" and "Weight") and exits.
-- Almost anything else in the museum can be grabbed too: every prop that is not a statue or a figure (a vase, a lantern, a
-- bench, a plant) and every portrait or landscape painting has a Grab prompt. What it is worth depends on what it is
-- (Loot.propValue), its weight on how big it is. Those go back where they were when the next round begins (RestoreProps).
-- What stands inside a glass case can be taken as one piece too; the case stays, and its glass does not block the prompt.
-- A caught thief's pieces fall where they were caught (tag "DroppedLoot" for the maps) and any thief can pick them up.
-- Player attributes: "Carrying" (names of the pieces a thief has, nil when none), "CarryWeight" and "CarryValue".
-- Workspace attribute "MoneyEscaped" adds up the value carried out.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Loot = require(ReplicatedStorage.Loot)
local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local SoundBank = require(ReplicatedStorage.SoundBank)
local ThiefController = require(ReplicatedStorage.ThiefController)
local RoundStats = require(ServerScriptService.RoundStats)

local TEAM_NAME = "Thieves"
local STEAL_TIME, ESCAPE_TIME = 1.5, 1
local QUICK_HANDS_HOLD_FACTOR = 0.25 -- Quick Hands grabs, steals and smuggles in a quarter of the time (as QuickHands.client)
local HOLD_SLACK = 0.3 -- seconds a hold may fall short of its time, for network delay
local GRAB_TIME = 2 -- seconds to grab an ordinary prop
local GRAB_MAX_SIZE = 7 -- studs; a prop longer than this is part of the building, not something to carry
local GRAB_MIN_SIZE = 0.4
local GRAB_WEIGHT_AT = { 1.5, 3, 5 } -- longest side up to each of these is weight 1, 2, 3; bigger is 4
local PAINTING_MAX_SIZE = 11 -- studs; portraits and landscapes can be cut down, the large canvases can't
local PAINTING_WEIGHT = 4
local PAINTING_REACH = 12 -- studs; pictures hang above head height
local ROLLED_SIZE = Vector3.new(2.4, 3, 0.2) -- a canvas on a thief's back
local CASE_VALUE, CASE_WEIGHT = 100, 1 -- the relic in a tall glass case
local TABLE_VALUE, TABLE_WEIGHT = 120, 2 -- everything laid out in a table case
local CASE_FIT = 0.9 -- a part wider than this share of the case is the case itself (its frame, glass or cloth)
local DROP_SPREAD, DROP_DEPTH = 1.5, 30 -- studs: between dropped pieces, and how far down the floor is looked for

type Artifact = {
	model: Model,
	home: CFrame,
	prompt: ProximityPrompt,
	value: number,
	weight: number,
	restore: (() -> ())?, -- puts an ordinary prop back where it stood; nil for the loot on a stand
	special: boolean?, -- the Midnight Crown, which has a map marker of its own
}

local ArtifactService = {}

local carried: { [Player]: { Artifact } } = {}
local taken: { Artifact } = {} -- props carried out of the museum this round
local roomCounted: { [string]: number } = {} -- money counted from each room this round (Loot.ROOM_SHARE)
local lying: { [Artifact]: ProximityPrompt } = {} -- left on the floor by caught thieves, each with its pick-up prompt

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
-- doesn't plaster over it. `prompt` is the one that was held: off means someone else got there first.
local function carry(player: Player, artifact: Artifact, prompt: ProximityPrompt): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if
		not (character and humanoid)
		or humanoid.Health <= 0
		or not prompt.Enabled
		or getWeight(player) + artifact.weight > Loot.MAX_CARRY
		or not (player.Team and player.Team.Name == TEAM_NAME)
		or character:GetAttribute("Pose")
	then
		return false
	end
	local load = carried[player] or {}
	carried[player] = load
	local stacked = 0 -- height of the pieces already on the thief's back
	for _, other in load do
		stacked += other.model:GetExtentsSize().Y
	end
	table.insert(load, artifact)
	prompt.Enabled = false
	publish(player)
	if player:GetAttribute("ThiefPerk") == "QuickHands" then
		ThiefController.Tell(player, "Snatched!")
	end

	local torso = (character:FindFirstChild("UpperTorso") or humanoid.RootPart) :: BasePart
	local at, size = artifact.model:GetBoundingBox()
	-- Guards nearby hear the case go. It is a sound only: no noise ping.
	local smash = SoundBank.CreateAt("GlassBreak", at.Position)
	smash:Play()
	Debris:AddItem(smash.Parent :: Instance, 5)
	-- The loot's pivots are in their middles. The stack starts at the small of the back and grows upwards.
	local y = -torso.Size.Y / 2 + stacked + size.Y / 2
	artifact.model:PivotTo(torso.CFrame * CFrame.new(0, y, (torso.Size.Z + size.Z) / 2))
	for _, part in artifact.model:GetChildren() do
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = torso, part :: BasePart
		weld.Parent = part
	end
	setLoose(artifact.model, true)
	return true
end

local function release(player: Player): { Artifact }
	local load = carried[player] or {}
	carried[player] = nil
	publish(player)
	return load
end

local function unstrap(model: Model)
	for _, weld in model:GetDescendants() do
		if weld:IsA("WeldConstraint") then
			weld:Destroy()
		end
	end
end

-- Takes away the pick-up prompt and map tag of a piece that no longer lies on the floor.
local function clearLying(artifact: Artifact)
	local prompt = lying[artifact]
	if not prompt then
		return
	end
	lying[artifact] = nil
	if prompt.Parent then
		CollectionService:RemoveTag(prompt.Parent, "DroppedLoot")
	end
	prompt:Destroy()
end

-- Puts everything the player carries back on its stands.
function ArtifactService.Drop(player: Player)
	for _, artifact in release(player) do
		if artifact.restore then
			artifact.restore()
		elseif artifact.model.Parent then
			unstrap(artifact.model)
			setLoose(artifact.model, false)
			artifact.model:PivotTo(artifact.home)
			artifact.prompt.Enabled = true
		end
	end
end

-- Puts every prop that was carried out of the museum, or left on the floor, back for the next round.
function ArtifactService.RestoreProps()
	for artifact in lying do
		clearLying(artifact)
		if artifact.restore then
			artifact.restore()
		end
	end
	for _, artifact in taken do
		if artifact.restore then
			artifact.restore()
		end
	end
	table.clear(taken)
end

local holdBegan: { [ProximityPrompt]: { [Player]: number } } = {}

-- The server checks the hold itself, because each client shortens its own prompt for Quick Hands. A hold the server never
-- saw begin is let through: it can't be told apart from a hold whose start message was lost.
local function heldLongEnough(prompt: ProximityPrompt, player: Player): boolean
	local began = (holdBegan[prompt] or {})[player]
	if not began then
		return true
	end
	holdBegan[prompt][player] = nil
	local factor = if player:GetAttribute("ThiefPerk") == "QuickHands" then QUICK_HANDS_HOLD_FACTOR else 1
	return os.clock() - began >= prompt.HoldDuration * factor - HOLD_SLACK
end

local function addPrompt(parent: Instance, name: string, action: string, object: string, hold: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = hold
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	local began = {}
	holdBegan[prompt] = began
	prompt.PromptButtonHoldBegan:Connect(function(player)
		began[player] = os.clock()
	end)
	prompt.Destroying:Connect(function()
		holdBegan[prompt] = nil
	end)
	return prompt
end

-- A caught thief's pieces fall where they were caught. Value and weight stay with them, and so does the place they go
-- back to when the next round begins.
function ArtifactService.DropAt(player: Player, position: Vector3)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local characters = {}
	for _, other in Players:GetPlayers() do
		table.insert(characters, other.Character)
	end
	params.FilterDescendantsInstances = characters
	for index, artifact in release(player) do
		local model = artifact.model
		local part = model:FindFirstChildWhichIsA("BasePart")
		if not part then
			continue
		end
		unstrap(model)
		for _, piece in model:GetDescendants() do
			if piece:IsA("BasePart") then
				piece.Anchored, piece.CanCollide, piece.CanQuery = true, false, false
			end
		end
		-- Several pieces lie around the spot, but never through a wall.
		local at = position
		local aside = CFrame.Angles(0, index * 2.4, 0).LookVector * DROP_SPREAD
		if index > 1 and not workspace:Raycast(position, aside, params) then
			at += aside
		end
		local floor = workspace:Raycast(at, Vector3.yAxis * -DROP_DEPTH, params)
		local ground = if floor then floor.Position.Y else at.Y - 3
		local box, size = model:GetBoundingBox()
		-- A grabbed prop's model has no PrimaryPart, so its pivot stayed behind: move by the difference.
		model:PivotTo(model:GetPivot() + (Vector3.new(at.X, ground + size.Y / 2, at.Z) - box.Position))
		local prompt = addPrompt(part, "StealPrompt", "Pick up", artifact.prompt.ObjectText, STEAL_TIME)
		lying[artifact] = prompt
		if not artifact.special then
			CollectionService:AddTag(part, "DroppedLoot")
		end
		prompt.Triggered:Connect(function(finder)
			if heldLongEnough(prompt, finder) and carry(finder, artifact, prompt) then
				clearLying(artifact)
			end
		end)
	end
end

-- The loot is the one model inside its stand.
local function addStand(stand: Instance)
	local model = stand:FindFirstChildOfClass("Model") :: Model
	local value, weight = stand:GetAttribute("Value") or 0, stand:GetAttribute("Weight") or 1
	local text = `{model.Name}  {Loot.money(value)}  weight {weight}`
	local prompt = addPrompt(stand, "StealPrompt", "Steal", text, STEAL_TIME)
	local artifact: Artifact =
		{ model = model, home = model:GetPivot(), prompt = prompt, value = value, weight = weight }
	if stand:GetAttribute("SpecialLoot") then
		artifact.special = true
		model.Destroying:Once(function()
			prompt.Enabled = false
			-- If a carried crown is lost, remove just its weight and value. Other loot stays on the thief.
			for player, load in carried do
				local index = table.find(load, artifact)
				if index then
					table.remove(load, index)
					publish(player)
					break
				end
			end
		end)
	end
	prompt.Triggered:Connect(function(player)
		if heldLongEnough(prompt, player) then
			carry(player, artifact, prompt)
		end
	end)
end

-- Grabbing a prop wraps it in a model so it can ride on the thief's back like loot. carriedSize shrinks it while it does.
local function addGrab(
	prop: BasePart,
	label: string,
	value: number,
	weight: number,
	carriedSize: Vector3?,
	extras: { BasePart }? -- more pieces taken with it
): ProximityPrompt
	local prompt = addPrompt(prop, "GrabPrompt", "Grab", `{label}  {Loot.money(value)}  weight {weight}`, GRAB_TIME)
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 8
	prompt.Triggered:Connect(function(player)
		if not heldLongEnough(prompt, player) or not prompt.Enabled then
			return
		end
		local parent = prop.Parent
		if not parent or getWeight(player) + weight > Loot.MAX_CARRY then
			return
		end
		local pieces = { prop }
		for _, extra in extras or {} do
			table.insert(pieces, extra)
		end
		local before = {}
		for i, piece in pieces do
			before[i] = {
				Parent = piece.Parent :: Instance,
				CFrame = piece.CFrame,
				Anchored = piece.Anchored,
				CanCollide = piece.CanCollide,
				CanQuery = piece.CanQuery,
				Massless = piece.Massless,
				Size = piece.Size,
			}
		end
		local model = Instance.new("Model")
		model.Name = label
		model.Parent = parent
		for _, piece in pieces do
			piece.Parent = model
		end
		if carriedSize then
			prop.Size = carriedSize
		end
		local artifact: Artifact
		artifact = {
			model = model,
			home = model:GetPivot(),
			prompt = prompt,
			value = value,
			weight = weight,
			restore = function()
				if prop.Parent ~= model and prop.Parent ~= nil then
					return
				end
				for i, piece in pieces do
					local old = before[i]
					for _, weld in piece:GetChildren() do
						if weld:IsA("WeldConstraint") then
							weld:Destroy()
						end
					end
					if not pcall(function()
						piece.Parent = old.Parent
					end) then
						for _, lost in pieces do -- the exhibit they stood in is gone
							lost:Destroy()
						end
						model:Destroy()
						return
					end
					piece.Size = old.Size
					piece.CFrame = old.CFrame
					piece.Anchored, piece.CanCollide = old.Anchored, old.CanCollide
					piece.CanQuery, piece.Massless = old.CanQuery, old.Massless
				end
				model:Destroy()
				prompt.Enabled = true
			end,
		}
		local load = carried[player]
		local had = if load then #load else 0
		carry(player, artifact, prompt)
		load = carried[player]
		if not load or #load == had then -- the grab was refused (not a thief, posing, too heavy): leave it as it was
			artifact.restore()
		end
	end)
	return prompt
end

-- An ordinary prop, priced by what it is (Loot.propValue) and weighed by how big it is.
local function addProp(prop: Instance)
	if not prop:IsA("BasePart") or ThiefController.IsFigure(prop) then
		return
	end
	local longest = math.max(prop.Size.X, prop.Size.Y, prop.Size.Z)
	if longest > GRAB_MAX_SIZE or longest < GRAB_MIN_SIZE or prop:FindFirstChild("GrabPrompt") then
		return
	end
	local weight = 4
	for index, limit in GRAB_WEIGHT_AT do
		if longest <= limit then
			weight = index
			break
		end
	end
	local piece = prop:GetAttribute("Piece") -- a room's furniture is all called "Main"; the piece says which
	local name = if typeof(piece) == "string" then piece elseif prop.Name == "Main" then "Decoration" else prop.Name
	addGrab(prop, Loot.propKind(name), Loot.propValue(name, weight), weight)
end

-- A glass case is built as parts grouped by material: the one tagged as a prop is its woodwork. What it shows are the
-- other parts within its footprint that are narrower than the case (not its frame, glass, cloth or cushion).
local function addCaseContents(base: Instance)
	if not base:IsA("BasePart") then
		return
	end
	local piece = base:GetAttribute("Piece")
	local kind = if typeof(piece) == "string" then string.match(piece, "^Case_(%a+)$") else nil
	local parent = base.Parent
	if not kind or not parent then
		return
	end
	local width = math.max(base.Size.X, base.Size.Z)
	local contents: { BasePart } = {}
	for _, part in parent:GetChildren() do
		if part == base or not part:IsA("BasePart") then
			continue
		end
		local at = base.CFrame:PointToObjectSpace(part.Position)
		local inside = math.abs(at.X) < base.Size.X / 2
			and math.abs(at.Z) < base.Size.Z / 2
			and math.abs(at.Y) < base.Size.Y / 2 + 1 -- nothing from the floor above or below
		local cushion = part.Material == Enum.Material.Fabric and math.abs(part.Size.X - 2) < 0.1 and part.Size.Y < 0.6
		local piecework = math.max(part.Size.X, part.Size.Z) < width * CASE_FIT
			and part.Material ~= Enum.Material.Glass
			and not cushion
		local gem = part.Material == Enum.Material.Glass
			and part.Transparency < 0.5 -- not the case's own panes
			and math.abs(at.X) < 1.5
			and math.abs(at.Z) < 1.5
		if inside and (piecework or gem) then
			table.insert(contents, part)
		end
	end
	table.sort(contents, function(a, b)
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	local first = table.remove(contents, 1)
	if not first then
		return
	end
	local isTable = kind == "Table"
	local prompt = addGrab(
		first,
		if isTable then "Coins and curios" else kind,
		if isTable then TABLE_VALUE else CASE_VALUE,
		if isTable then TABLE_WEIGHT else CASE_WEIGHT,
		nil,
		contents
	)
	prompt.ActionText = "Take from the case"
end

-- The smaller pictures on the walls can be taken too (Furnish names each canvas "Painting").
local function addPaintings()
	local museum = workspace:FindFirstChild("Museum")
	for _, part in if museum then museum:GetDescendants() else {} do
		if
			part:IsA("BasePart")
			and part.Name == "Painting"
			and math.max(part.Size.X, part.Size.Y) <= PAINTING_MAX_SIZE
		then
			local value = Loot.propValue("Painting", PAINTING_WEIGHT)
			local prompt = addGrab(part, "Painting", value, PAINTING_WEIGHT, ROLLED_SIZE)
			prompt.MaxActivationDistance = PAINTING_REACH
		end
	end
end

local function addExit(exit: Instance)
	local prompt = addPrompt(exit, "EscapePrompt", "Smuggle out", "Exit", ESCAPE_TIME)
	prompt.Triggered:Connect(function(player)
		if not heldLongEnough(prompt, player) then
			return
		end
		local value, count, lost, roomPicked = 0, 0, 0, ""
		local cap = Loot.roomCap(workspace:GetAttribute("MoneyNeeded") or math.huge)
		for _, artifact in release(player) do
			if not artifact.model:IsDescendantOf(workspace) then
				continue
			end
			if artifact.restore then -- an ordinary prop: out of the museum until the next round
				for _, weld in artifact.model:GetDescendants() do
					if weld:IsA("WeldConstraint") then
						weld:Destroy()
					end
				end
				artifact.model.Parent = nil
				table.insert(taken, artifact)
			else
				artifact.model:Destroy()
			end
			-- One room only counts up to a share of the quota (Loot.ROOM_SHARE), the crown aside
			local counted = artifact.value
			local room = MuseumPlan.RoomAt(artifact.home.Position)
			if room and not artifact.special then
				counted = Loot.countedFromRoom(roomCounted[room.Id] or 0, artifact.value, cap)
				roomCounted[room.Id] = (roomCounted[room.Id] or 0) + counted
				if counted < artifact.value then
					lost = artifact.value - counted
					roomPicked = room.Title
				end
			end
			value += counted
			count += 1
		end
		if lost > 0 then
			ThiefController.Tell(player, `The {roomPicked} is picked clean: it only counts up to {Loot.money(cap)}`)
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
	workspace:GetAttributeChangedSignal("MoneyEscaped"):Connect(function()
		if workspace:GetAttribute("MoneyEscaped") == 0 then -- a new round's loot was placed
			table.clear(roomCounted)
		end
	end)
	forEachTagged("ArtifactStand", addStand)
	forEachTagged("ThiefExit", addExit)
	forEachTagged("BlendProp", addProp)
	forEachTagged("BlendProp", addCaseContents)
	addPaintings()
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
