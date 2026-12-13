--!strict
-- The lobby's cosmetic shop: outfits, flashlight skins, ghost flair, game passes and Coin Packs (see CosmeticCatalogue).
-- It only exists in the lobby: the SHOP button hides, and the panel closes, as soon as the player is on a team, is a
-- spectating ghost or the intro cutscene starts. The server checks every purchase again (MonetizationService), so this only
-- draws the state it reads from the player attributes and sends requests. Sizes are scale-based, with size and text
-- constraints so buttons stay at least 44 px for a thumb on a phone.
-- The QUESTS button (with a badge counting finished quests) opens the same panel on its Quests tab: the Starter quest in
-- progress, then today's three daily quests, each with a progress bar and a CLAIM button. The server decides what pays.

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local CosmeticCatalogue = require(ReplicatedStorage:WaitForChild("CosmeticCatalogue"))
local Keys = require(ReplicatedStorage:WaitForChild("Keys"))
local Previews = require(script.Parent:WaitForChild("Previews"))
local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

local PANEL = Color3.fromRGB(17, 22, 33)
local ROW = Color3.fromRGB(30, 38, 54)
local GOLD = Color3.fromRGB(212, 175, 85)
local TEXT = Color3.fromRGB(226, 228, 232)
local MUTED = Color3.fromRGB(150, 156, 168)
local GREEN = Color3.fromRGB(70, 150, 96)
local BLUE = Color3.fromRGB(58, 98, 160)
local GREY = Color3.fromRGB(62, 68, 82)
local FONT = Font.new("rbxasset://fonts/families/Roboto.json", Enum.FontWeight.Medium)
local TOUCH = Vector2.new(70, 44) -- smallest a button gets, in pixels

local TABS = {
	{ name = "Outfits", category = "Outfit" },
	{ name = "Flashlights", category = "Flashlight" },
	{ name = "Ghost Flair", category = "Flair" },
	{ name = "Passes", category = nil },
	{ name = "Quests", category = nil },
}

local gui = script.Parent :: ScreenGui
local player = Players.LocalPlayer
local buy = ReplicatedStorage:WaitForChild("BuyCosmetic") :: RemoteFunction
local equip = ReplicatedStorage:WaitForChild("EquipCosmetic") :: RemoteFunction
local claimQuest = ReplicatedStorage:WaitForChild(Keys.Quest.Remote) :: RemoteFunction
local openRemote = ReplicatedStorage:WaitForChild("OpenShop") :: RemoteEvent

local QUESTS_TAB = #TABS
local tab = 1
local shownTab = tab -- the tab the list is scrolled for
local busy = false

-- Building blocks ------------------------------------------------------------------------------------------------

local function text(parent: Instance, properties: { [string]: any }): TextLabel
	local maxSize = properties.MaxTextSize or 22 -- not a TextLabel property: it goes on the constraint
	properties.MaxTextSize = nil
	properties.Parent = parent
	properties.BackgroundTransparency = 1
	properties.FontFace = FONT
	properties.TextColor3 = properties.TextColor3 or TEXT
	properties.TextScaled = true
	local label = Ui.create("TextLabel", properties)
	Ui.create("UITextSizeConstraint", { MinTextSize = 8, MaxTextSize = maxSize, Parent = label })
	return label
end

local function button(parent: Instance, label: string, color: Color3): TextButton
	local result = Ui.create("TextButton", {
		Text = label,
		FontFace = FONT,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		BackgroundColor3 = color,
		AutoButtonColor = true,
		Parent = parent,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 8), Parent = result })
	Ui.create("UISizeConstraint", { MinSize = TOUCH, Parent = result })
	Ui.create("UITextSizeConstraint", { MinTextSize = 8, MaxTextSize = 20, Parent = result })
	Ui.create("UIPadding", {
		PaddingLeft = UDim.new(0.06, 0),
		PaddingRight = UDim.new(0.06, 0),
		PaddingTop = UDim.new(0.12, 0),
		PaddingBottom = UDim.new(0.12, 0),
		Parent = result,
	})
	return result
end

-- The SHOP button, always on screen in the lobby
local toggle = button(gui, "SHOP", GOLD)
toggle.Name = "ShopToggle"
toggle.TextColor3 = Color3.fromRGB(20, 20, 24)
toggle.Position = UDim2.fromScale(0.012, 0.6)
toggle.Size = UDim2.fromScale(0.09, 0.08)
toggle.Visible = false

