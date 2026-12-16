--!strict
-- What each guard choice (player attribute "GuardLoadout") can do that the others can't:
--   WideBeam: Flood. After a short wind-up the light spills all round the guard, catching anyone exposed in reach.
--   Spotlight: Focus. For a few seconds the beam turns red and catches at once, however far off.
--   MotionSensor: three long-range sensors that say which of them tripped (MotionSensors).
--   FastAlarm: thieves still moving when the siren ends are shown to that guard through walls (AlarmService).
-- Flood and Focus are used with the GuardPower remote; "PowerReadyAt" and "PowerEndsAt" (server times) on the guard
-- replicate them, and FlashlightService does the catching.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")
local TweenService = game:GetService("TweenService")

local RoundRules = require(ReplicatedStorage.RoundRules)
local ThiefController = require(ReplicatedStorage.ThiefController)

local POWERS = {
	WideBeam = { WindUp = 1, Lasts = 3, Cooldown = 30 },
	Spotlight = { WindUp = 0, Lasts = 6, Cooldown = 25 },
}
local FOCUS_COLOR = Color3.fromRGB(255, 70, 60)
local MARK_TIME = 4 -- seconds a Fast Alarm guard sees the thieves it marked

local GuardPowers = {}
GuardPowers.FLOOD_RANGE = 40

local function active(guard: Player, loadout: string): boolean
	local power = POWERS[loadout]
	local ends = guard:GetAttribute("PowerEndsAt")
	if not power or guard:GetAttribute("GuardLoadout") ~= loadout or typeof(ends) ~= "number" then
		return false
	end
	local now = workspace:GetServerTimeNow()
	return now < ends and now >= ends - power.Lasts
end

function GuardPowers.Flooding(guard: Player): boolean
	return active(guard, "WideBeam")
end

function GuardPowers.Focused(guard: Player): boolean
	return active(guard, "Spotlight")
end

-- The flood's light, and a warning to the thieves it will reach, who have the wind-up to freeze or get behind something.
local function flood(root: BasePart, windUp: number, lasts: number)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 244, 214)
	light.Range = GuardPowers.FLOOD_RANGE
	light.Brightness = 0
	light.Shadows = true
	light.Parent = root
	TweenService:Create(light, TweenInfo.new(windUp), { Brightness = 3 }):Play()
	Debris:AddItem(light, windUp + lasts)
	for _, thief in Teams.Thieves:GetPlayers() do
		local body = thief.Character
		if body and (body:GetPivot().Position - root.Position).Magnitude <= GuardPowers.FLOOD_RANGE then
			ThiefController.Tell(thief, "Flood light! Freeze or get behind something")
		end
	end
end

local function focus(light: SpotLight, lasts: number)
	local color, brightness = light.Color, light.Brightness
	light.Color, light.Brightness = FOCUS_COLOR, brightness * 2
	task.delay(lasts, function()
		light.Color, light.Brightness = color, brightness
	end)
end

local function use(player: Player)
	local loadout = player:GetAttribute("GuardLoadout")
	local power = POWERS[loadout]
	local now = workspace:GetServerTimeNow()
	if
		not power
		or workspace:GetAttribute("RoundState") ~= "InGame"
		or RoundRules.GuardsHeld(workspace:GetAttribute("GuardsHeldUntil"), now)
		or player.Team ~= Teams.Guards
		or now < (player:GetAttribute("PowerReadyAt") or 0)
	then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local beam = root and root:FindFirstChild("Beam")
	local light = beam and beam:FindFirstChildOfClass("SpotLight")
	if not (root and light and light.Enabled) then
		ReplicatedStorage.Accuse:FireClient(player, "Hold your flashlight to use your power")
		return
	end
	player:SetAttribute("PowerEndsAt", now + power.WindUp + power.Lasts)
	player:SetAttribute("PowerReadyAt", now + power.Cooldown)
	if loadout == "WideBeam" then
		flood(root, power.WindUp, power.Lasts)
	else
		focus(light, power.Lasts)
	end
end

-- Shows a guard, through walls, every thief who isn't posed.
function GuardPowers.Mark(guard: Player)
	local marked = {}
	for _, thief in Teams.Thieves:GetPlayers() do
		local body = thief.Character
		if body and not body:GetAttribute("Pose") then
			table.insert(marked, body)
			ThiefController.Tell(thief, "The alarm marked you! The guard can see you")
		end
	end
	ReplicatedStorage.GuardPower:FireClient(guard, marked, MARK_TIME)
end

function GuardPowers.Start()
	ReplicatedStorage.GuardPower.OnServerEvent:Connect(use)
	workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
		for _, player in Players:GetPlayers() do
			player:SetAttribute("PowerEndsAt", nil)
			player:SetAttribute("PowerReadyAt", nil)
		end
	end)
end

return GuardPowers
