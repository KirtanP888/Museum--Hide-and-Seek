--!strict
-- Every so often while a round runs, the guards are shown for a moment where each free thief is (on their minimap). A
-- blended-in thief is only placed roughly, so hiding still matters. Thieves are told they were pinged, and nothing else.
-- Remote "ThiefPing": to a guard (positions, seconds it shows); to a thief (nil, seconds).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local CONFIG = {
	Interval = 30, -- seconds between pings, and before the first one
	Duration = 1.5, -- seconds a ping stays on the map
	BlendedOffset = 12, -- studs, at most, that a blended-in thief's dot is moved from where they are
	BackupCount = 2, -- guards the spotter's call goes to, nearest first
	BackupDuration = 3, -- seconds the last-seen spot stays on their map
	BackupCooldown = 5, -- seconds before the same guard can call again
}

local remote = ReplicatedStorage:WaitForChild("ThiefPing") :: RemoteEvent

local PingService = {}

local lastCall: { [Player]: number } = {}

-- A guard who sees a thief calls for backup: the nearest other guards see the spot on their map for a few seconds.
function PingService.Backup(spotter: Player, position: Vector3)
	local now = os.clock()
	if lastCall[spotter] and now - lastCall[spotter] < CONFIG.BackupCooldown then
		return
	end
	lastCall[spotter] = now
	local function distance(guard: Player): number
		local root = guard.Character and guard.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		return if root then (root.Position - position).Magnitude else math.huge
	end
	local others = {}
	for _, guard in Teams.Guards:GetPlayers() do
		if guard ~= spotter then
			table.insert(others, guard)
		end
	end
	table.sort(others, function(a, b)
		return distance(a) < distance(b)
	end)
	for i = 1, math.min(CONFIG.BackupCount, #others) do
		remote:FireClient(others[i], { position }, CONFIG.BackupDuration)
	end
end

local function ping()
	local guards = Teams.Guards:GetPlayers()
	if #guards == 0 then
		return
	end
	local positions = {}
	for _, thief in Teams.Thieves:GetPlayers() do
		local root = thief.Character and thief.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local position = root.Position
			if thief:GetAttribute("BlendMode") then
				local angle = math.random() * 2 * math.pi
				position += Vector3.new(math.cos(angle), 0, math.sin(angle)) * math.random() * CONFIG.BlendedOffset
			end
			table.insert(positions, position)
			remote:FireClient(thief, nil, CONFIG.Duration)
		end
	end
	for _, guard in guards do
		remote:FireClient(guard, positions, CONFIG.Duration)
	end
end

-- Pings until the returned function is called.
function PingService.Start(): () -> ()
	local thread = task.spawn(function()
		while true do
			task.wait(CONFIG.Interval)
			ping()
		end
	end)
	return function()
		task.cancel(thread)
	end
end

return PingService
