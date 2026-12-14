--!strict
-- On-screen buttons for touch screens, for the actions that otherwise need a key or a gamepad button. Each one is an
-- extra InputBinding on the same input action, so the game handles it exactly like the key. Prompts (steal, smuggle,
-- take over), the accuse button, the tablet and the minimap are already tappable.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

-- In a band beside the jump button, under the minimap.
local SIZE = Vector2.new(60, 44)
local GAP = Vector2.new(6, 12)
local BOTTOM = 70 -- clear of the thief's stamina and pose line

local Keys = require(ReplicatedStorage:WaitForChild("Keys"))

local localPlayer = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "TouchControls"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.DisplayOrder = 2
gui.Parent = localPlayer:WaitForChild("PlayerGui")

type Group = "Run" | "Blend" | "Posed" | "Spectate"
local buttons: { { button: TextButton, group: Group, column: number } } = {}

-- `column` counts leftwards from the jump button and `row` up from BOTTOM.
local function add(context: string, action: string, group: Group, column: number, row: number)
	local button = Instance.new("TextButton")
	button.Name = action
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, 0, 1, -BOTTOM - row * (SIZE.Y + GAP.Y))
	button.Size = UDim2.fromOffset(SIZE.X, SIZE.Y)
	button.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	button.BackgroundTransparency = 0.25
	button.Font = Enum.Font.GothamBold
	button.TextSize = 15
	button.TextColor3 = Color3.fromRGB(240, 240, 245)
	button.Text = Keys.TOUCH[action]
	button.Visible = false
	button.Parent = gui
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 10)

	local binding = Instance.new("InputBinding")
	binding.Name = "Touch"
	binding.UIButton = button
	binding.Parent = ReplicatedStorage:WaitForChild(context):WaitForChild(action)
	table.insert(buttons, { button = button, group = group, column = column })
end

add("MovementInput", "Sprint", "Run", 0, 0)
add("MovementInput", "Camouflage", "Blend", 1, 0)
add("TauntInput", "Taunt", "Posed", 2, 0)
add("ThiefInput", "TurnRight", "Posed", 1, 1)
add("ThiefInput", "TurnLeft", "Posed", 2, 1)
add("ThiefInput", "NextPose", "Posed", 0, 1) -- keep the middle clear for the ring
add("SpectateInput", "Ping", "Spectate", 0, 0)
add("SpectateInput", "Mischief", "Spectate", 1, 0)

RunService.Heartbeat:Connect(function()
	gui.Enabled = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		and not localPlayer:GetAttribute("TabletOpen")
		and not localPlayer:GetAttribute("IntroPlaying")
		and not localPlayer:GetAttribute("Revealing")
	if not gui.Enabled then
		return
	end
	local inGame = workspace:GetAttribute("RoundState") == "InGame"
	local team = localPlayer.Team
	local thief = inGame and team ~= nil and team.Name == "Thieves"
	local guard = inGame and team ~= nil and team.Name == "Guards"
	local character = localPlayer.Character
	local posed = thief and character ~= nil and character:GetAttribute("Pose") ~= nil
	local shown: { [Group]: boolean } = {
		Run = thief or guard,
		Blend = thief,
		Posed = posed,
		Spectate = inGame and localPlayer:GetAttribute("Spectating") == true,
	}
	-- Roblox's jump button is bigger, and further from the corner, on a tablet.
	local viewport = (workspace.CurrentCamera :: Camera).ViewportSize
	local right = if math.min(viewport.X, viewport.Y) <= 500 then 124 else 190
	for _, entry in buttons do
		if entry.button.Name == "Camouflage" then
			entry.button.Text = if posed then "STOP" else Keys.TOUCH.Camouflage -- the same button steps out
		end
		entry.button.Visible = shown[entry.group]
		local position = entry.button.Position
		entry.button.Position = UDim2.new(1, -right - entry.column * (SIZE.X + GAP.X), 1, position.Y.Offset)
	end
end)
