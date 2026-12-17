--!strict
-- The match loop: Intermission -> RoleSelection -> InGame -> PostGame, then again.
-- Workspace attributes "RoundState", "RoundEndsAt" (server time the state ends; nil while waiting for players),
-- "RoundMap", "RoundResult", "RoundSummary" (JSON, from RoundStats) and "RoundReveal" (JSON: where the thieves still
-- blended in were hiding) replicate it. Roles are teams; players in the lobby have none. Neither do caught thieves,
-- who have the player attribute "Spectating" until the round ends. A player who is in the lobby while a round runs (they
-- joined late) can watch it: "Watching" is a camera only, with no ghost powers and no pay.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Teams = game:GetService("Teams")
local TextChatService = game:GetService("TextChatService")

local BreachLayout = require(ReplicatedStorage.BreachLayout)
local Loot = require(ReplicatedStorage.Loot)
local RoundRules = require(ReplicatedStorage.RoundRules)
local SoundBank = require(ReplicatedStorage.SoundBank)
local ThiefController = require(ReplicatedStorage.ThiefController)
local AmbientAudio = require(ServerScriptService.AmbientAudio)
local ArtifactService = require(ServerScriptService.ArtifactService)
local Analytics = require(ServerScriptService.Analytics)
local BreachService = require(ServerScriptService.BreachService)
local ChallengeService = require(ServerScriptService.ChallengeService)
local ExhibitService = require(ServerScriptService.ExhibitService)
local FlashlightService = require(ServerScriptService.FlashlightService)
local GuardBot = require(ServerScriptService.GuardBot)
local LobbyService = require(ServerScriptService.LobbyService)
local MonetizationService = require(ServerScriptService.MonetizationService)
local MotionSensors = require(ServerScriptService.MotionSensors)
local MuseumSetup = require(ServerScriptService.MuseumSetup)
local PingService = require(ServerScriptService.PingService)
local RolePicker = require(ServerScriptService.RolePicker)
local RoundStats = require(ServerScriptService.RoundStats)
local TensionEvents = require(ServerScriptService.TensionEvents)
local ThiefOutfit = require(ServerScriptService.ThiefOutfit)

export type State = "Intermission" | "RoleSelection" | "Cutscene" | "InGame" | "PostGame"

local MIN_PLAYERS = 1
local DURATION: { [State]: number } = {
	Intermission = 30,
	RoleSelection = 8,
	Cutscene = BreachLayout.HELICOPTER_INTRO_TIME, -- the breach's cutscene (the longer kind): a buffer before the round, skipped by a vote
	InGame = 300,
	PostGame = 15, -- long enough to read the summary card
}
local CHECK_INTERVAL = 0.25
local COINS = { -- Gems a round pays each player who took part (doubled with the 2x Gems pass)
	Played = 10,
	Won = 25, -- on the winning side, unless the other side walked out
	ThiefSurvived = 20, -- still free at the end
	PerArtifact = 15, -- smuggled out
	PerCatch = 25, -- a guard's catch
	PerTaunt = 10, -- a taunt near a guard, survived
}
local PAID_TAUNTS = 3 -- a round, so it cannot be farmed
local TAUNT_SURVIVE_SECONDS = 5
local CLOSE_CALL_RANGE = 15 -- studs from a guard that count as a close call for a blended thief
local EXHIBIT_BLEND_RANGE = 30 -- studs from an exhibit's bay that count as blending near it (a quest)
local REVEAL_SPOTS = 3 -- hiding places shown when a round ends
local REVEAL_SECONDS = 3 -- on each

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
	ArtifactService.RestoreProps() -- the props the last round's thieves carried out go back
	ExhibitService.PrepareRound()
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

local sinceGuard: { [Player]: number } = {} -- rounds since each player last guarded, on this server
local paidForPasses: { [Player]: number } = {} -- rounds in a row others' Role Guarantee passes changed their role