-- The QUESTS button, under SHOP, with a red badge when something is ready to claim
local questToggle = button(gui, "QUESTS", GREEN)
questToggle.Name = "QuestToggle"
questToggle.Size = UDim2.fromScale(0.09, 0.08)
questToggle.Visible = false
-- Under SHOP, except on a phone, where the smallest button size leaves no room there above the movement stick:
-- then beside it
local function placeQuestToggle()
	local small = toggle.AbsoluteSize.Y > gui.AbsoluteSize.Y * 0.1 - 4 -- the two are 0.1 of the screen apart
	questToggle.Position = if small
		then UDim2.new(0.012, toggle.AbsoluteSize.X + 8, 0.6, 0)
		else UDim2.fromScale(0.012, 0.7)
end
toggle:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeQuestToggle)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeQuestToggle)
placeQuestToggle()
local badge = Ui.create("Frame", {
	Name = "Badge",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromScale(0.32, 0.5),
	BackgroundColor3 = Color3.fromRGB(215, 60, 60),
	BorderSizePixel = 0,
	Visible = false,
	Parent = questToggle,
})
Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = badge })
Ui.create("UIAspectRatioConstraint", { AspectRatio = 1, Parent = badge })
Ui.create("UISizeConstraint", { MinSize = Vector2.new(22, 22), Parent = badge })
local badgeCount =
	text(badge, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, MaxTextSize = 16 })

-- The panel
local panel = Ui.create("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.92, 0.92),
	BackgroundColor3 = PANEL,
	BorderSizePixel = 0,
	Visible = false,
	Parent = gui,
})
Ui.create("UICorner", { CornerRadius = UDim.new(0, 12), Parent = panel })
Ui.create("UIStroke", { Color = GOLD, Thickness = 2, Parent = panel })
Ui.create("UIAspectRatioConstraint", { AspectRatio = 1.6, Parent = panel })
Ui.create("UISizeConstraint", { MaxSize = Vector2.new(920, 575), MinSize = Vector2.new(300, 190), Parent = panel })

local coins = text(panel, {
	Position = UDim2.fromScale(0.03, 0.025),
	Size = UDim2.fromScale(0.4, 0.09),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = GOLD,
	MaxTextSize = 26,
})
local close = button(panel, "X", GREY)
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.fromScale(0.975, 0.025)
close.Size = UDim2.fromScale(0.07, 0.1)

local tabButtons: { TextButton } = {}
for i, entry in TABS do
	local tabButton = button(panel, entry.name, GREY)
	tabButton.Position = UDim2.fromScale(0.03 + (i - 1) * 0.189, 0.14)
	tabButton.Size = UDim2.fromScale(0.18, 0.095)
	tabButtons[i] = tabButton
end

local list = Ui.create("ScrollingFrame", {
	Position = UDim2.fromScale(0.03, 0.26),
	Size = UDim2.fromScale(0.94, 0.6),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = panel,
})
Ui.create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

-- On a small screen the X and the tabs stay at their smallest button size, so what is under them moves down
local function fitPanel()
	local height = panel.AbsoluteSize.Y
	local tabTop = math.max(height * 0.14, height * 0.025 + close.AbsoluteSize.Y + 4)
	local listTop = math.max(height * 0.26, tabTop + tabButtons[1].AbsoluteSize.Y + 4)
	for i, tabButton in tabButtons do
		tabButton.Position = UDim2.new(0.03 + (i - 1) * 0.189, 0, 0, tabTop)
	end
	list.Position = UDim2.new(0.03, 0, 0, listTop)
	list.Size = UDim2.new(0.94, 0, 0.86, -listTop)
end
for _, part in { panel, close, tabButtons[1] } :: { GuiObject } do
	part:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPanel)
end
fitPanel()
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	player:SetAttribute("ShopOpen", panel.Visible)
end)

local message = text(panel, {
	Position = UDim2.fromScale(0.03, 0.88),
	Size = UDim2.fromScale(0.94, 0.08),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = MUTED,
	MaxTextSize = 18,
})

-- State ----------------------------------------------------------------------------------------------------------

-- In the lobby: no team, not a spectating ghost, and the intro cutscene is not playing.
local function canShop(): boolean
	return player.Team == nil
		and player:GetAttribute("Spectating") ~= true
		and workspace:GetAttribute("RoundState") ~= "Cutscene"
end

local function getOwned(): { [string]: boolean }
	local owned = {}
	local raw = player:GetAttribute("OwnedCosmetics")
	if typeof(raw) == "string" then
		local ok, ids = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok and typeof(ids) == "table" then
			for _, id in ids do
				owned[id] = true
			end
		end
	end
	return owned
end

local function say(value: string)
	message.Text = value
end

-- Rows -----------------------------------------------------------------------------------------------------------

local order = 0

