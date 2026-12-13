--!strict
-- Locks each role's perspective: guards in first person while the match is being played, thieves and spectators in third.
-- A guard is third person until the breach cutscene is over (IntroCutscene sets the player attribute "IntroPlaying") and
-- again the instant the round ends. Nobody else is restricted.

local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")

local THIEF_MIN_ZOOM, THIEF_MAX_ZOOM = 10, 16 -- studs; anything over 0.5 rules out first person

local PUSH_OUT_TIME = 0.2 -- seconds the minimum zoom is held to move a camera out of first person

local player = Players.LocalPlayer
local pushingUntil = 0

local function setZoomRange(min: number, max: number)
	player.CameraMinZoomDistance = 0.5 -- the engine rejects a minimum above the maximum, so widen first
	player.CameraMaxZoomDistance = max
	player.CameraMinZoomDistance = min
end

local update: () -> ()
function update()
	local role = player.Team and player.Team.Name
	local playing = workspace:GetAttribute("RoundState") == "InGame" and not player:GetAttribute("IntroPlaying")
	if role == "Guards" and playing then
		setZoomRange(0.5, THIEF_MAX_ZOOM) -- the lock can't go closer than the minimum
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	elseif role or player:GetAttribute("Spectating") then
		player.CameraMode = Enum.CameraMode.Classic
		setZoomRange(THIEF_MIN_ZOOM, THIEF_MAX_ZOOM)
	elseif player.CameraMode == Enum.CameraMode.LockFirstPerson or os.clock() < pushingUntil then
		-- A guard sent straight to the lobby: a camera let out of first person stays zoomed right in unless a minimum
		-- pushes it out, and the camera scripts need a moment to see that minimum.
		if os.clock() >= pushingUntil then
			pushingUntil = os.clock() + PUSH_OUT_TIME
			task.delay(PUSH_OUT_TIME, update)
		end
		player.CameraMode = Enum.CameraMode.Classic
		setZoomRange(THIEF_MIN_ZOOM, THIEF_MAX_ZOOM)
	else
		player.CameraMode = StarterPlayer.CameraMode
		setZoomRange(StarterPlayer.CameraMinZoomDistance, StarterPlayer.CameraMaxZoomDistance)
	end
end

player:GetPropertyChangedSignal("Team"):Connect(update)
player:GetAttributeChangedSignal("Spectating"):Connect(update)
player:GetAttributeChangedSignal("IntroPlaying"):Connect(update)
workspace:GetAttributeChangedSignal("RoundState"):Connect(update)
update()
