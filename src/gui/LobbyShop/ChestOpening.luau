--!strict
-- The chest opening: the chest comes to the middle and shakes, a burst of light, a mystery card turns over, and the item is
-- shown. It only plays what the server has already decided and saved, so closing it or leaving part way loses nothing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local StarterPlayer = game:GetService("StarterPlayer")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local CosmeticCatalogue = require(ReplicatedStorage:WaitForChild("CosmeticCatalogue"))
local SoundBank = require(ReplicatedStorage:WaitForChild("SoundBank"))
local Ui = require(ReplicatedStorage:WaitForChild("Ui"))
local Previews = require(script.Parent:WaitForChild("Previews"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local SHAKE_SECONDS = { Common = 1.6, Uncommon = 1.8, Rare = 2.2, Epic = 2.8, Legendary = 3.6 } :: { [string]: number }
-- A rarer item rattles and lands on a higher note
local PITCH = { Common = 0.9, Uncommon = 1, Rare = 1.1, Epic = 1.25, Legendary = 1.4 } :: { [string]: number }

local function play(name: string, pitch: number)
	local sound = SoundBank.Create(name, SoundService)
	sound.PlaybackSpeed *= pitch
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
end

local ChestOpening = {}

local current: (() -> ())? = nil -- closes the one that is showing

local held: { InputContext } = {} -- the player script contexts switched off while this is up

-- Movement and camera input, off while it plays and back after
local function controls(on: boolean)
	if on then
		for _, context in held do
			context.Enabled = true
		end
		table.clear(held)
		return
	end
	-- Roblox's player scripts read these (StarterPlayer.PlayerModule, not the PlayerScripts copy they used to)
	local module = StarterPlayer:FindFirstChild("PlayerModule")
	local contexts = module and module:FindFirstChild("InputContexts")
	for _, name in { "CharacterContext", "CameraContext" } do
		local context = contexts and contexts:FindFirstChild(name)
		if context and context:IsA("InputContext") and context.Enabled then
			context.Enabled = false
			table.insert(held, context)
		end
	end
end

function ChestOpening.Close()
	if current then
		current()
	end
end

-- `result` is the server's: {ItemId, Duplicate, Gems}. `actions` are what the last buttons do; `another` may be nil.
function ChestOpening.Play(
	gui: ScreenGui,
	chestId: string,
	result: any,
	actions: { equip: (id: string) -> (), another: (() -> ())? }
)
	ChestOpening.Close()
	local item = CosmeticCatalogue.Get(result.ItemId)
	if not item then
		return
	end
	local rarity = CosmeticCatalogue.Rarity(item.Rarity)
	local color = if rarity then rarity.Color else Theme.BRASS
	local calm = Players.LocalPlayer:GetAttribute("ReducedMotion") == true

	local overlay = Ui.create("TextButton", {
		Name = "ChestOpening",
		Text = "",
		AutoButtonColor = false,
		Modal = true,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.12,
		ZIndex = 20,
		Selectable = false,
		SelectionGroup = true, -- a gamepad cannot wander to the shop behind
		SelectionBehaviorUp = Enum.SelectionBehavior.Stop,
		SelectionBehaviorDown = Enum.SelectionBehavior.Stop,
		SelectionBehaviorLeft = Enum.SelectionBehavior.Stop,
		SelectionBehaviorRight = Enum.SelectionBehavior.Stop,
		Parent = gui,
	})
	local before = GuiService.SelectedObject -- what the gamepad was on, to go back to
	local stage = Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromScale(0.5, 0.5),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundTransparency = 1,
		Parent = overlay,
	})
	local chest = Previews.Chest(chestId)
	chest.Size = UDim2.fromScale(1, 1)
	chest.BackgroundTransparency = 1
	chest.Parent = stage

	local skipped, closed = false, false
	controls(false)
	local skip = Theme.button(overlay, "Skip", Theme.STONE)
	skip.AnchorPoint = Vector2.new(1, 1)
	skip.Position = UDim2.fromScale(0.97, 0.95)
	skip.Size = UDim2.fromScale(0.14, 0.08)
	Ui.create("UISizeConstraint", { MinSize = Vector2.new(64, 44), Parent = skip })
	skip.Activated:Connect(function()
		skipped = true
	end)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = skip
	end

	current = function()
		if closed then
			return
		end
		closed = true
		current = nil
		controls(true)
		overlay:Destroy()
		GuiService.SelectedObject = if before and before:IsDescendantOf(gui) then before else nil
	end
	-- Out of the lobby: the animation goes, the item stays
	local moved = Players.LocalPlayer:GetPropertyChangedSignal("Team"):Connect(ChestOpening.Close)
	overlay.Destroying:Connect(function()
		moved:Disconnect()
		controls(true) -- also when the whole screen is rebuilt under it
	end)

	-- Waits `seconds` unless Skip is pressed, calling `each` with the fraction done
	local function wait(seconds: number, each: ((number) -> ())?)
		local start = os.clock()
		while not skipped and not closed and os.clock() - start < seconds do
			if each then
				each((os.clock() - start) / seconds)
			end
			RunService.RenderStepped:Wait()
		end
	end

	local rattled = 0
	wait(if calm then 0.6 else SHAKE_SECONDS[item.Rarity or "Common"], function(done)
		if not calm then
			stage.Rotation = math.sin(os.clock() * 38) * 9 * done * done
		end
		if done * 6 > rattled then
			rattled += 1
			play("FlashlightClick", PITCH[item.Rarity or "Common"])
		end
	end)
	if closed then
		return
	end
	stage.Rotation = 0
	chest:Destroy()

	local burst = Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.2, 0.2),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.2,
		Parent = stage,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = burst })
	TweenService:Create(burst, TweenInfo.new(0.5), { Size = UDim2.fromScale(2, 2), BackgroundTransparency = 1 }):Play()

	-- The mystery card grows, then turns over
	local card = Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.2, 0.3),
		BackgroundColor3 = Theme.FELT,
		BorderSizePixel = 0,
		Parent = stage,
	})
	Ui.create("UIStroke", { Color = color, Thickness = 4, Parent = card })
	local mark = Theme.text(card, {
		Size = UDim2.fromScale(1, 1),
		Text = "?",
		FontFace = Theme.TITLE,
		MaxTextSize = 96,
	})
	TweenService:Create(card, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Size = UDim2.fromScale(0.8, 1.05) }):Play()
	wait(0.9)
	TweenService:Create(card, TweenInfo.new(0.15), { Size = UDim2.fromScale(0, 1.05) }):Play()
	wait(0.16)
	if closed then
		return
	end

	mark:Destroy()
	card.BackgroundColor3 = Theme.CREAM
	local preview = Previews.Item(item)
	preview.Position = UDim2.fromScale(0.08, 0.05)
	preview.Size = UDim2.fromScale(0.84, 0.6)
	preview.Parent = card
	Theme.text(card, {
		Position = UDim2.fromScale(0.05, 0.67),
		Size = UDim2.fromScale(0.9, 0.13),
		Text = item.Name,
		FontFace = Theme.TITLE,
		TextColor3 = Theme.INK,
		MaxTextSize = 30,
	})
	Theme.text(card, {
		Position = UDim2.fromScale(0.05, 0.81),
		Size = UDim2.fromScale(0.9, 0.1),
		Text = string.upper(item.Rarity or ""),
		TextColor3 = color:Lerp(Theme.INK, 0.35),
		MaxTextSize = 20,
	})
	TweenService:Create(card, TweenInfo.new(0.2), { Size = UDim2.fromScale(0.8, 1.05) }):Play()
	play("PoseSettle", PITCH[item.Rarity or "Common"])
	skip:Destroy()

	Theme.text(overlay, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.71),
		Size = UDim2.fromScale(0.8, 0.07),
		Text = if result.Duplicate then `Already owned: +{result.Gems} Gems` else "New for your collection",
		TextColor3 = Theme.CREAM,
		MaxTextSize = 24,
	})

	local row = Ui.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.81),
		Size = UDim2.fromScale(0.7, 0.1),
		BackgroundTransparency = 1,
		Parent = overlay,
	})
	Ui.create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0.02, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	Ui.create("UISizeConstraint", { MinSize = Vector2.new(0, 44), Parent = row })
	local first: TextButton? = nil
	local function action(order: number, label: string, tint: Color3, run: () -> ())
		local button = Theme.button(row, label, tint)
		button.LayoutOrder = order
		button.Size = UDim2.fromScale(0.3, 1)
		button.Activated:Connect(function()
			ChestOpening.Close()
			run()
		end)
		first = first or button
	end
	if not result.Duplicate then
		action(1, "Equip now", Theme.BOTTLE, function()
			actions.equip(item.Id)
		end)
	end
	if actions.another then
		action(2, "Open another", Theme.OXBLOOD, actions.another)
	end
	action(3, "Close", Theme.STONE, function() end)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = first
	end
end

return ChestOpening
