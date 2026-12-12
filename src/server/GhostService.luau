--!strict
-- The ghost ping: a caught thief (player attribute "Spectating") can mark the spot their camera looks at, and the thieves
-- still in the round see it. The server owns who may ping and how often; the marker carries only a position, never who
-- sent it, and it arrives GHOST_DELAY seconds late so pinging the guard they are following is a hint, not a live tracker.
-- Player attribute "GhostPingReadyAt" (server time) tells the spectator's client when it can ping again.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local MuseumPlan = require(ReplicatedStorage.MuseumPlan)

local COOLDOWN = 30 -- seconds between one spectator's pings
local GHOST_DELAY = 3 -- seconds between the ping and the living thieves seeing it
local MARGIN = 12 -- studs outside the museum that still count as a valid spot

local GhostService = {}

local remote = ReplicatedStorage:WaitForChild("GhostPing") :: RemoteEvent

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

function GhostService.Start()
	remote.OnServerEvent:Connect(onPing)
	Players.PlayerRemoving:Connect(function(player)
		player:SetAttribute("GhostPingReadyAt", nil)
	end)
end

return GhostService
