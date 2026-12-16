--!strict
-- Reward moments in a round (T188): a thief's pickup pops a "+$1,000" that rises and fades, with a tick that gets higher
-- for each pickup in a row (a combo), and getting out with loot pops a bigger "ESCAPED +$..." with a brighter sound.
-- Each lasts about a second, sits low on the screen away from the objectives, and is quiet, so no footstep or alarm is
-- covered. The round summary has the others (count-up, wins in a row, new best: SummaryController).
-- It reads player attribute "CarryValue" and workspace "MoneyEscaped" and "RoundState" (docs/CONTRACTS.md).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Loot = require(ReplicatedStorage:WaitForChild("Loot"))
local SoundBank = require(ReplicatedStorage:WaitForChild("SoundBank"))

local localPlayer = Players.LocalPlayer

local COMBO_SECONDS = 8 -- a pickup this soon after the last one adds to the combo
local MAX_COMBO_STEPS = 6 -- the tick stops rising after this many
local PAIR_SECONDS = 0.6 -- how close the bag emptying and MoneyEscaped rising must be to count as an escape
local GOLD = Color3.fromRGB(255, 208, 108)
local GREEN = Color3.fromRGB(90, 230, 120)

local gui = Instance.new("ScreenGui")
gui.Name = "RewardFeel"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 54 -- under the head-start countdown
gui.Parent = localPlayer:WaitForChild("PlayerGui")

-- A line of text that rises a little and fades. `size` is the biggest text size in pixels.
local function pop(text: string, color: Color3, size: number)
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.7)
	label.Size = UDim2.fromScale(0.5, 0.08)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Parent = gui
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Parent = label
	local grow = Instance.new("UIScale")
	grow.Scale = 0.6
	grow.Parent = label
	TweenService:Create(grow, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	local fade = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.25, function()
		TweenService:Create(label, fade, { Position = UDim2.fromScale(0.5, 0.62), TextTransparency = 1 }):Play()
		TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	end)
	task.delay(1.2, function()
		label:Destroy()
	end)
end

local function inGame(): boolean
	return workspace:GetAttribute("RoundState") == "InGame"
end

local lastValue = 0 -- what the bag held at the last change
local combo = 0
local lastPickupAt = -math.huge
local lastEscaped = workspace:GetAttribute("MoneyEscaped") or 0
local emptiedAt, emptiedValue = -math.huge, 0
local escapedAt, escapedGain = -math.huge, 0
local shown = false -- the pair of events has been shown as an escape

local function showEscape(value: number)
	shown = true
	combo = 0
	pop(`ESCAPED  +{Loot.money(value)}`, GREEN, 44)
	SoundBank.PlayOnce("RewardCash", SoundService)
end

-- The bag emptied and the escaped total rose at nearly the same time: this player got out with it (in either order)
local function checkEscape()
	if not shown and emptiedValue > 0 and escapedGain > 0 and math.abs(emptiedAt - escapedAt) < PAIR_SECONDS then
		showEscape(emptiedValue)
	end
end

local function onCarry()
	local value = localPlayer:GetAttribute("CarryValue") or 0
	if value > lastValue and inGame() then
		local now = os.clock()
		combo = if now - lastPickupAt < COMBO_SECONDS then combo + 1 else 1
		lastPickupAt = now
		pop(`+{Loot.money(value - lastValue)}`, GOLD, 34)
		local tick = SoundBank.PlayOnce("RewardPop", SoundService)
		tick.PlaybackSpeed = 1 + 0.1 * math.min(combo - 1, MAX_COMBO_STEPS)
	elseif value == 0 and lastValue > 0 then
		emptiedAt, emptiedValue, shown = os.clock(), lastValue, false
		checkEscape()
	end
	lastValue = value
end

local function onEscaped()
	local total = workspace:GetAttribute("MoneyEscaped") or 0
	if total > lastEscaped then
		escapedAt, escapedGain, shown = os.clock(), total - lastEscaped, false
		checkEscape()
	end
	lastEscaped = total
end

localPlayer:GetAttributeChangedSignal("CarryValue"):Connect(onCarry)
workspace:GetAttributeChangedSignal("MoneyEscaped"):Connect(onEscaped)
workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
	combo, lastPickupAt = 0, -math.huge
end)
