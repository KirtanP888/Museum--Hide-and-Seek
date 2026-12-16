--!strict
-- The thieves' head start (T181). When a round begins the guards stand still for RoundRules.HEAD_START seconds (the
-- server holds them: ThiefController, FlashlightService, AccuseService, GuardPowers, all reading the workspace attribute
-- "GuardsHeldUntil", a server time). A guard sees a big 3, 2, 1, GO; a thief sees a short note that the guards are held.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local RoundRules = require(ReplicatedStorage:WaitForChild("RoundRules"))
local SoundBank = require(ReplicatedStorage:WaitForChild("SoundBank"))

local localPlayer = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "HeadStart"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 55
gui.Parent = localPlayer:WaitForChild("PlayerGui")

local function createLabel(position: UDim2, size: UDim2, maxSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = position
	label.Size = size
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 208, 108) -- brass, like the guard's role card
	label.Visible = false
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = label
	label.Parent = gui
	return label
end
local big = createLabel(UDim2.fromScale(0.5, 0.4), UDim2.fromScale(0.5, 0.3), 160)
local note = createLabel(UDim2.fromScale(0.5, 0.18), UDim2.fromScale(0.8, 0.07), 28)
note.TextColor3 = Color3.fromRGB(110, 190, 255) -- sapphire, like the thief's

local function play(name: string)
	SoundBank.PlayOnce(name, SoundService)
end

-- A number or GO pops in, then settles.
local function pop(text: string, color: Color3)
	big.Text = text
	big.TextColor3 = color
	big.TextTransparency = 0
	big.Visible = true
	big.Rotation = 0
	big.Size = UDim2.fromScale(0.7, 0.4)
	TweenService:Create(big, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(0.5, 0.3),
	}):Play()
end

local run = 0

local function start(heldUntil: number)
	local team = localPlayer.Team
	if not team or workspace:GetAttribute("RoundState") ~= "InGame" then
		return
	end
	run += 1
	local mine = run
	local guard = team.Name == "Guards"
	local shown = 0
	while run == mine and RoundRules.GuardsHeld(heldUntil, workspace:GetServerTimeNow()) do
		local seconds = math.ceil(heldUntil - workspace:GetServerTimeNow())
		if seconds ~= shown then
			shown = seconds
			if guard then
				pop(tostring(seconds), Color3.fromRGB(255, 208, 108))
				play("CountdownTick")
			else
				note.Text = `HEAD START! The guards are frozen for {seconds}`
				note.Visible = true
			end
		end
		task.wait(0.05)
	end
	if run ~= mine then
		return
	end
	note.Visible = false
	if guard then
		pop("GO!", Color3.fromRGB(120, 235, 140))
		play("CountdownGo")
		task.wait(0.7)
		if run == mine then
			TweenService:Create(big, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			task.wait(0.3)
			if run == mine then
				big.Visible = false
			end
		end
	end
end

local function onChanged()
	local heldUntil = workspace:GetAttribute("GuardsHeldUntil")
	if typeof(heldUntil) == "number" and RoundRules.GuardsHeld(heldUntil, workspace:GetServerTimeNow()) then
		start(heldUntil)
	elseif heldUntil == nil then
		run += 1 -- the round ended or restarted: drop any countdown
		big.Visible = false
		note.Visible = false
	end
end

workspace:GetAttributeChangedSignal("GuardsHeldUntil"):Connect(onChanged)
task.defer(onChanged)
