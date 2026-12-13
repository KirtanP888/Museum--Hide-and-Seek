--!strict
-- The lobby's cosmetic shop: outfits, flashlight skins, ghost flair, game passes and Coin Packs (see CosmeticCatalogue).
-- It only exists in the lobby: the SHOP button hides, and the panel closes, as soon as the player is on a team, is a
-- spectating ghost or the intro cutscene starts. The server checks every purchase again (MonetizationService), so this only
-- draws the state it reads from the player attributes and sends requests. Sizes are scale-based, with size and text
-- constraints so buttons stay at least 44 px for a thumb on a phone.

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local CosmeticCatalogue = require(ReplicatedStorage:WaitForChild("CosmeticCatalogue"))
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
	{ name = "Daily", category = nil },
}

local gui = script.Parent :: ScreenGui
local player = Players.LocalPlayer
local buy = ReplicatedStorage:WaitForChild("BuyCosmetic") :: RemoteFunction
local equip = ReplicatedStorage:WaitForChild("EquipCosmetic") :: RemoteFunction
local openRemote = ReplicatedStorage:WaitForChild("OpenShop") :: RemoteEvent

local tab = 1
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
toggle.AnchorPoint = Vector2.new(0, 0.5)
toggle.Position = UDim2.fromScale(0.012, 0.64)
toggle.Size = UDim2.fromScale(0.09, 0.08)
toggle.Visible = false

-- The panel
local panel = Ui.create("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.86, 0.86),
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

local function row(title: string, subtitle: string, swatch: Color3?): (Frame, TextButton)
	order += 1
	local frame = Ui.create("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0.3, 0),
		BackgroundColor3 = ROW,
		BorderSizePixel = 0,
		Parent = list,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 8), Parent = frame })
	Ui.create("UISizeConstraint", { MinSize = Vector2.new(0, 56), Parent = frame })
	if swatch then
		local box = Ui.create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0.02, 0.5),
			Size = UDim2.fromScale(0.12, 0.7),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundColor3 = swatch,
			BorderSizePixel = 0,
			Parent = frame,
		})
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 8), Parent = box })
		Ui.create("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.7, Parent = box })
	end
	text(frame, {
		Position = UDim2.fromScale(0.16, 0.08),
		Size = UDim2.fromScale(0.5, 0.42),
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	text(frame, {
		Position = UDim2.fromScale(0.16, 0.5),
		Size = UDim2.fromScale(0.5, 0.38),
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
	local _, action = row(item.Name, item.Description, item.Color)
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
		local _, action = row(pass.Name, pass.Description, GOLD)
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
		local _, action = row(pack.Name, `{pack.Coins} Tokens`, GOLD)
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

local function dailyTab()
	heading("Today's challenges (new ones at midnight UTC)")
	local raw = player:GetAttribute("Challenges")
	local ok, rows = pcall(HttpService.JSONDecode, HttpService, if typeof(raw) == "string" then raw else "[]")
	for _, entry in if ok then rows else {} do
		local _, action = row(entry.text, `Pays {entry.reward} Tokens`, GOLD)
		action.AutoButtonColor = false
		if entry.done then
			action.Text, action.BackgroundColor3 = "Done", GREEN
		else
			action.Text = `{entry.progress} / {entry.goal}`
		end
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
	if category then
		local owned = getOwned()
		for _, item in CosmeticCatalogue.Items do
			if item.Category == category then
				cosmeticRow(item, owned)
			end
		end
	elseif TABS[tab].name == "Daily" then
		dailyTab()
	else
		passesTab()
	end
end

local function refresh()
	local allowed = canShop()
	toggle.Visible = allowed
	if not allowed then
		panel.Visible = false
	elseif panel.Visible then
		render()
	end
end

local function setOpen(open: boolean)
	panel.Visible = open and canShop()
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
		"Challenges",
	}
do
	player:GetAttributeChangedSignal(attribute):Connect(refresh)
end
refresh()
