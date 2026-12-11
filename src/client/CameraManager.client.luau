--!strict
-- Locks each role's perspective: guards in first person, thieves and spectators in third. Nobody else is restricted.

local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")

local THIEF_MIN_ZOOM, THIEF_MAX_ZOOM = 10, 16 -- studs; anything over 0.5 rules out first person

local player = Players.LocalPlayer

local function setZoomRange(min: number, max: number)
	player.CameraMinZoomDistance = 0.5 -- the engine rejects a minimum above the maximum, so widen first
	player.CameraMaxZoomDistance = max
	player.CameraMinZoomDistance = min
end

local function update()
	local role = player.Team and player.Team.Name
	if role == "Guards" then
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	elseif role == "Thieves" or player:GetAttribute("Spectating") then
		player.CameraMode = Enum.CameraMode.Classic
		setZoomRange(THIEF_MIN_ZOOM, THIEF_MAX_ZOOM)
	else
		player.CameraMode = StarterPlayer.CameraMode
		setZoomRange(StarterPlayer.CameraMinZoomDistance, StarterPlayer.CameraMaxZoomDistance)
	end
end

player:GetPropertyChangedSignal("Team"):Connect(update)
player:GetAttributeChangedSignal("Spectating"):Connect(update)
update()
