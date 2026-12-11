--!strict
-- The match loop: Intermission -> RoleSelection -> InGame -> PostGame, then again.
-- Workspace attributes "RoundState", "RoundEndsAt" (server time the state ends; nil while waiting for players),
-- "RoundMap" and "RoundResult" replicate it. Roles are teams; players in the lobby have none. Neither do caught thieves,
-- who have the player attribute "Spectating" until the round ends.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Teams = game:GetService("Teams")
local TextChatService = game:GetService("TextChatService")

local BreachLayout = require(ReplicatedStorage.BreachLayout)
local BreachService = require(ServerScriptService.BreachService)
local FlashlightService = require(ServerScriptService.FlashlightService)
local LobbyService = require(ServerScriptService.LobbyService)
local MuseumSetup = require(ServerScriptService.MuseumSetup)
local TensionEvents = require(ServerScriptService.TensionEvents)

export type State = "Intermission" | "RoleSelection" | "InGame" | "PostGame"

local MIN_PLAYERS = 2
local DURATION: { [State]: number } = {
	Intermission = 30,
	RoleSelection = 8 + BreachLayout.INTRO_TIME, -- then the breach's cutscene
	InGame = 300,
	PostGame = 8,
}
local ARTIFACTS_TO_WIN = 3
local CHECK_INTERVAL = 0.25

local Guards, Thieves = Teams.Guards, Teams.Thieves

local RoundManager = {}

local function setState(state: State): number
	local endsAt = workspace:GetServerTimeNow() + DURATION[state]
	workspace:SetAttribute("RoundState", state)
	workspace:SetAttribute("RoundEndsAt", endsAt)
	return endsAt
end

local function waitUntil(time: number)
	task.wait(time - workspace:GetServerTimeNow())
end

-- Waits out an intermission that always has enough players in it, and returns the map they voted for.
local function runIntermission(): string
	LobbyService.OpenVoting()
	local endsAt = setState("Intermission")
	while workspace:GetServerTimeNow() < endsAt do
		if #Players:GetPlayers() < MIN_PLAYERS then
			workspace:SetAttribute("RoundEndsAt", nil)
			repeat
				task.wait(CHECK_INTERVAL)
			until #Players:GetPlayers() >= MIN_PLAYERS
			endsAt = setState("Intermission")
		end
		task.wait(CHECK_INTERVAL)
	end
	return LobbyService.CloseVoting()
end

