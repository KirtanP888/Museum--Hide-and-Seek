--!strict
-- Warns and then removes a player who stands still outside a round (lobby, intermission, role select). During a round
-- nothing is checked, so a thief who blends in by standing still is never moved. Movement is the root part's position.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AfkNotice = ReplicatedStorage.AfkNotice :: RemoteEvent

local IDLE_BEFORE_WARNING = 5 * 60 -- seconds without moving before the warning
local GRACE_AFTER_WARNING = 60 -- seconds after the warning before the kick
local MOVED_STUDS = 1 -- a root part that moves at least this far counts as active
local CHECK_EVERY = 5 -- seconds between checks

local AfkService = {}

type Record = { lastPosition: Vector3?, lastActive: number, warnedAt: number? }

local records: { [Player]: Record } = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function check(now: number)
	local inRound = workspace:GetAttribute("RoundState") == "InGame"
	for _, player in Players:GetPlayers() do
		local record = records[player] or { lastPosition = nil, lastActive = now, warnedAt = nil }
		records[player] = record
		local root = rootOf(player)
		if inRound or not root then
			-- Inside a round, or no character yet: nothing to count against them.
			record.lastPosition = root and root.Position or nil
			record.lastActive = now
			record.warnedAt = nil
			continue
		end
		local position = root.Position
		if record.lastPosition and (position - record.lastPosition).Magnitude >= MOVED_STUDS then
			record.lastActive = now
			record.warnedAt = nil
		end
		record.lastPosition = position

		if record.warnedAt then
			if now - record.warnedAt >= GRACE_AFTER_WARNING then
				player:Kick("You were removed for standing still. Rejoin when you're ready to play.")
			end
		elseif now - record.lastActive >= IDLE_BEFORE_WARNING then
			record.warnedAt = now
			AfkNotice:FireClient(
				player,
				`Still there? Move within {GRACE_AFTER_WARNING} seconds or you will be removed.`
			)
		end
	end
end

function AfkService.Start()
	Players.PlayerRemoving:Connect(function(player)
		records[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_EVERY)
			check(os.clock())
		end
	end)
end

return AfkService
