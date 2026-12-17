--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local SoundBank = require(ReplicatedStorage.SoundBank)

local gui = Instance.new("ScreenGui")
gui.Name = "CatchNotice"
gui.ResetOnSpawn = false
gui.DisplayOrder = 80
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local active: TextLabel? = nil
local remote = ReplicatedStorage:WaitForChild("CatchNotice") :: RemoteEvent
remote.OnClientEvent:Connect(function(isGuard: boolean?, by: string, thief: string)
	if active then
		active:Destroy()
	end
	local label = Instance.new("TextLabel")
	active = label
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.32)
	label.Size = UDim2.fromScale(0.78, 0.095)
	local size = Instance.new("UISizeConstraint")
	size.MaxSize = Vector2.new(430, 50)
	size.Parent = label
	label.BackgroundColor3 = Color3.fromRGB(15, 34, 52) -- the shop's sapphire felt
	label.TextColor3 = if isGuard
		then Color3.fromRGB(255, 222, 134)
		elseif isGuard == false then Color3.fromRGB(255, 167, 146)
		else Color3.fromRGB(255, 247, 224)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 23
	cap.Parent = label
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = label
	local rule = Instance.new("UIStroke")
	rule.Color = label.TextColor3
	rule.Thickness = 2
	rule.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rule.Parent = label
	label.Text = if isGuard
		then `You caught {thief}`
		elseif isGuard == false then `CAUGHT by {by}`
		else `{if by == "a guard" then "A guard" else by} caught {thief}`
	label.Parent = gui
	TweenService:Create(label, TweenInfo.new(0.18), { Position = UDim2.fromScale(0.5, 0.28) }):Play()
	task.delay(1.85, function()
		if active ~= label then
			return
		end
		local fade =
			TweenService:Create(label, TweenInfo.new(0.22), { TextTransparency = 1, BackgroundTransparency = 1 })
		TweenService:Create(rule, TweenInfo.new(0.22), { Transparency = 1 }):Play()
		fade:Play()
		fade.Completed:Wait()
		if active == label then
			active = nil
			label:Destroy()
		end
	end)
	SoundBank.PlayOnce("PoseSettle", SoundService)
end)
