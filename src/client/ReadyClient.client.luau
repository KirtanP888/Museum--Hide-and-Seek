--!strict
-- The lobby's Ready button, during the intermission: press it (or R, or X on a gamepad) to say you are ready to start.
-- It shows how many are ready and, once enough are, the countdown. The server decides when the round starts (ReadyService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local SetReady = ReplicatedStorage:WaitForChild("SetReady") :: RemoteEvent
local localPlayer = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "ReadyUp"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = localPlayer:WaitForChild("PlayerGui")

local status = Instance.new("TextLabel")
status.AnchorPoint = Vector2.new(0.5, 1)
status.Position = UDim2.fromScale(0.5, 0.86)
status.Size = UDim2.fromOffset(420, 26)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.fromRGB(240, 235, 215)
status.Font = Enum.Font.GothamBold
status.TextScaled = true
status.Parent = gui

local button = Instance.new("TextButton")
button.AnchorPoint = Vector2.new(0.5, 1)
button.Position = UDim2.fromScale(0.5, 0.94)
button.Size = UDim2.fromOffset(300, 44)
button.BorderSizePixel = 0
button.Font = Enum.Font.GothamBold
button.TextScaled = true
button.TextColor3 = Color3.fromRGB(255, 255, 255)
button.Parent = gui

local function toggle()
	if gui.Enabled then
		SetReady:FireServer(not localPlayer:GetAttribute("Ready"))
	end
end

local function refresh()
	local lobby = workspace:GetAttribute("RoundState") == "Intermission" and localPlayer.Team == nil
	gui.Enabled = lobby
	if not lobby then
		return
	end
	local ready = localPlayer:GetAttribute("Ready") == true
	button.Text = if ready then "READY  (press to undo)" else "PRESS TO READY UP"
	button.BackgroundColor3 = if ready then Color3.fromRGB(60, 140, 90) else Color3.fromRGB(70, 74, 92)
	local ends = workspace:GetAttribute("ReadyEndsAt")
	if type(ends) == "number" then
		status.Text = `Starting in {math.max(0, math.ceil(ends - workspace:GetServerTimeNow()))}s`
	else
		local count, total = 0, 0
		for _, player in Players:GetPlayers() do
			total += 1
			if player:GetAttribute("Ready") then
				count += 1
			end
		end
		status.Text = `{count}/{total} ready`
	end
end

button.Activated:Connect(toggle)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and (input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.ButtonX) then
		toggle()
	end
end)

task.spawn(function()
	while true do
		refresh()
		task.wait(0.2)
	end
end)