local function assignRoles(): Player
	local players = Players:GetPlayers()
	local guard = players[math.random(#players)]
	for _, player in players do
		player.Team = if player == guard then Guards else Thieves
	end
	return guard
end

-- Gives everyone an invisible spawn: a random one of the museum's places for the guard, and the breach for the thieves.
local function assignSpawns(round: MuseumSetup.Round, guard: Player)
	local places = round.Spawns

	local function assign(player: Player, place: CFrame)
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "MuseumSpawn"
		spawn.Size = Vector3.new(4, 1, 4)
		spawn.CFrame = place + Vector3.yAxis * spawn.Size.Y / 2
		spawn.Transparency = 1
		spawn.Anchored = true
		spawn.CanCollide = false
		spawn.CanQuery = false
		spawn.Duration = 0 -- no force field
		spawn.Neutral = false -- keeps players without a role in the lobby
		spawn.TeamColor = (player.Team :: Team).TeamColor
		spawn.Parent = round.Folder
		player.RespawnLocation = spawn
	end

	assign(guard, places[math.random(#places)])
	local entries = round.Breach.Spawns
	for i, thief in Thieves:GetPlayers() do
		assign(thief, entries[(i - 1) % #entries + 1])
	end
end

local function giveTool(player: Player, name: string)
	local tool = ServerStorage:FindFirstChild(name)
	if tool then
		tool:Clone().Parent = player:WaitForChild("Backpack")
	else
		warn(`ServerStorage.{name} is missing`)
	end
end

local function grantTools(player: Player)
	if player.Team == Guards then
		FlashlightService.Give(player)
		giveTool(player, "Tablet")
	elseif player.Team == Thieves and player:GetAttribute("ThiefPerk") == "CoinFlip" then
		giveTool(player, "CoinFlip")
	end
end

local function enterMuseum(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid and humanoid.Health > 0 then -- otherwise they respawn in the museum
		character:PivotTo((player.RespawnLocation :: SpawnLocation).CFrame + Vector3.yAxis * 3)
		grantTools(player)
	end
end

-- A new character has no tools, pose or speed changes, and with no role it spawns in the lobby.
local function returnToLobby(player: Player)
	player.Team = nil
	player.RespawnLocation = nil
	player.ReplicationFocus = nil
	player:SetAttribute("Spectating", nil)
	player:LoadCharacterAsync()
end

-- Takes a caught thief out of the round. With no character or role there is nothing left for them to play with.
function RoundManager.Eliminate(thief: Player)
	local character = thief.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if thief.Team ~= Thieves or not (character and humanoid) or humanoid.Health <= 0 then
		return
	end
	thief.ReplicationFocus = thief.RespawnLocation -- keeps the museum and its players loaded for them
	thief:SetAttribute("Spectating", true)
	thief.Team = nil
	thief.Character = nil
	character:Destroy()
	thief:WaitForChild("Backpack"):ClearAllChildren()
end

local function getResult(guard: Player): string?
	if guard.Parent == nil then
		return "The guard left. Thieves win!"
	elseif #Thieves:GetPlayers() == 0 then
		return "No thieves left. The guard wins!"
	elseif (workspace:GetAttribute("ArtifactsStolen") or 0) >= ARTIFACTS_TO_WIN then
		return "All the artifacts are gone. Thieves win!"
	end
	return nil
end

local function runRound()
	local map = runIntermission()

	local endsAt = setState("RoleSelection")
	workspace:SetAttribute("RoundMap", map)
	local guard = assignRoles()
	local round = MuseumSetup.Prepare()
	assignSpawns(round, guard)
	waitUntil(endsAt - BreachLayout.INTRO_TIME)
	BreachService.Play(round.Breach, round.Folder) -- the clients' cutscene, then the way in and out is built
	waitUntil(endsAt)

	endsAt = setState("InGame")
	local stopEvents = TensionEvents.Start(guard, map == "Thunderstorm", endsAt)
	for _, player in Players:GetPlayers() do
		if player.Team then
			enterMuseum(player)
		end
	end
	local result
	repeat
		workspace:SetAttribute("TimeRemaining", math.ceil(endsAt - workspace:GetServerTimeNow())) -- for the thief HUD
		task.wait(CHECK_INTERVAL)
		result = getResult(guard)
	until result or workspace:GetServerTimeNow() >= endsAt
	workspace:SetAttribute("TimeRemaining", nil)

	endsAt = setState("PostGame")
	workspace:SetAttribute("RoundResult", result or "Time's up. The guard wins!")
	stopEvents()
	for _, player in Players:GetPlayers() do
		if player.Team or player:GetAttribute("Spectating") then
			task.spawn(returnToLobby, player)
		end
	end
	waitUntil(endsAt)
end

local function addPlayer(player: Player)
	player.CharacterAdded:Connect(function()
		if workspace:GetAttribute("RoundState") == "InGame" then -- respawned in the museum
			grantTools(player)
		end
	end)
end

-- Spectators can see everyone, so players still in the round don't get their messages.
local function muteSpectators()
	local channel = TextChatService:WaitForChild("TextChannels"):WaitForChild("RBXGeneral") :: TextChannel
	channel.ShouldDeliverCallback = function(message: TextChatMessage, receiver: TextSource)
		local sender = message.TextSource and Players:GetPlayerByUserId(message.TextSource.UserId)
		local recipient = Players:GetPlayerByUserId(receiver.UserId)
		return not (sender and sender:GetAttribute("Spectating") and recipient and recipient.Team)
	end
end

function RoundManager.Start()
	workspace:SetAttribute("MinPlayers", MIN_PLAYERS) -- the lobby text says how many more are needed
	task.spawn(muteSpectators)
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
	task.spawn(function()
		while true do
			runRound()
		end
	end)
end

return RoundManager
