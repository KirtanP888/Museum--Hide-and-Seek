--!strict
-- Gift shop lobby: the map vote board, the loadout and role stations and the statues to practise poses at in Workspace.Lobby
-- (built by studio/build_lobby.luau).
-- Player attributes "GuardLoadout", "ThiefPerk" and "RolePreference" hold each player's choices. A Role Guarantee pass
-- holder also has "GuaranteeChoice" ("Guard", "Thief" or "Off"), sent with the remote "SetGuarantee" from the lobby shop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DEFAULT_MAP = "Standard"
local DEFAULT_LOADOUT = { GuardLoadout = "WideBeam", ThiefPerk = "SilentFootsteps", RolePreference = "Any" }
local LET_GO_DISTANCE = 1.5 -- studs walked before a practised pose lets go

local LobbyService = {}

local voteParts: { BasePart } = {}
local votes: { [Player]: string } = {}

local function addPrompt(part: BasePart, actionText: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = part:GetAttribute("Label") :: string
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	return prompt
end

local function countVotes(): { [string]: number }
	local counts = {}
	for _, part in voteParts do
		counts[part.Name] = 0
	end
	for _, map in votes do
		counts[map] += 1
	end
	return counts
end

local function showVotes()
	local counts = countVotes()
	for _, part in voteParts do
		local label = part:FindFirstChild("Votes", true) :: TextLabel
		label.Text = `{counts[part.Name]} {if counts[part.Name] == 1 then "vote" else "votes"}`
	end
end

local function setVotingEnabled(enabled: boolean)
	for _, part in voteParts do
		(part:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt).Enabled = enabled
	end
end

-- Holds a lobby player in a statue's pose (clients draw the "Pose" attribute) until they walk off or get a role.
local function practisePose(player: Player, pose: string)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (character and root) or player.Team then
		return
	end
	character:SetAttribute("Pose", pose)
	local start = root.Position
	while
		character:GetAttribute("Pose") == pose
		and not player.Team
		and root.Parent
		and (root.Position - start).Magnitude < LET_GO_DISTANCE
	do
		task.wait(0.1)
	end
	if character:GetAttribute("Pose") == pose then
		character:SetAttribute("Pose", nil)
	end
end

function LobbyService.OpenVoting()
	table.clear(votes)
	showVotes()
	setVotingEnabled(true)
end

-- Returns the map with the most votes. Ties are broken at random; with no votes it's the default map.
function LobbyService.CloseVoting(): string
	setVotingEnabled(false)
	local most = 0
	local leaders = { DEFAULT_MAP }
	for map, count in countVotes() do
		if count > most then
			most = count
			leaders = { map }
		elseif count == most and count > 0 then
			table.insert(leaders, map)
		end
	end
	return leaders[math.random(#leaders)]
end

function LobbyService.Start()
	local lobby = workspace:FindFirstChild("Lobby")
	assert(lobby, "Workspace.Lobby is missing: run studio/build_lobby.luau in Studio first")

	for _, part in lobby.MapVotes:GetChildren() do
		table.insert(voteParts, part)
		addPrompt(part, "Vote").Triggered:Connect(function(player)
			votes[player] = part.Name
			showVotes()
		end)
	end
	setVotingEnabled(false)

	local practice = lobby:FindFirstChild("PracticePoses") -- missing until the lobby is rebuilt
	for _, part in if practice then practice:GetChildren() else {} do
		addPrompt(part, "Copy pose").Triggered:Connect(function(player)
			practisePose(player, part:GetAttribute("Pose") :: string)
		end)
	end

	for _, part in lobby.Loadouts:GetChildren() do
		addPrompt(part, "Choose").Triggered:Connect(function(player)
			player:SetAttribute(part:GetAttribute("Slot") :: string, part.Name)
		end)
	end

	(ReplicatedStorage.SetGuarantee :: RemoteEvent).OnServerEvent:Connect(function(player, choice: unknown)
		if
			(choice == "Guard" or choice == "Thief" or choice == "Off")
			and player:GetAttribute("HasRoleGuarantee")
			and not player.Team
		then
			player:SetAttribute("GuaranteeChoice", choice)
		end
	end)

	local function addPlayer(player: Player)
		for slot, choice in DEFAULT_LOADOUT do
			player:SetAttribute(slot, choice)
		end
	end
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		votes[player] = nil
		showVotes()
	end)
end

return LobbyService
