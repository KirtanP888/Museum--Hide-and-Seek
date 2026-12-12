--!strict
-- The ghost ping: a caught thief (player attribute "Spectating") can mark the spot their camera looks at, and the thieves
-- still in the round see it. The server owns who may ping and how often; the marker carries only a position, never who
-- sent it, and it arrives GHOST_DELAY seconds late so pinging the guard they are following is a hint, not a live tracker.
-- Player attribute "GhostPingReadyAt" (server time) tells the spectator's client when it can ping again.
-- A ghost can also cause mischief: the exhibit lights near the spot they look at flicker briefly and everyone sees a puff
-- of cold air there, tinted by the flair the ghost equipped in the lobby shop. It changes nothing in the round. Its own cooldown is the attribute "GhostMischiefReadyAt".

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local CosmeticCatalogue = require(ReplicatedStorage.CosmeticCatalogue)
local MuseumPlan = require(ReplicatedStorage.MuseumPlan)

local COOLDOWN = 30 -- seconds between one spectator's pings
local GHOST_DELAY = 3 -- seconds between the ping and the living thieves seeing it
local MARGIN = 12 -- studs outside the museum that still count as a valid spot
local MISCHIEF_COOLDOWN = 20 -- seconds between one spectator's mischief
local MISCHIEF_RADIUS = 30 -- studs around the spot within which exhibit lights flicker
local FLICKER_STEPS = { 0.12, 0.08, 0.15, 0.1, 0.2 } -- seconds between toggles; the light always ends as it started

local GhostService = {}

local remote = ReplicatedStorage:WaitForChild("GhostPing") :: RemoteEvent
local mischiefRemote = ReplicatedStorage:WaitForChild("GhostMischief") :: RemoteEvent
local flickering: { [SpotLight]: boolean } = {}

local function insideMuseum(position: Vector3): boolean
	local origin = MuseumPlan.Origin.Position
	local half = MuseumPlan.HalfSize
	return math.abs(position.X - origin.X) <= half.X + MARGIN
		and math.abs(position.Z - origin.Z) <= half.Y + MARGIN
		and position.Y >= origin.Y - 10
		and position.Y <= origin.Y + 2 * MuseumPlan.Storey + 40
end

local function inGame(): boolean
	return workspace:GetAttribute("RoundState") == "InGame"
end

local function onPing(player: Player, position: unknown)
	local now = workspace:GetServerTimeNow()
	if
		typeof(position) ~= "Vector3"
		or player:GetAttribute("Spectating") ~= true
		or not inGame()
		or now < (player:GetAttribute("GhostPingReadyAt") or 0)
		or position ~= position -- NaN
		or not insideMuseum(position)
	then
		return
	end
	player:SetAttribute("GhostPingReadyAt", now + COOLDOWN)
	task.delay(GHOST_DELAY, function()
		if not inGame() then -- the round ended in the meantime
			return
		end
		for _, thief in (Teams:FindFirstChild("Thieves") :: Team):GetPlayers() do
			remote:FireClient(thief, position)
		end
	end)
end

local function lightPosition(light: SpotLight): Vector3?
	local parent = light.Parent
	if parent and parent:IsA("BasePart") then
		return parent.Position
	elseif parent and parent:IsA("Attachment") then
		return parent.WorldPosition
	end
	return nil
end

local function flicker(light: SpotLight)
	if flickering[light] or light:GetAttribute("PowerCut") then
		return
	end
	flickering[light] = true
	local original = light.Enabled
	task.spawn(function()
		local on = original
		for _, wait in FLICKER_STEPS do
			on = not on
			light.Enabled = on
			task.wait(wait)
		end
		if light.Parent then
			light.Enabled = original and not light:GetAttribute("PowerCut") -- a fuse box may have been tripped
		end
		flickering[light] = nil
	end)
end

local function onMischief(player: Player, position: unknown)
	local now = workspace:GetServerTimeNow()
	if
		typeof(position) ~= "Vector3"
		or player:GetAttribute("Spectating") ~= true
		or not inGame()
		or now < (player:GetAttribute("GhostMischiefReadyAt") or 0)
		or position ~= position -- NaN
		or not insideMuseum(position)
	then
		return
	end
	player:SetAttribute("GhostMischiefReadyAt", now + MISCHIEF_COOLDOWN)
	for _, light in CollectionService:GetTagged("ExhibitLight") do
		local at = if light:IsA("SpotLight") and light:IsDescendantOf(workspace) then lightPosition(light) else nil
		if at and (at - position).Magnitude <= MISCHIEF_RADIUS then
			flicker(light :: SpotLight)
		end
	end
	mischiefRemote:FireAllClients(
		position,
		CosmeticCatalogue.Resolve(player:GetAttribute("EquippedFlair"), "Flair").Color
	)
end

function GhostService.Start()
	remote.OnServerEvent:Connect(onPing)
	mischiefRemote.OnServerEvent:Connect(onMischief)
	Players.PlayerRemoving:Connect(function(player)
		player:SetAttribute("GhostPingReadyAt", nil)
		player:SetAttribute("GhostMischiefReadyAt", nil)
	end)
end

return GhostService