local function row(title: string, subtitle: string, preview: ViewportFrame): (Frame, TextButton)
	order += 1
	local frame = Ui.create("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0.34, 0),
		BackgroundColor3 = ROW,
		BorderSizePixel = 0,
		Parent = list,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 8), Parent = frame })
	Ui.create("UISizeConstraint", { MinSize = Vector2.new(0, 72), Parent = frame })
	preview.AnchorPoint = Vector2.new(0, 0.5)
	preview.Position = UDim2.fromScale(0.012, 0.5)
	preview.Size = UDim2.fromScale(0.92, 0.92)
	preview.SizeConstraint = Enum.SizeConstraint.RelativeYY
	preview.Parent = frame
	text(frame, {
		Position = UDim2.fromScale(0.19, 0.08),
		Size = UDim2.fromScale(0.48, 0.42),
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	text(frame, {
		Position = UDim2.fromScale(0.19, 0.5),
		Size = UDim2.fromScale(0.48, 0.38),
		Text = subtitle,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = MUTED,
		MaxTextSize = 16,
	})
	local action = button(frame, "", GREY)
	action.AnchorPoint = Vector2.new(1, 0.5)
	action.Position = UDim2.fromScale(0.985, 0.5)
	action.Size = UDim2.fromScale(0.27, 0.66)
	return frame, action
end

local function request(remote: RemoteFunction, id: string)
	if busy then
		return
	end
	busy = true
	local ok, _, reply = pcall(function()
		return remote:InvokeServer(id)
	end)
	busy = false
	say(if ok and typeof(reply) == "string" then reply else "Something went wrong, try again")
end

local function cosmeticRow(item: CosmeticCatalogue.Item, owned: { [string]: boolean })
	local isOwned = item.Default == true or owned[item.Id] == true
	local equippedId = player:GetAttribute(`Equipped{item.Category}`)
	local _, action = row(item.Name, item.Description, Previews.Item(item))
	if equippedId == item.Id then
		action.Text, action.BackgroundColor3 = "Equipped", GREEN
		action.AutoButtonColor = false
	elseif isOwned then
		action.Text, action.BackgroundColor3 = "Equip", BLUE
		action.Activated:Connect(function()
			request(equip, item.Id)
		end)
	elseif item.VipOnly and not player:GetAttribute("HasVIP") then
		action.Text, action.BackgroundColor3 = "VIP only", GREY
		action.Activated:Connect(function()
			say("This item needs the VIP pass (Passes tab)")
		end)
	else
		action.Text, action.BackgroundColor3 = `Buy {item.Price}`, GOLD
		action.TextColor3 = Color3.fromRGB(20, 20, 24)
		action.Activated:Connect(function()
			request(buy, item.Id)
		end)
	end
end

local function heading(value: string)
	order += 1
	text(list, {
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0.1),
		Text = value,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = GOLD,
		MaxTextSize = 20,
	})
end

local function passesTab()
	heading("Game passes")
	for _, pass in CosmeticCatalogue.Passes do
		local _, action = row(pass.Name, pass.Description, Previews.Pass(pass.Key))
		if player:GetAttribute(`Has{pass.Key}`) then
			action.Text, action.BackgroundColor3 = "Owned", GREEN
			action.AutoButtonColor = false
		elseif pass.GamePassId == 0 then
			action.Text = "Soon" -- no id pasted into CosmeticCatalogue yet
		else
			action.Text, action.BackgroundColor3 = "Get", BLUE
			action.Activated:Connect(function()
				MarketplaceService:PromptGamePassPurchase(player, pass.GamePassId)
			end)
		end
	end
	heading("Token Packs")
	for _, pack in CosmeticCatalogue.CoinPacks do
		local _, action = row(pack.Name, `{pack.Coins} Tokens`, Previews.Pack(pack.Key))
		if pack.ProductId == 0 then
			action.Text = "Soon"
		else
			action.Text, action.BackgroundColor3 = "Buy", BLUE
			action.Activated:Connect(function()
				MarketplaceService:PromptProductPurchase(player, pack.ProductId)
			end)
		end
	end
end

local function getQuests(): any
	local raw = player:GetAttribute(Keys.Quest.Attribute)
	local ok, view = pcall(HttpService.JSONDecode, HttpService, if typeof(raw) == "string" then raw else "{}")
	return if ok and typeof(view) == "table" then view else {}
end

-- One quest: its text, a progress bar and a button (green CLAIM when finished).
local function questRow(entry: any)
	order += 1
	local frame = Ui.create("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0.3, 0),
		BackgroundColor3 = ROW,
		BorderSizePixel = 0,
		Parent = list,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 8), Parent = frame })
	Ui.create("UISizeConstraint", { MinSize = Vector2.new(0, 64), Parent = frame })
	text(frame, {
		Position = UDim2.fromScale(0.03, 0.08),
		Size = UDim2.fromScale(0.66, 0.38),
		Text = entry.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local track = Ui.create("Frame", {
		Position = UDim2.fromScale(0.03, 0.54),
		Size = UDim2.fromScale(0.5, 0.16),
		BackgroundColor3 = GREY,
		BorderSizePixel = 0,
		Parent = frame,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = track })
	local fill = Ui.create("Frame", {
		Size = UDim2.fromScale(math.clamp(entry.progress / entry.goal, 0, 1), 1),
		BackgroundColor3 = if entry.ready or entry.claimed then GREEN else GOLD,
		BorderSizePixel = 0,
		Parent = track,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = fill })
	text(frame, {
		Position = UDim2.fromScale(0.55, 0.46),
		Size = UDim2.fromScale(0.15, 0.32),
		Text = `{entry.progress} / {entry.goal}`,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = MUTED,
		MaxTextSize = 16,
	})
	text(frame, {
		Position = UDim2.fromScale(0.03, 0.74),
		Size = UDim2.fromScale(0.6, 0.2),
		Text = `Reward: {entry.reward} Tokens`,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = GOLD,
		MaxTextSize = 14,
	})
	local action = button(frame, "", GREY)
	action.AnchorPoint = Vector2.new(1, 0.5)
	action.Position = UDim2.fromScale(0.985, 0.5)
	action.Size = UDim2.fromScale(0.25, 0.66)
	if entry.ready then
		action.Text, action.BackgroundColor3 = "CLAIM", GREEN
		action.Activated:Connect(function()
			request(claimQuest, entry.id)
		end)
	else
		action.Text = if entry.claimed then "Claimed" else "Locked"
		action.AutoButtonColor = false
	end
end

local function questsTab()
	local view = getQuests()
	if view.starter then
		heading(`Starter quest {view.step} of 3`)
		questRow(view.starter)
	else
		heading("Starter quests complete!")
	end
	heading("Daily quests (new ones at midnight UTC)")
	for _, entry in view.daily or {} do
		questRow(entry)
	end
end

local function render()
	for _, child in list:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	order = 0
	coins.Text = `Tokens: {player:GetAttribute("Coins") or 0}`
	for i, tabButton in tabButtons do
		tabButton.BackgroundColor3 = if i == tab then GOLD else GREY
		tabButton.TextColor3 = if i == tab then Color3.fromRGB(20, 20, 24) else Color3.new(1, 1, 1)
	end
	if player:GetAttribute("DataReady") == false then
		say("Your saved data couldn't load, so the shop is closed for you this session")
		return
	end
	local category = TABS[tab].category
	if shownTab ~= tab then
		shownTab = tab
		list.CanvasPosition = Vector2.zero
	end
	if category then
		local owned = getOwned()
		for _, item in CosmeticCatalogue.Items do
			if item.Category == category then
				cosmeticRow(item, owned)
			end
		end
	elseif tab == QUESTS_TAB then
		questsTab()
	else
		passesTab()
	end
end

local function refresh()
	local allowed = canShop()
	toggle.Visible = allowed
	questToggle.Visible = allowed
	local ready = if allowed then getQuests().ready or 0 else 0
	badge.Visible = ready > 0
	badgeCount.Text = tostring(ready)
	if not allowed then
		panel.Visible = false
	elseif panel.Visible then
		render()
	end
end

local function setOpen(open: boolean, openTab: number?)
	panel.Visible = open and canShop()
	tab = if panel.Visible and openTab then openTab else tab
	if panel.Visible then
		say("")
		render()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = tabButtons[tab] -- so the pad can move around the shop
		end
	elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
		GuiService.SelectedObject = nil
	end
end

-- Wiring ---------------------------------------------------------------------------------------------------------

toggle.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
questToggle.Activated:Connect(function()
	setOpen(not (panel.Visible and tab == QUESTS_TAB), QUESTS_TAB)
end)
close.Activated:Connect(function()
	setOpen(false)
end)
for i, tabButton in tabButtons do
	tabButton.Activated:Connect(function()
		tab = i
		say("")
		render()
	end)
end
openRemote.OnClientEvent:Connect(function()
	setOpen(true)
end)

player:GetPropertyChangedSignal("Team"):Connect(refresh)
workspace:GetAttributeChangedSignal("RoundState"):Connect(refresh)
for _, attribute in
	{
		"Spectating",
		"Coins",
		"OwnedCosmetics",
		"EquippedOutfit",
		"EquippedFlashlight",
		"EquippedFlair",
		"HasVIP",
		"Has2xCoins",
		"DataReady",
		Keys.Quest.Attribute,
	}
do
	player:GetAttributeChangedSignal(attribute):Connect(refresh)
end
refresh()