local function assignRoles(players: { Player }, spawnCount: number): { Player }
	local guardCount = RoundRules.CountGuards(#players, spawnCount)
	local candidates = {}
	for i, player in players do
		local choice = player:GetAttribute("HasRoleGuarantee") and player:GetAttribute("GuaranteeChoice")
		candidates[i] = {
			waited = sinceGuard[player] or 0,
			preference = player:GetAttribute("RolePreference"),
			guarantee = if choice == "Guard" or choice == "Thief" then choice else nil,
			paid = paidForPasses[player],
		}
	end
	local guards = {}
	local picked = {}
	local chosen, paying = RolePicker.Pick(candidates, guardCount, math.random)
	for _, i in chosen do
		picked[players[i]] = true
		table.insert(guards, players[i])
	end
	for _, player in players do
		player.Team = if picked[player] then Guards else Thieves
		if guardCount > 0 then -- a practice round is nobody's turn
			sinceGuard[player] = if picked[player] then 0 else (sinceGuard[player] or 0) + 1
			local index = table.find(players, player) :: number
			paidForPasses[player] = if paying[index] then (paidForPasses[player] or 0) + 1 else 0
		end
	end
	return guards
end

-- Guards start at different spots away from the breach. Thieves enter where the cutscene puts them.
local function assignSpawns(round: MuseumSetup.Round, guards: { Player })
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

	local entries = round.Breach.Spawns
	local function nearestEntryDistance(place: CFrame): number
		local distance = math.huge
		for _, entry in entries do
			distance = math.min(distance, (place.Position - entry.Position).Magnitude)
		end
		return distance
	end
	table.sort(places, function(a, b)
		return nearestEntryDistance(a) > nearestEntryDistance(b)
	end)
	for i, guard in guards do
		assign(guard, places[i])
	end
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

-- The extra tool a lobby choice comes with (the others are changes to the flashlight, alarm, speed and so on)
local GUARD_TOOLS = { MotionSensor = "MotionSensor" }
local THIEF_TOOLS = { CoinFlip = "CoinFlip", SmokeBomb = "SmokeBomb", Decoy = "Decoy", Distraction = "Distraction" }

local function grantTools(player: Player)
	if player.Team == Guards then
		FlashlightService.Give(player)
		giveTool(player, "Tablet")
		local extra = GUARD_TOOLS[player:GetAttribute("GuardLoadout")]
		if extra then
			giveTool(player, extra)
		end
	elseif player.Team == Thieves then
		ThiefOutfit.ApplyLater(player) -- the same plain figure for every thief
		local extra = THIEF_TOOLS[player:GetAttribute("ThiefPerk")]
		if extra then
			giveTool(player, extra)
		end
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

local watched: { [Player]: BasePart } = {} -- where each watcher's extra streaming focus is

local function stopWatching(player: Player)
	local focus = watched[player]
	if focus then
		watched[player] = nil
		player:RemoveReplicationFocus(focus) -- a destroyed part is fine to remove
	end
	player:SetAttribute("Watching", nil)
end

-- The "Watch" remote: the userId of the player in the round to watch, or nil to stop. The museum streams in around them,
-- as well as around the watcher's own character in the lobby.
local function onWatch(player: Player, userId: unknown)
	if userId == nil then
		stopWatching(player)
		return
	end
	local target = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	local character = target and target.Team and target.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		not root
		or player.Team ~= nil
		or player:GetAttribute("Spectating")
		or workspace:GetAttribute("RoundState") ~= "InGame"
		or watched[player] == root
	then
		return
	end
	stopWatching(player)
	watched[player] = root
	player:AddReplicationFocus(root)
	player:SetAttribute("Watching", true)
end

-- A new character has no tools, pose or speed changes, and with no role it spawns in the lobby.
local function returnToLobby(player: Player)
	player.Team = nil
	local lobby = workspace:FindFirstChild("Lobby")
	local spawnPad = lobby and lobby:FindFirstChild("LobbySpawn")
	player.RespawnLocation = if spawnPad and spawnPad:IsA("SpawnLocation") then spawnPad else nil
	player.ReplicationFocus = nil
	player:SetAttribute("Spectating", nil)
	stopWatching(player)
	local ok, reason = pcall(player.LoadCharacterAsync, player)
	if not ok and player.Parent == Players and not player.Team then
		warn(`Lobby respawn failed for {player.UserId}: {reason}`)
		local character = player.Character
		ThiefController.ResetMovement(player)
		ArtifactService.Drop(player)
		for _, container in { character, player:FindFirstChildOfClass("Backpack") } do
			for _, item in container:GetChildren() do
				if item:IsA("Tool") then
					item:Destroy()
				end
			end
		end
		if character and spawnPad and spawnPad:IsA("SpawnLocation") then
			character:PivotTo(spawnPad.CFrame + Vector3.yAxis * 3)
		end
		task.wait(1)
		if player.Parent == Players and not player.Team and workspace:GetAttribute("RoundState") ~= "InGame" then
			local loaded, retryError = pcall(player.LoadCharacterAsync, player)
			if not loaded and player.Parent == Players then
				warn(`Lobby respawn retry failed for {player.UserId}: {retryError}`)
			end
		end
	end
end

-- For analytics: when the museum opened, and whether a human guard started the round (practice rounds aren't counted).
local openedAt, humanRound = 0, false

-- Takes a caught thief out of the round. With no character or role there is nothing left for them to play with.
function RoundManager.Eliminate(thief: Player, guard: Player?)
	local character = thief.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if workspace:GetAttribute("RoundState") ~= "InGame" then
		return -- the round is decided: a thief still hiding stays for the reveal
	end
	if thief.Team ~= Thieves or not (character and humanoid) or humanoid.Health <= 0 then
		return
	end
	if guard then
		RoundStats.Add(guard, "ThievesCaught", 1)
	end
	RoundStats.Caught(thief, guard, character:GetPivot().Position)
	local notice = ReplicatedStorage.CatchNotice :: RemoteEvent
	local by = if guard then guard.DisplayName else "a guard"
	for _, player in Players:GetPlayers() do -- everyone hears it: true for the catcher, false for the caught, nil else
		local isGuard: boolean? = if player == guard then true elseif player == thief then false else nil
		notice:FireClient(player, isGuard, by, thief.DisplayName)
	end
	if humanRound then
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local seconds = workspace:GetServerTimeNow() - openedAt
			Analytics.Catch(thief, root.Position, thief:GetAttribute("BlendMode"), seconds)
		end
	end
	ArtifactService.DropAt(thief, character:GetPivot().Position) -- before the character and its welds disappear
	thief.ReplicationFocus = thief.RespawnLocation -- keeps the museum and its players loaded for them
	thief:SetAttribute("Spectating", true)
	thief.Team = nil
	thief.Character = nil
	character:Destroy()
	thief:WaitForChild("Backpack"):ClearAllChildren()
end

-- Pays Gems for the round that just ended. Must run before `returnToLobby`, which clears teams and the spectating flag.
local function awardCoins(thievesWon: boolean, early: boolean)
	for _, player in Players:GetPlayers() do
		local isThief = player.Team == Thieves or player:GetAttribute("Spectating") == true
		if player.Team == Guards or isThief then
			local coins = COINS.Played
			coins += RoundStats.Get(player, "ArtifactsExtracted") * COINS.PerArtifact
			coins += RoundStats.Get(player, "ThievesCaught") * COINS.PerCatch
			coins += RoundStats.Get(player, "PaidTaunts") * COINS.PerTaunt
			if player.Team == Thieves then
				coins += COINS.ThiefSurvived
			end
			local won = isThief == thievesWon and not early
			if won then
				coins += COINS.Won
			end
			-- The summary reads these with RoundCoins (T188): wins in a row and a best round, both for this visit only
			local paid = MonetizationService.GrantRoundCoins(player, coins)
			local best = player:GetAttribute("BestRoundCoins") or 0
			player:SetAttribute("WinStreak", if won then (player:GetAttribute("WinStreak") or 0) + 1 else 0)
			player:SetAttribute("NewBest", best > 0 and paid > best)
			player:SetAttribute("BestRoundCoins", math.max(best, paid))
			player:SetAttribute("RoundCoins", paid)
		end
	end
end

-- The reason the round ended, and whether the thieves won, or nil while it goes on (rules in RoundRules).
local function getResult(hadGuards: boolean, practice: boolean): (string?, boolean?)
	return RoundRules.Result({
		HadGuards = hadGuards,
		Practice = practice,
		Guards = #Guards:GetPlayers(),
		Thieves = #Thieves:GetPlayers(),
		Escaped = workspace:GetAttribute("MoneyEscaped") or 0,
		Needed = workspace:GetAttribute("MoneyNeeded") or math.huge,
	}, Loot.money)
end

local function getTimeUpResult(): string
	local escaped, needed = workspace:GetAttribute("MoneyEscaped") or 0, workspace:GetAttribute("MoneyNeeded") or 0
	return RoundRules.TimeUpResult(escaped, needed, Loot.money)
end

local function getRoot(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Time a blended-in thief spends close to a guard counts towards their close-call stat.
local function trackCloseCalls(seconds: number)
	local guardRoots = {}
	for _, guard in Guards:GetPlayers() do
		local root = getRoot(guard)
		if root then
			table.insert(guardRoots, root)
		end
	end
	for _, thief in Thieves:GetPlayers() do
		local root = getRoot(thief)
		if root and ThiefController.IsHidden(thief) then
			for _, guardRoot in guardRoots do
				if (guardRoot.Position - root.Position).Magnitude <= CLOSE_CALL_RANGE then
					RoundStats.Add(thief, "ClosestCallSeconds", seconds)
					break
				end
			end
		end
	end
end

-- Time a blended-in thief spends near an exhibit counts towards their blend quests.
local function trackBlendNearExhibits(seconds: number)
	local bays = {}
	for _, bay in CollectionService:GetTagged("ExhibitBay") do
		if bay:IsA("Model") and bay:GetAttribute("Exhibit") then
			table.insert(bays, bay:GetPivot().Position)
		end
	end
	for _, thief in Thieves:GetPlayers() do
		local root = getRoot(thief)
		if root and ThiefController.IsHidden(thief) then
			for _, position in bays do
				if (position - root.Position).Magnitude <= EXHIBIT_BLEND_RANGE then
					ChallengeService.Count(thief, "Blend", seconds, "Thief")
					break
				end
			end
		end
	end
end

-- Where the thieves still blended in are, for the clients' end-of-round reveal.
local function getHidingSpots()
	local spots = {}
	for _, thief in Thieves:GetPlayers() do
		local root = getRoot(thief)
		local mode = thief:GetAttribute("BlendMode")
		if root and mode and #spots < REVEAL_SPOTS then
			local position, look = root.Position, root.CFrame.LookVector
			table.insert(spots, {
				name = thief.DisplayName,
				userId = thief.UserId,
				mode = mode,
				pose = (root.Parent :: Instance):GetAttribute("Pose"),
				position = { position.X, position.Y, position.Z },
				look = { look.X, look.Y, look.Z },
			})
		end
	end
	return spots
end

-- A taunt with a human guard close by pays, if the thief is still free a few seconds later.
local function onTaunt(thief: Player)
	local root = getRoot(thief)
	local close = false
	for _, guard in Guards:GetPlayers() do
		local guardRoot = getRoot(guard)
		if root and guardRoot and (guardRoot.Position - root.Position).Magnitude <= CLOSE_CALL_RANGE then
			close = true
		end
	end
	if not close then
		return
	end
	task.delay(TAUNT_SURVIVE_SECONDS, function()
		if
			workspace:GetAttribute("RoundState") == "InGame"
			and thief.Team == Thieves
			and RoundStats.Get(thief, "PaidTaunts") < PAID_TAUNTS
		then
			RoundStats.Add(thief, "PaidTaunts", 1)
			ThiefController.Tell(thief, `Nerve! +{COINS.PerTaunt} Gems when the round ends`)
		end
	end)
end

local function runRound()
	local map = runIntermission()
	local players = Players:GetPlayers()
	if #players < MIN_PLAYERS then
		return
	end
	RoundStats.Reset()
	workspace:SetAttribute("RoundSummary", nil)
	workspace:SetAttribute("RoundReveal", nil)
	workspace:SetAttribute("RoundReplay", nil)
	for _, player in players do
		player:SetAttribute("RoundCoins", nil)
		player:SetAttribute("NewBest", nil)
	end

	-- Loot and the quota scale with the thieves. Guard spawns are not known yet, so this assumes there are enough.
	local round = MuseumSetup.Prepare(#players - RoundRules.CountGuards(#players, math.huge))
	assert(#round.Spawns > 0 and #round.Breach.Spawns > 0, "Missing guard or breach spawn spots")
	local endsAt = setState("RoleSelection")
	workspace:SetAttribute("RoundMap", map)
	local guards = assignRoles(players, #round.Spawns)
	assignSpawns(round, guards)
	-- A lone player gets a guard to hide from. `assignSpawns` left the spot farthest from the breach first.
	local bot = if #guards == 0 then GuardBot.Create(round.Spawns[1]) else nil
	waitUntil(endsAt)

	-- The clients' cutscene, then the way in and out is built. It is extra time before the round's own clock starts, and
	-- it ends early (straight into the game) when the players vote to skip it. Nobody is in the museum until it is over.
	setState("Cutscene")
	BreachService.Play(round.Breach, round.Folder)

	endsAt = setState("InGame")
	-- The thieves' head start: human guards stand still for HEAD_START seconds while their screen counts down (T181). The
	-- practice guard already stands still for its own, longer head start.
	local heldUntil = if #guards > 0 then workspace:GetServerTimeNow() + RoundRules.HEAD_START else nil
	workspace:SetAttribute("GuardsHeldUntil", heldUntil)
	local stopBot = bot and GuardBot.Run(bot)
	local stopEvents = TensionEvents.Start(if bot then { bot } else guards, map == "Thunderstorm", endsAt)
	local stopPings = PingService.Start()
	AmbientAudio.Start() -- clears whatever sounds the last round left, then sets this round's beds
	for _, player in Players:GetPlayers() do
		if player.Team then
			enterMuseum(player)
		end
	end
	RoundStats.Begin(Thieves:GetPlayers(), guards)
	openedAt, humanRound = workspace:GetServerTimeNow(), #guards > 0
	local result, thievesWon
	local special = round.Special
	repeat
		if special then
			-- Both maps track the same piece through pickup and drop, even outside streaming range.
			local position = if special:IsDescendantOf(workspace) then special.Position else nil
			workspace:SetAttribute("SpecialLootPosition", position)
		end
		workspace:SetAttribute("TimeRemaining", math.ceil(endsAt - workspace:GetServerTimeNow())) -- for the thief HUD
		task.wait(CHECK_INTERVAL)
		trackCloseCalls(CHECK_INTERVAL)
		trackBlendNearExhibits(CHECK_INTERVAL)
		result, thievesWon = getResult(#guards > 0, bot ~= nil)
	until result or workspace:GetServerTimeNow() >= endsAt
	workspace:SetAttribute("TimeRemaining", nil)
	workspace:SetAttribute("SpecialLootPosition", nil)
	workspace:SetAttribute("GuardsHeldUntil", nil)

	endsAt = setState("PostGame")
	-- Give the reveal its usual time, but never let a failed summary or a yielding
	-- service prevent lobby respawns and the next vote. Each reload runs independently.
	local returned = false
	local function resetPlayers()
		if returned then
			return
		end
		returned = true
		for _, player in Players:GetPlayers() do
			task.spawn(returnToLobby, player)
		end
	end
	local function finish()
		local reason = result or getTimeUpResult()
		workspace:SetAttribute("RoundResult", reason)
		local spots = getHidingSpots()
		if #spots > 0 then -- set before the summary, so the results card waits for it
			workspace:SetAttribute("RoundReveal", HttpService:JSONEncode({ seconds = REVEAL_SECONDS, spots = spots }))
		end
		local replay = RoundStats.LastCatch()
		if replay then -- the final catch, replayed after the reveal and before the summary
			local at = replay.position
			workspace:SetAttribute(
				"RoundReplay",
				HttpService:JSONEncode({ x = at.X, y = at.Y, z = at.Z, thief = replay.thief, by = replay.by })
			)
		end
		local outcome = RoundRules.Outcome(
			thievesWon == true,
			#guards > 0,
			#Guards:GetPlayers(),
			#Thieves:GetPlayers(),
			RoundStats.CaughtCount()
		)
		local summary = RoundStats.GetSummary(thievesWon == true, reason, outcome)
		if bot then
			table.insert(
				summary.guards,
				{ name = "Practice Guard", catches = if #Thieves:GetPlayers() == 0 then 1 else 0 }
			)
		end
		workspace:SetAttribute("RoundSummary", HttpService:JSONEncode(summary))
		if #guards > 0 then -- a practice round has no human to play against, so it pays nothing (it could be farmed)
			awardCoins(thievesWon == true, outcome.early)
			ChallengeService.RecordRound(thievesWon == true, outcome.early)
			Analytics.Round({
				Ending = if not result
					then "TimeUp"
					elseif #Guards:GetPlayers() == 0 then "GuardsLeft"
					elseif #Thieves:GetPlayers() == 0 then "AllCaught"
					else "Quota",
				ThievesWon = thievesWon == true,
				Seconds = workspace:GetServerTimeNow() - openedAt,
				Players = #players,
				Guards = #guards,
				Map = map,
				Breach = round.Breach.Type,
				Money = workspace:GetAttribute("MoneyEscaped") or 0,
				Quota = workspace:GetAttribute("MoneyNeeded") or 0,
			})
		end
		if #spots > 0 then -- the thieves stay where they hid while the clients look, with a second to spare for lag
			for _, spot in spots do
				for _, player in Players:GetPlayers() do
					task.spawn(player.RequestStreamAroundAsync, player, Vector3.new(table.unpack(spot.position)))
				end
			end
			task.wait(math.min(#spots * REVEAL_SECONDS + 1, math.max(0, endsAt - workspace:GetServerTimeNow() - 3)))
		end
	end
	local function safely(callback: () -> ())
		local ok, message = xpcall(callback, debug.traceback)
		if not ok then
			warn(message)
		end
	end
	local summaryThread = task.spawn(function()
		safely(finish)
		resetPlayers()
	end)
	for _, stop in { stopEvents, stopPings, MotionSensors.Clear, SoundBank.ClearRound } do
		task.spawn(safely, stop)
	end
	if stopBot then
		task.spawn(safely, stopBot)
	end
	waitUntil(endsAt - 3)
	if not returned then
		warn("Round summary timed out. Returning everyone to the lobby.")
		task.cancel(summaryThread)
		resetPlayers()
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

-- Spectators and watchers can see everyone, so players still in the round don't get their messages.
local function muteSpectators()
	local channel = TextChatService:WaitForChild("TextChannels"):WaitForChild("RBXGeneral") :: TextChannel
	channel.ShouldDeliverCallback = function(message: TextChatMessage, receiver: TextSource)
		local sender = message.TextSource and Players:GetPlayerByUserId(message.TextSource.UserId)
		local recipient = Players:GetPlayerByUserId(receiver.UserId)
		local seesAll = sender and (sender:GetAttribute("Spectating") or sender:GetAttribute("Watching"))
		return not (seesAll and recipient and recipient.Team)
	end
end

function RoundManager.Start()
	workspace:SetAttribute("MinPlayers", MIN_PLAYERS) -- the lobby text says how many more are needed
	task.spawn(muteSpectators)
	ThiefController.Taunted:Connect(onTaunt)
	ReplicatedStorage.Watch.OnServerEvent:Connect(onWatch)
	Players.PlayerAdded:Connect(addPlayer)
	Players.PlayerRemoving:Connect(function(player)
		sinceGuard[player] = nil
		paidForPasses[player] = nil
		watched[player] = nil
	end)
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
