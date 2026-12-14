--!strict
-- The guard's power button, beside the accuse button: it shows what their lobby choice does and when it is ready. The
-- key or gamepad button (ReplicatedStorage.PowerInput) or a tap asks the server to use Flood or Focus (GuardPowers).
-- It also draws the thieves a Fast Alarm marked, through walls.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(ReplicatedStorage:WaitForChild("Keys"))

local NAMES = { WideBeam = "FLOOD", Spotlight = "FOCUS" }

local localPlayer = Players.LocalPlayer
local input = ReplicatedStorage:WaitForChild("PowerInput") :: InputContext
local action = input:WaitForChild("Power") :: InputAction
local remote = ReplicatedStorage:WaitForChild("GuardPower") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "GuardPower"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = localPlayer:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.AnchorPoint = Vector2.new(1, 1)
button.Size = UDim2.fromOffset(150, 44)
button.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
button.BackgroundTransparency = 0.15
button.Font = Enum.Font.GothamBold
button.TextColor3 = Color3.fromRGB(255, 205, 70)
button.TextSize = 15
button.TextWrapped = true
button.Parent = gui
Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)

local function secondsUntil(at: any): number
	return math.ceil((at or 0) - workspace:GetServerTimeNow())
end

local function caption(): string
	local loadout = localPlayer:GetAttribute("GuardLoadout") or "WideBeam"
	if loadout == "MotionSensor" then
		return `SENSORS\n{localPlayer:GetAttribute("SensorsPlaced") or 0} of 3 placed`
	elseif loadout == "FastAlarm" then
		local wait = secondsUntil(workspace:GetAttribute("AlarmReadyAt"))
		return `FAST ALARM\n{if wait > 0 then `{wait}s` else "ready on tablet"}`
	end
	local wait = secondsUntil(localPlayer:GetAttribute("PowerReadyAt"))
	if wait > 0 then
		return `{NAMES[loadout]}\n{wait}s`
	end
	local key = if Keys.Device() == "Touch" then "" else ` [{Keys.Get("PowerInput", "Power")}]`
	return `{NAMES[loadout]}{key}\nready`
end

local function update()
	local team = localPlayer.Team
	local guarding = team ~= nil and team.Name == "Guards" and workspace:GetAttribute("RoundState") == "InGame"
	gui.Enabled = guarding and not localPlayer:GetAttribute("TabletOpen")
	input.Enabled = gui.Enabled
	if gui.Enabled then
		button.Text = caption()
		-- Beside the accuse button (AccuseClient): above it is the minimap on a short screen.
		-- On a touch screen it sits 8 px past the accuse button's 150 px: 348 px from the right on a phone, 414 on a tablet.
		local viewport = (workspace.CurrentCamera :: Camera).ViewportSize
		local right = if math.min(viewport.X, viewport.Y) <= 500 then 348 else 414
		button.Position = if Keys.Device() == "Touch"
			then UDim2.new(1, -right, 1, -116)
			else UDim2.new(1, -174, 1, -150)
	end
end

local function send()
	remote:FireServer()
end

action.Pressed:Connect(send)
button.Activated:Connect(send)

remote.OnClientEvent:Connect(function(marked: { Model }, seconds: number)
	for _, body in marked do
		local highlight = Instance.new("Highlight")
		highlight.FillColor = Color3.fromRGB(255, 60, 50)
		highlight.FillTransparency = 0.3
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Adornee = body
		highlight.Parent = workspace -- only here, on this client; the tablet the alarm came from hides this gui
		Debris:AddItem(highlight, seconds)
	end
end)

while true do
	update()
	task.wait(0.2)
end
