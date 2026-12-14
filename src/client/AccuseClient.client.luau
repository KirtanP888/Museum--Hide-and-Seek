--!strict
-- The guard's accuse button: the key or gamepad button (ReplicatedStorage.AccuseInput) or a tap asks the server to judge
-- the figure in front (AccuseService), and its answer shows for a few seconds. Shown to guards while the round runs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local input = ReplicatedStorage:WaitForChild("AccuseInput") :: InputContext
local action = input:WaitForChild("Accuse") :: InputAction
local remote = ReplicatedStorage:WaitForChild("Accuse") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "Accuse"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = localPlayer:WaitForChild("PlayerGui")

local function style(label: TextLabel | TextButton)
	label.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	label.BackgroundTransparency = 0.15
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromRGB(240, 240, 245)
	label.TextWrapped = true
	label.AnchorPoint = Vector2.new(1, 1)
	label.Parent = gui
	Instance.new("UICorner", label).CornerRadius = UDim.new(0, 8)
end

local button = Instance.new("TextButton")
button.Position = UDim2.new(1, -16, 1, -150) -- above the jump button on a phone
button.Size = UDim2.fromOffset(150, 44)
button.TextSize = 15
style(button)

local answer = Instance.new("TextLabel")
answer.Position = UDim2.new(1, -16, 1, -202)
answer.Size = UDim2.fromOffset(240, 46)
answer.TextSize = 14
answer.Visible = false
style(answer)

local function update()
	local left = localPlayer:GetAttribute("Accusations")
	local guarding = typeof(left) == "number" and workspace:GetAttribute("RoundState") == "InGame"
	gui.Enabled = guarding and not localPlayer:GetAttribute("TabletOpen") -- it would cover the tablet's room list
	input.Enabled = guarding and not localPlayer:GetAttribute("TabletOpen") -- B is the tablet's alarm
	if guarding then
		local keys = UserInputService.PreferredInput
		local hint = if keys == Enum.PreferredInput.Touch
			then ""
			else ` [{(
				action:WaitForChild(
					if keys == Enum.PreferredInput.Gamepad then "Gamepad" else "Keyboard"
				) :: InputBinding
			).KeyCode.Name}]`
		button.Text = `ACCUSE{hint}\n{left} left`
		button.TextTransparency = if left == 0 then 0.5 else 0
		-- On a phone the usual place is under the minimap: move beside the touch RUN button (TouchControls), and above
		-- Roblox's tool slots, which reach about 105 px up from the bottom and were covering both guard buttons.
		-- The RUN button sits 124 px from the right edge on a phone and 190 px on a tablet (TouchControls), 66 px wide step.
		local touch = keys == Enum.PreferredInput.Touch
		local viewport = (workspace.CurrentCamera :: Camera).ViewportSize
		local right = if math.min(viewport.X, viewport.Y) <= 500 then 190 else 256
		button.Position = if touch then UDim2.new(1, -right, 1, -116) else UDim2.new(1, -16, 1, -150)
		answer.Position = if touch then UDim2.new(1, -right, 1, -172) else UDim2.new(1, -16, 1, -202)
	end
end

local function send()
	remote:FireServer()
end

action.Pressed:Connect(send)
button.Activated:Connect(send)

local shown = 0
remote.OnClientEvent:Connect(function(text: string)
	shown += 1
	local mine = shown
	answer.Text = text
	answer.Visible = true
	task.delay(3.5, function()
		if shown == mine then
			answer.Visible = false
		end
	end)
end)

localPlayer:GetAttributeChangedSignal("Accusations"):Connect(update)
localPlayer:GetAttributeChangedSignal("TabletOpen"):Connect(update)
workspace:GetAttributeChangedSignal("RoundState"):Connect(update)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
update()
