--!strict
-- Lobby ready-up. In the intermission players press Ready (the button or R). When at least two are ready (or everyone,
-- if fewer are here) and three quarters of the lobby is ready, a countdown starts, and when it ends the intermission
-- stops early. Un-readying or leaving cancels it. The player attribute "Ready" and the workspace attribute "ReadyEndsAt"
-- show it. Remote "SetReady": client fires a boolean.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SetReady = ReplicatedStorage.SetReady :: RemoteEvent

local CONFIG = {
	MinReady = 2, -- players who must be ready, or everyone in the lobby if fewer are here
	Share = 0.75, -- of the lobby that must be ready
	Countdown = 10, -- seconds from enough being ready to the round starting
}

local ReadyService = {}

local endsAt: number? = nil

local function enough(ready: number, total: number): boolean
	return ready >= math.min(CONFIG.MinReady, total) and ready >= total * CONFIG.Share
end

-- Starts or cancels the countdown to match who is ready. True once the countdown has ended.
function ReadyService.Check(): boolean
	local ready, total = 0, 0
	for _, player in Players:GetPlayers() do
		total += 1
		if player:GetAttribute("Ready") then
			ready += 1
		end
	end
	if not enough(ready, total) then
		endsAt = nil
	elseif not endsAt then
		endsAt = workspace:GetServerTimeNow() + CONFIG.Countdown
	end
	workspace:SetAttribute("ReadyEndsAt", endsAt)
	return endsAt ~= nil and workspace:GetServerTimeNow() >= endsAt
end

-- Called as each intermission starts: nobody is ready and there is no countdown.
function ReadyService.Reset()
	endsAt = nil
	workspace:SetAttribute("ReadyEndsAt", nil)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Ready", nil)
	end
end

SetReady.OnServerEvent:Connect(function(player: Player, ready: any)
	-- Only in the lobby during the intermission: a player in a round, or outside one, has no ready state.
	if workspace:GetAttribute("RoundState") ~= "Intermission" or player.Team ~= nil then
		return
	end
	player:SetAttribute("Ready", if ready == true then true else nil)
end)

return ReadyService
