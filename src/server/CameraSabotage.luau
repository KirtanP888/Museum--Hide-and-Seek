--!strict
-- Thieves can cut a security camera's feed for a while. Every CameraPart (made by SecurityCameras) gets a control box
-- on the floor beneath it, since the cameras hang far out of reach, and the box carries a "Cut the feed" prompt.
-- The server alone decides whether a cut works. A cut camera has the CameraPart attribute "DisabledUntil" (server time
-- it comes back; nil while it works). The guard tablet reads it to show SIGNAL LOST and to add an alert row.
-- Limits: one cut per thief every COOLDOWN seconds (longer than DURATION, so a thief never has two feeds dark), and at
-- most a third of the feeds dark at once. Every feed comes back when a round leaves InGame.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local SoundBank = require(ReplicatedStorage.SoundBank)

local TEAM_NAME = "Thieves"
local HOLD_TIME = 2.5 -- seconds the thief holds the prompt
local DURATION = 20 -- seconds a feed stays dark
local COOLDOWN = 45 -- seconds before the same thief can cut another
local MAX_DARK_SHARE = 1 / 3 -- of all feeds, at once

local LED_ON = Color3.fromRGB(255, 60, 50)
local LED_OFF = Color3.fromRGB(40, 20, 20)

local CameraSabotage = {}

local readyAt: { [Player]: number } = {} -- server time each thief may cut again
local boxes: { [BasePart]: { led: BasePart, prompt: ProximityPrompt } } = {} -- by CameraPart

local function isDark(camera: BasePart): boolean
	return camera:GetAttribute("DisabledUntil") ~= nil
end

local function setDark(camera: BasePart, dark: boolean)
	local box = boxes[camera]
	if box then
		box.led.Color = if dark then LED_OFF else LED_ON
		box.led.Material = if dark then Enum.Material.SmoothPlastic else Enum.Material.Neon
		box.prompt.Enabled = not dark
	end
end

local function restore(camera: BasePart)
	camera:SetAttribute("DisabledUntil", nil)
	setDark(camera, false)
end

local function countDark(): (number, number)
	local dark, total = 0, 0
	for _, camera in CollectionService:GetTagged("CameraPart") do
		total += 1
		if isDark(camera :: BasePart) then
			dark += 1
		end
	end
	return dark, total
end

local function cut(player: Player, camera: BasePart)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local now = workspace:GetServerTimeNow()
	local dark, total = countDark()
	if
		not (character and humanoid)
		or humanoid.Health <= 0
		or workspace:GetAttribute("RoundState") ~= "InGame"
		or not (player.Team and player.Team.Name == TEAM_NAME)
		or character:GetAttribute("Pose")
		or (readyAt[player] or 0) > now
		or isDark(camera)
		or dark + 1 > math.max(1, math.floor(total * MAX_DARK_SHARE))
	then
		return
	end
	readyAt[player] = now + COOLDOWN
	local backAt = now + DURATION
	camera:SetAttribute("DisabledUntil", backAt)
	setDark(camera, true)
	local box = boxes[camera]
	if box then
		SoundBank.PlayOnce("CameraStatic", box.led)
	end
	task.delay(DURATION, function()
		if camera:GetAttribute("DisabledUntil") == backAt then -- not already restored by a new round
			restore(camera)
		end
	end)
end

-- A small box on the floor under the camera, clear of the guard's sight rays.
local function addBox(camera: BasePart)
	local room = MuseumPlan.GetRoom(camera:GetAttribute("Room") :: string)
	if not room then
		return
	end
	local floor = MuseumPlan.GetCenter(room).Position.Y
	local base = Vector3.new(camera.Position.X, floor + 1.5, camera.Position.Z)

	local box = Instance.new("Part")
	box.Name = "CameraBox"
	box.Size = Vector3.new(1.6, 3, 1.2)
	box.Color = Color3.fromRGB(52, 56, 62)
	box.Material = Enum.Material.Metal
	box.Anchored = true
	box.CanCollide = false
	box.CanQuery = false
	box.CastShadow = false
	box.Position = base
	box:SetAttribute("Feed", camera:GetAttribute("Feed"))

	local led = Instance.new("Part")
	led.Name = "Led"
	led.Size = Vector3.new(0.5, 0.5, 0.2)
	led.Color = LED_ON
	led.Material = Enum.Material.Neon
	led.Anchored = true
	led.CanCollide = false
	led.CanQuery = false
	led.CastShadow = false
	led.Position = base + Vector3.new(0, 0.8, 0.7)
	led.Parent = box

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CutPrompt"
	prompt.ActionText = "Cut the feed"
	prompt.ObjectText = "Camera box"
	prompt.HoldDuration = HOLD_TIME
	prompt.RequiresLineOfSight = false
	prompt.Parent = box
	prompt.Triggered:Connect(function(player)
		cut(player, camera)
	end)

	boxes[camera] = { led = led, prompt = prompt }
	box.Parent = camera.Parent
end

local function resetAll()
	for _, camera in CollectionService:GetTagged("CameraPart") do
		restore(camera :: BasePart)
	end
	table.clear(readyAt)
end

function CameraSabotage.Start()
	local function add(camera: Instance)
		addBox(camera :: BasePart)
	end
	CollectionService:GetInstanceAddedSignal("CameraPart"):Connect(add)
	for _, camera in CollectionService:GetTagged("CameraPart") do
		add(camera)
	end

	workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
		if workspace:GetAttribute("RoundState") ~= "InGame" then
			resetAll()
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		readyAt[player] = nil
	end)
end

return CameraSabotage
