--!strict
-- The lobby's cosmetic shop (see CosmeticCatalogue and ChestCatalogue): a Featured tab for bundles and limited offers, a
-- tab of cards for each kind of cosmetic, the chests with their odds, game passes and Gem Packs, and the quests.
-- It only exists in the lobby: the buttons hide, and the panel closes, as soon as the player is on a team, is a spectating
-- ghost or the intro cutscene starts. The server checks every purchase again (MonetizationService), so this only draws the
-- state it reads from the player attributes and sends requests. Sizes keep buttons at least 44 px for a thumb on a phone.
-- The REWARDS button (with a badge counting what is ready to claim) opens the same panel on its Rewards tab: the daily login
-- reward (seven days, T168), the Starter quest in progress, then today's three daily quests, each with a progress bar and a
-- CLAIM button, then the seven weekly quests (T175: Gems, a chest or a cosmetic). The server decides what pays.
-- EMOTE plays the equipped lobby emote.

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local ChestCatalogue = require(ReplicatedStorage:WaitForChild("ChestCatalogue"))
local CosmeticCatalogue = require(ReplicatedStorage:WaitForChild("CosmeticCatalogue"))
local DailyRewards = require(ReplicatedStorage:WaitForChild("DailyRewards"))
local Keys = require(ReplicatedStorage:WaitForChild("Keys"))
local ChestOpening = require(script.Parent:WaitForChild("ChestOpening"))
local Previews = require(script.Parent:WaitForChild("Previews"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Ui = require(ReplicatedStorage:WaitForChild("Ui"))

local ROBUX = utf8.char(0xE002) -- the Robux mark in Roblox's fonts
local GEM = "💎"

local TABS = {
	{ name = "Featured" },
	{ name = "Outfits", category = "Outfit" },
	{ name = "Flashlights", category = "Flashlight" },
	{ name = "Ghost Flair", category = "Flair" },
	{ name = "Lobby Hats", category = "Hat" },
	{ name = "Trails", category = "Trail" },
	{ name = "Emotes", category = "Emote" },
	{ name = "Chests" },
	{ name = "Passes & Gems" },
	{ name = "Rewards" },
}
local FEATURED_TAB, CHESTS_TAB, PASSES_TAB, QUESTS_TAB = 1, #TABS - 2, #TABS - 1, #TABS

local gui = script.Parent :: ScreenGui
local player = Players.LocalPlayer
local buy = ReplicatedStorage:WaitForChild("BuyCosmetic") :: RemoteFunction
local buyBundle = ReplicatedStorage:WaitForChild("BuyBundle") :: RemoteFunction
local equip = ReplicatedStorage:WaitForChild("EquipCosmetic") :: RemoteFunction
local openChest = ReplicatedStorage:WaitForChild("OpenChest") :: RemoteFunction
local chestResult = ReplicatedStorage:WaitForChild("ChestResult") :: RemoteEvent
local setGuarantee = ReplicatedStorage:WaitForChild("SetGuarantee") :: RemoteEvent
local playEmote = ReplicatedStorage:WaitForChild("PlayEmote") :: RemoteEvent
local claimQuest = ReplicatedStorage:WaitForChild(Keys.Quest.Remote) :: RemoteFunction
local claimDaily = ReplicatedStorage:WaitForChild("DailyClaim") :: RemoteFunction
local openRemote = ReplicatedStorage:WaitForChild("OpenShop") :: RemoteEvent

local tab = FEATURED_TAB
local shownTab = tab -- the tab the content is scrolled for
local oddsFor: string? = nil -- the chest whose odds are showing
local busy = false

-- The buttons that are always on screen in the lobby -------------------------------------------------------------

local toggle = Theme.button(gui, "SHOP", Theme.OXBLOOD)
toggle.Name = "ShopToggle"
toggle.Position = UDim2.fromScale(0.012, 0.6)
toggle.Size = UDim2.fromScale(0.09, 0.08)
toggle.Visible = false

-- The REWARDS button, under SHOP, with a red badge when something is ready to claim
local questToggle = Theme.button(gui, "REWARDS", Theme.BOTTLE)
questToggle.Name = "QuestToggle"
questToggle.Size = UDim2.fromScale(0.09, 0.08)
questToggle.Visible = false
local emoteButton = Theme.button(gui, "EMOTE", Theme.NAVY)
emoteButton.Name = "EmoteButton"
emoteButton.Size = UDim2.fromScale(0.09, 0.08)
emoteButton.Visible = false
-- INVITE opens Roblox's own friend list to invite to this server; ReferralService pays the Gems (T167)
local inviteButton = Theme.button(gui, "INVITE", Color3.fromRGB(150, 104, 24))
inviteButton.Name = "InviteButton"
inviteButton.Size = UDim2.fromScale(0.09, 0.08)
inviteButton.Visible = false
-- One under the other down the left edge. On a phone (touch, or a screen so small that the buttons hit their smallest size) the
-- column starts higher up, under Roblox's own top-left icons, so it stays above the movement stick and out of the view (T171).
local function placeToggles()
	local small = toggle.AbsoluteSize.Y > gui.AbsoluteSize.Y * 0.1 - 4 -- the buttons are 0.1 of the screen apart
	if small or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) then
		local step = toggle.AbsoluteSize.Y + 6
		for i, button in { inviteButton, toggle, questToggle, emoteButton } do
			button.Position = UDim2.new(0.012, 0, 0.1, (i - 1) * step)
		end
	else
		inviteButton.Position = UDim2.fromScale(0.012, 0.5)
		toggle.Position = UDim2.fromScale(0.012, 0.6)
		questToggle.Position = UDim2.fromScale(0.012, 0.7)
		emoteButton.Position = UDim2.fromScale(0.012, 0.8)
	end
end
toggle:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeToggles)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeToggles)
placeToggles()
local badge = Ui.create("Frame", {
	Name = "Badge",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromScale(0.32, 0.5),
	BackgroundColor3 = Color3.fromRGB(190, 52, 52),
	BorderSizePixel = 0,
	Visible = false,
	Parent = questToggle,
})
Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = badge })
Ui.create("UIAspectRatioConstraint", { AspectRatio = 1, Parent = badge })
Ui.create("UISizeConstraint", { MinSize = Vector2.new(22, 22), Parent = badge })
local badgeCount =
	Theme.text(badge, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, MaxTextSize = 16 })

-- The panel ------------------------------------------------------------------------------------------------------

local panel = Ui.create("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.94, 0.92),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Visible = false,
	Parent = gui,
})
Theme.rule(panel, 3)
Ui.create("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(40, 64, 108), Color3.fromRGB(16, 28, 54)),
	Rotation = 90,
	Parent = panel,
})
Ui.create("UICorner", { CornerRadius = UDim.new(0.03, 0), Parent = panel })
Ui.create("UISizeConstraint", { MaxSize = Vector2.new(980, 640), Parent = panel })

local header = Ui.create("Frame", {
	Size = UDim2.new(1, 0, 0, 52),
	BackgroundColor3 = Theme.FELT_DARK,
	BorderSizePixel = 0,
	Parent = panel,
})
Ui.create("UICorner", { CornerRadius = UDim.new(0.16, 0), Parent = header })
Ui.create("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(44, 70, 116), Color3.fromRGB(20, 36, 70)),
	Rotation = 12,
	Parent = header,
})
header.BackgroundColor3 = Color3.new(1, 1, 1)
Theme.text(header, {
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.new(0.45, -12, 1, -16),
	Text = "GIFT SHOP",
	FontFace = Theme.SERIF,
	TextColor3 = Theme.BRASS,
	TextXAlignment = Enum.TextXAlignment.Left,
	MaxTextSize = 38,
	Stroke = 3,
})
local balance = Theme.text(header, {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -84, 0.5, 0),
	Size = UDim2.fromOffset(200, 34),
	BackgroundTransparency = 0,
	BackgroundColor3 = Color3.fromRGB(14, 28, 56),
	TextColor3 = Theme.BRASS,
	TextXAlignment = Enum.TextXAlignment.Center,
	MaxTextSize = 22,
	Stroke = 1.5,
})
Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = balance })
Theme.rule(balance, 2)
local close = Theme.button(header, "X", Theme.OXBLOOD)
close.AnchorPoint = Vector2.new(1, 0.5)
close.Position = UDim2.new(1, -6, 0.5, 0)
close.Size = UDim2.fromOffset(64, 44)
Ui.create("Frame", { -- a brass rule under the header
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.new(1, 0, 0, 2),
	BackgroundColor3 = Theme.BRASS,
	BorderSizePixel = 0,
	Parent = header,
})

local function scroller(position: UDim2, size: UDim2): ScrollingFrame
	local frame = Ui.create("ScrollingFrame", {
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Theme.BRASS,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = false, -- a gamepad goes straight to the buttons in it
		Parent = panel,
	})
	Ui.create("UIPadding", {
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 8),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
		Parent = frame,
	})
	return frame
end

local sidebar = scroller(UDim2.fromOffset(4, 56), UDim2.new(0.19, 0, 1, -92))
local content = scroller(UDim2.new(0.19, 10, 0, 56), UDim2.new(0.81, -14, 1, -92))
Ui.create("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sidebar })
Ui.create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = content })

local tabButtons: { TextButton } = {}
for i, entry in TABS do
	local tabButton = Theme.button(sidebar, entry.name, Theme.FELT_DARK)
	tabButton.LayoutOrder = i
	tabButton.Size = UDim2.new(1, 0, 0, 44)
	tabButtons[i] = tabButton
end

local message = Theme.text(panel, {
	Position = UDim2.new(0, 12, 1, -30),
	Size = UDim2.new(1, -24, 0, 24),
	TextXAlignment = Enum.TextXAlignment.Left,
	MaxTextSize = 17,
})

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	player:SetAttribute("ShopOpen", panel.Visible)
	if panel.Visible then
		toggle.Visible, questToggle.Visible, emoteButton.Visible, inviteButton.Visible = false, false, false, false
	end
end)

-- State ----------------------------------------------------------------------------------------------------------

-- The lobby stands at z 600; the museum and its car park end by z 350. After a round the teams are cleared a moment before the
-- new character is placed in the lobby, so the buttons wait for the character itself to be there (T174).
local LOBBY_FROM_Z = 450
local function inLobby(): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and root.Position.Z > LOBBY_FROM_Z
end

-- In the lobby: no team, not a spectating ghost, the character is in the lobby and the intro cutscene is not playing.
local function canShop(): boolean
	return player.Team == nil
		and player:GetAttribute("Spectating") ~= true
		and workspace:GetAttribute("RoundState") ~= "Cutscene"
		and inLobby()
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
	for _, item in CosmeticCatalogue.ShopItems do
		if item.Default then
			owned[item.Id] = true
		end
	end
	return owned
end

local function say(value: string)
	message.Text = value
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

-- "2d 4h" or "35 min" until `endsAt`, by the server's clock.
local function timeLeft(endsAt: number): string
	local left = math.max(0, endsAt - workspace:GetServerTimeNow())
	if left >= 86400 then
		return `{left // 86400}d {left % 86400 // 3600}h left`
	elseif left >= 3600 then
		return `{left // 3600}h {left % 3600 // 60}m left`
	end
	return `{math.ceil(left / 60)} min left`
end

-- Pieces ---------------------------------------------------------------------------------------------------------

local order = 0

local function nextOrder(): number
	order += 1
	return order
end

local function heading(value: string)
	Theme.ribbon(
		content,
		value,
		nextOrder(),
		math.clamp(#value * 12 + 40, 140, math.max(content.AbsoluteSize.X - 16, 140))
	)
end

local function note(value: string)
	Theme.text(content, {
		LayoutOrder = nextOrder(),
		Size = UDim2.new(1, 0, 0, 40),
		Text = value,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 17,
	})
end

-- A phone held sideways shows little more than one card, so a tab's first heading is left out there (the tab names it)
local function compact(): boolean
	return content.AbsoluteSize.Y < 300
end

local function tabTitle(value: string)
	if not compact() then
		heading(value)
	end
end

-- A grid of cards `height` tall. Returns a function that adds one and gives back its card.
local function grid(height: number, featured: boolean?): () -> Frame
	local holder = Ui.create("Frame", {
		LayoutOrder = nextOrder(),
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = content,
	})
	local width = math.max(content.AbsoluteSize.X - 16, 200)
	-- A card is never taller than what shows, so its buttons are not below the fold
	height = math.min(height, math.max(content.AbsoluteSize.Y - 12, 200))
	local columns = math.clamp(width // 160, if width < 270 then 1 else 2, 5)
	if featured and columns > 1 then
		-- The four featured pieces fit in one row or two complete pairs.
		columns = if width >= 520 then 4 else 2
		height = math.min(height, math.max(content.AbsoluteSize.Y - 16, 192))
	end
	Ui.create("UIGridLayout", {
		CellSize = UDim2.fromOffset((width - (columns - 1) * 10) // columns, height),
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = holder,
	})
	local count = 0
	return function(): Frame
		count += 1
		local cell =
			Ui.create("Frame", { LayoutOrder = count, BackgroundTransparency = 1, Size = UDim2.new(), Parent = holder })
		return Theme.card(cell, count)
	end
end

-- The picture, name and line under it that every card starts with; `foot` pixels are left below for buttons.
local function face(
	card: Frame,
	preview: ViewportFrame,
	title: string,
	line: string,
	color: Color3?,
	foot: number
): TextLabel
	preview.Position = UDim2.fromOffset(6, 6)
	preview.Size = UDim2.new(1, -12, 1, -(foot + 56))
	preview.BackgroundColor3 = Color3.new(1, 1, 1) -- a light well behind the picture, like the crates in the reference
	preview.BackgroundTransparency = 0.78
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 8), Parent = preview })
	preview.Parent = card
	Theme.text(card, {
		Position = UDim2.new(0, 6, 1, -(foot + 48)),
		Size = UDim2.new(1, -12, 0, 22),
		Text = title,
		FontFace = Theme.TITLE,
		TextColor3 = Color3.new(1, 1, 1),
		MaxTextSize = 17,
		Stroke = 2,
	})
	return Theme.text(card, {
		Position = UDim2.new(0, 6, 1, -(foot + 25)),
		Size = UDim2.new(1, -12, 0, 20),
		Text = line,
		TextColor3 = if color then color:Lerp(Color3.new(1, 1, 1), 0.55) else Color3.new(1, 1, 1),
		MaxTextSize = 15,
		Stroke = 1.5,
	})
end

-- A card's button, `rise` buttons above the bottom one. With no `run` it is only a label of the state.
local function action(card: Frame, label: string, tint: Color3, run: (() -> ())?, rise: number?)
	local button = Theme.button(card, label, tint)
	button.Position = UDim2.new(0, 6, 1, -50 - (rise or 0) * 48)
	button.Size = UDim2.new(1, -12, 0, 44)
	if run then
		button.Activated:Connect(run)
	else
		button.AutoButtonColor = false
	end
end

local function robuxAction(card: Frame, productId: number?, rise: number?)
	if not productId or productId == 0 then
		action(card, "Soon", Theme.STONE, nil, rise) -- no id pasted into the catalogue yet
	else
		action(card, `Buy {ROBUX}`, Theme.NAVY, function()
			MarketplaceService:PromptProductPurchase(player, productId)
		end, rise)
	end
end

local function itemCard(add: () -> Frame, item: CosmeticCatalogue.Item, owned: { [string]: boolean })
	local card = add()
	local rarity = CosmeticCatalogue.Rarity(item.Rarity)
	local line = if rarity then rarity.Name else item.Description
	local robuxOnly = item.Price == 0 and item.ProductId ~= nil
	if item.EndsAt then
		line = `{line} · {timeLeft(item.EndsAt)}`
	end
	local label = face(card, Previews.Item(item), item.Name, line, if rarity then rarity.Color else nil, 56)
	if robuxOnly then
		-- Keep the badge out of the 3D preview, including on compact cards.
		label.Name = "RobuxOnly"
		label.Text = if compact() then "ROBUX ONLY" else ` {line} · ROBUX ONLY `
		label.FontFace = Theme.TITLE
		label.TextColor3 = Theme.CREAM
		label.BackgroundTransparency = 0
		label.BackgroundColor3 = Theme.NAVY
		Instance.new("UICorner", label).CornerRadius = UDim.new(0.3, 0)
	end
	if player:GetAttribute(`Equipped{item.Category}`) == item.Id then
		action(card, "Equipped", Theme.BOTTLE)
	elseif owned[item.Id] then
		action(card, "Equip", Theme.NAVY, function()
			request(equip, item.Id)
		end)
	elseif not CosmeticCatalogue.IsOpen(item, workspace:GetServerTimeNow()) then
		action(card, "Locked", Theme.STONE)
	elseif robuxOnly and item.ProductId == 0 then
		action(card, "Off sale", Theme.STONE)
	elseif item.Price <= 0 then
		robuxAction(card, item.ProductId)
	elseif item.VipOnly and not player:GetAttribute("HasVIP") then
		action(card, "VIP only", Theme.STONE, function()
			say("This item needs the VIP pass (Passes & Gems tab)")
		end)
	else
		action(card, `{GEM} {item.Price}`, Theme.BOTTLE, function()
			request(buy, item.Id)
		end)
	end
end

local function bundleCard(add: () -> Frame, bundle: CosmeticCatalogue.Bundle, owned: { [string]: boolean })
	local card = add()
	local names, missing = {}, false
	local lead: CosmeticCatalogue.Item? = nil
	for _, id in bundle.ItemIds do
		local item = CosmeticCatalogue.Get(id) :: CosmeticCatalogue.Item
		table.insert(names, item.Name)
		missing = missing or not owned[id]
		lead = lead or item
	end
	local line = if bundle.EndsAt then timeLeft(bundle.EndsAt) else table.concat(names, ", ")
	if bundle.Gems then
		line = `{GEM} {bundle.Gems} + {line}`
	end
	face(card, Previews.Item(lead :: CosmeticCatalogue.Item), `{bundle.Name} bundle`, line, nil, 104)
	if not missing then
		action(card, "Owned", Theme.BOTTLE)
		return
	end
	if bundle.GemPrice then
		action(card, `{GEM} {bundle.GemPrice}`, Theme.OXBLOOD, function()
			request(buyBundle, bundle.Id)
		end, 1)
	end
	robuxAction(card, bundle.ProductId)
end

-- Chests ---------------------------------------------------------------------------------------------------------

local render: () -> ()

local showResult: (chestId: string, result: any) -> ()

local function open(chest: ChestCatalogue.Chest)
	if busy then
		return
	end
	busy = true
	local ok, success, reply, result = pcall(function()
		return openChest:InvokeServer(chest.Id)
	end)
	busy = false
	say(if ok and typeof(reply) == "string" then reply else "Something went wrong, try again")
	if ok and success and result then
		showResult(chest.Id, result)
	end
end

function showResult(chestId: string, result: any)
	local chest = ChestCatalogue.Get(chestId)
	ChestOpening.Play(gui, chestId, result, {
		equip = function(id: string)
			request(equip, id)
		end,
		another = if chest and chest.Price > 0
			then function()
				open(chest)
			end
			else nil,
	})
end

local function chestCard(add: () -> Frame, chest: ChestCatalogue.Chest)
	local card = add()
	face(card, Previews.Chest(chest.Id), chest.Name, "A random cosmetic", nil, 104)
	action(card, "See odds", Theme.NAVY, function()
		oddsFor = chest.Id
		render()
	end, 1)
	if chest.Price > 0 then
		action(card, `Open {GEM} {chest.Price}`, Theme.OXBLOOD, function()
			open(chest)
		end)
	else
		robuxAction(card, chest.ProductId)
	end
end

-- Every outcome with its chance, before anything is paid
local function oddsView(chest: ChestCatalogue.Chest)
	local back = Theme.button(content, "◀ Back to chests", Theme.STONE)
	back.LayoutOrder = nextOrder()
	back.Size = UDim2.fromOffset(200, 44)
	back.Activated:Connect(function()
		oddsFor = nil
		render()
	end)
	heading(`{chest.Name}: what can come out`)
	note("A duplicate pays Gems instead. No pity rule: these are the exact chances every time.")
	for _, rarity in CosmeticCatalogue.Rarities do
		local weight = chest.Weights[rarity.Name]
		if weight then
			local pool = ChestCatalogue.Pool(chest, rarity.Name, workspace:GetServerTimeNow())
			heading(`{rarity.Name}: {weight}% · duplicate {GEM} {rarity.Duplicate}`)
			local each = string.format("%.2f", weight / math.max(#pool, 1))
			for _, item in pool do
				Theme.text(content, {
					LayoutOrder = nextOrder(),
					Size = UDim2.new(1, 0, 0, 20),
					Text = `{item.Name} ({CosmeticCatalogue.CategoryTitles[item.Category]}) · {each}%`,
					TextXAlignment = Enum.TextXAlignment.Left,
					MaxTextSize = 16,
				})
			end
		end
	end
end

-- Tabs -----------------------------------------------------------------------------------------------------------

local function featuredTab()
	local owned = getOwned()
	local now = workspace:GetServerTimeNow()
	tabTitle("After hours")
	local add = grid(262, true)
	for _, bundle in CosmeticCatalogue.Bundles do
		if CosmeticCatalogue.IsOpen(bundle, now) then
			bundleCard(add, bundle, owned)
		end
	end
	-- Pair the bundle with this collection on wide and narrow screens.
	for _, id in { "StudioBeret", "SeaGlass", "KilnGlow" } do
		local piece = CosmeticCatalogue.Get(id)
		if piece and CosmeticCatalogue.IsOpen(piece, now) then
			itemCard(add, piece, owned)
		end
	end
	local limited = {}
	for _, item in CosmeticCatalogue.ShopItems do
		if item.EndsAt and CosmeticCatalogue.IsOpen(item, now) then
			table.insert(limited, item)
		end
	end
	if #limited > 0 then
		heading("Here for a short time")
		local more = grid(214)
		for _, item in limited do
			itemCard(more, item, owned)
		end
	end
	heading("The finest pieces")
	local best = grid(214, true)
	for _, item in CosmeticCatalogue.ShopItems do
		if item.Rarity == "Legendary" and CosmeticCatalogue.IsOpen(item, now) then
			itemCard(best, item, owned)
		end
	end
end

local function chestsTab()
	if not player:GetAttribute("ChestsAllowed") then
		note("Chests are not available to your account. Everything in them can also be bought on its own tab.")
		return
	end
	local chest = ChestCatalogue.Get(oddsFor)
	if chest then
		oddsView(chest)
		return
	end
	tabTitle("Chests")
	local add = grid(262)
	for _, entry in ChestCatalogue.Chests do
		chestCard(add, entry)
	end
end

local function passesTab()
	tabTitle("Game passes")
	local add = grid(214)
	for _, pass in CosmeticCatalogue.Passes do
		local card = add()
		face(card, Previews.Pass(pass.Key), pass.Name, pass.Description, nil, 56)
		if player:GetAttribute(`Has{pass.Key}`) then
			action(card, "Owned", Theme.BOTTLE)
		elseif pass.GamePassId == 0 then
			action(card, "Soon", Theme.STONE)
		else
			action(card, `Get {ROBUX}`, Theme.NAVY, function()
				MarketplaceService:PromptGamePassPurchase(player, pass.GamePassId)
			end)
		end
	end
	if player:GetAttribute("HasRoleGuarantee") then
		heading("Your role (guaranteed when there is room)")
		local row = Ui.create("Frame", {
			LayoutOrder = nextOrder(),
			Size = UDim2.new(1, 0, 0, 44),
			BackgroundTransparency = 1,
			Parent = content,
		})
		Ui.create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = row,
		})
		local chosen = player:GetAttribute("GuaranteeChoice") or "Off"
		for i, choice in { "Guard", "Thief", "Off" } do
			local button = Theme.button(row, choice, if chosen == choice then Theme.BOTTLE else Theme.STONE)
			button.LayoutOrder = i
			button.Size = UDim2.fromScale(0.3, 1)
			button.Activated:Connect(function()
				setGuarantee:FireServer(choice)
			end)
		end
	end
	heading("Gem Packs")
	local packs = grid(214)
	for _, pack in CosmeticCatalogue.CoinPacks do
		local card = packs()
		local line = `{pack.Coins} Gems`
		if pack.Badge then
			line = `{line} · {pack.Badge}`
		end
		face(card, Previews.Pack(pack.Key), pack.Name, line, nil, 56)
		robuxAction(card, pack.ProductId)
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
		BackgroundColor3 = Theme.FELT_DARK,
		BorderSizePixel = 0,
		Parent = content,
	})
	Theme.rule(frame, 2)
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 12), Parent = frame })
	Ui.create("UISizeConstraint", { MinSize = Vector2.new(0, 64), Parent = frame })
	Theme.text(frame, {
		Position = UDim2.fromScale(0.03, 0.08),
		Size = UDim2.fromScale(0.66, 0.38),
		Text = entry.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local track = Ui.create("Frame", {
		Position = UDim2.fromScale(0.03, 0.54),
		Size = UDim2.fromScale(0.5, 0.16),
		BackgroundColor3 = Theme.STONE,
		BorderSizePixel = 0,
		Parent = frame,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = track })
	local fill = Ui.create("Frame", {
		Size = UDim2.fromScale(math.clamp(entry.progress / entry.goal, 0, 1), 1),
		BackgroundColor3 = if entry.ready or entry.claimed then Theme.BOTTLE else Theme.BRASS,
		BorderSizePixel = 0,
		Parent = track,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = fill })
	Theme.text(frame, {
		Position = UDim2.fromScale(0.55, 0.46),
		Size = UDim2.fromScale(0.15, 0.32),
		Text = `{entry.progress} / {entry.goal}`,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.CREAM,
		MaxTextSize = 16,
	})
	Theme.text(frame, {
		Position = UDim2.fromScale(0.03, 0.74),
		Size = UDim2.fromScale(0.6, 0.2),
		Text = if entry.rewardText then `Reward: {entry.rewardText}` else `Reward: {entry.reward} Gems`,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.BRASS,
		MaxTextSize = 14,
	})
	local claim = Theme.button(frame, "", Theme.STONE)
	claim.AnchorPoint = Vector2.new(1, 0.5)
	claim.Position = UDim2.fromScale(0.985, 0.5)
	claim.Size = UDim2.fromScale(0.25, 0.66)
	if entry.ready then
		claim.Text, claim.BackgroundColor3 = "CLAIM", Theme.BOTTLE
		claim.Activated:Connect(function()
			request(claimQuest, entry.id)
		end)
	else
		claim.Text = if entry.claimed then "Claimed" else "Locked"
		claim.AutoButtonColor = false
	end
end

local function getDaily(): any
	local raw = player:GetAttribute("DailyReward")
	local ok, view = pcall(HttpService.JSONDecode, HttpService, if typeof(raw) == "string" then raw else "{}")
	return if ok and typeof(view) == "table" then view else {}
end

-- The daily login reward: the seven days of the ladder (claimed ones green, the one to claim ringed in brass) and a button.
local function dailyCard()
	local view = getDaily()
	local ready, step, done = view.ready == true, view.step or 1, view.done or 0
	order += 1
	local frame = Ui.create("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0.4, 0),
		BackgroundColor3 = Theme.FELT_DARK,
		BorderSizePixel = 0,
		Parent = content,
	})
	Theme.rule(frame, 2)
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 12), Parent = frame })
	Ui.create("UISizeConstraint", { MinSize = Vector2.new(0, 150), Parent = frame })
	local days = Ui.create("Frame", {
		Position = UDim2.fromScale(0.02, 0.06),
		Size = UDim2.fromScale(0.96, 0.6),
		BackgroundTransparency = 1,
		Parent = frame,
	})
	Ui.create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = days,
	})
	for i, reward in DailyRewards.Ladder do
		local tile = Ui.create("Frame", {
			LayoutOrder = i,
			Size = UDim2.new(1 / DailyRewards.CYCLE, -6, 1, 0),
			BackgroundColor3 = if i <= done then Theme.BOTTLE else Theme.FELT,
			BorderSizePixel = 0,
			Parent = days,
		})
		Ui.create("UICorner", { CornerRadius = UDim.new(0.08, 0), Parent = tile })
		if i == step then
			Theme.rule(tile, 3)
		end
		Theme.text(tile, {
			Position = UDim2.fromScale(0.05, 0.06),
			Size = UDim2.fromScale(0.9, 0.25),
			Text = `DAY {i}`,
			FontFace = Theme.TITLE,
			TextColor3 = Theme.BRASS,
			MaxTextSize = 14,
		})
		Theme.text(tile, {
			Position = UDim2.fromScale(0.05, 0.34),
			Size = UDim2.fromScale(0.9, 0.6),
			Text = if i <= done then "✓" else reward.Text,
			TextWrapped = true,
			MaxTextSize = 16,
		})
	end
	Theme.text(frame, {
		Position = UDim2.fromScale(0.03, 0.72),
		Size = UDim2.fromScale(0.62, 0.22),
		Text = if ready
			then `Day {step}: {DailyRewards.Ladder[step].Text}`
			else "Claimed. The next reward is ready at midnight UTC",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.BRASS,
		MaxTextSize = 16,
	})
	local claim = Theme.button(frame, if ready then "CLAIM" else "Claimed", if ready then Theme.BOTTLE else Theme.STONE)
	claim.AnchorPoint = Vector2.new(1, 1)
	claim.Position = UDim2.fromScale(0.985, 0.96)
	claim.Size = UDim2.fromScale(0.28, 0.26)
	if ready then
		claim.Activated:Connect(function()
			request(claimDaily, "daily")
		end)
	else
		claim.AutoButtonColor = false
	end
end

-- Claims every finished quest and today's daily reward, one request at a time, so the server checks each as usual.
local function claimAll()
	if busy then
		return
	end
	busy = true
	local view = getQuests()
	local ready: { { remote: RemoteFunction, id: string } } = {}
	local function add(entry: any)
		if entry and entry.ready then
			table.insert(ready, { remote = claimQuest, id = entry.id })
		end
	end
	add(view.starter)
	for _, list in { view.daily or {}, view.weekly or {} } do
		for _, entry in list do
			add(entry)
		end
	end
	if getDaily().ready == true then
		table.insert(ready, { remote = claimDaily, id = "daily" })
	end
	local claimed, problem = 0, nil
	for _, claim in ready do
		local ok, success, reply = pcall(function()
			return claim.remote:InvokeServer(claim.id)
		end)
		if ok and success then
			claimed += 1
		else
			problem = if ok and typeof(reply) == "string" then reply else "Something went wrong, try again"
		end
	end
	busy = false
	say(problem or `Claimed {claimed} {if claimed == 1 then "reward" else "rewards"}!`)
end

local function claimAllButton()
	local count = (getQuests().ready or 0) + (if getDaily().ready == true then 1 else 0)
	if count == 0 then
		return
	end
	local button = Theme.button(content, `CLAIM ALL ({count})`, Theme.BOTTLE)
	button.LayoutOrder = nextOrder()
	button.Size = UDim2.new(1, -8, 0, 48)
	button.Activated:Connect(claimAll)
end

local function questsTab()
	claimAllButton()
	heading("Daily reward (log in every day)")
	dailyCard()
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
	local weekly = view.weekly or {}
	if #weekly > 0 then
		heading(
			if typeof(view.weekEnds) == "number"
				then `Weekly quests ({timeLeft(view.weekEnds)}, new ones Monday UTC)`
				else "Weekly quests (new ones every Monday UTC)"
		)
		for _, entry in weekly do
			questRow(entry)
		end
	end
end

local function contentButtons(): { GuiObject }
	local found = {}
	for _, child in content:GetDescendants() do
		if child:IsA("GuiButton") then
			table.insert(found, child)
		end
	end
	return found
end

function render()
	local scroll = content.CanvasPosition
	-- The cards are rebuilt, so a gamepad's selection is put back on the button in the same place
	local selected = GuiService.SelectedObject
	local place = if selected then table.find(contentButtons(), selected) else nil
	for _, child in content:GetChildren() do
		if not (child:IsA("UIListLayout") or child:IsA("UIPadding")) then
			child:Destroy()
		end
	end
	order = 0
	balance.Text = `{GEM} {player:GetAttribute("Coins") or 0} Gems`
	for i, tabButton in tabButtons do
		tabButton.BackgroundColor3 = if i == tab then Theme.BRASS else Theme.FELT_DARK
		tabButton.TextColor3 = if i == tab then Theme.INK else Theme.CREAM
		for _, stroke in tabButton:GetChildren() do
			if stroke:IsA("UIStroke") and stroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
				stroke.Enabled = i ~= tab -- dark text on the gold tab needs no dark outline
			end
		end
	end
	if player:GetAttribute("DataReady") == false then
		say("Your saved data couldn't load, so the shop is closed for you this session")
		return
	end
	if shownTab ~= tab then
		shownTab = tab
		scroll = Vector2.zero
	end
	local category = TABS[tab].category
	if category then
		local owned = getOwned()
		tabTitle(CosmeticCatalogue.CategoryTitles[category])
		if tab >= 5 and tab <= 7 and not compact() then
			note("Lobby wear: it comes off when a round starts.")
		end
		local add = grid(214)
		for _, item in CosmeticCatalogue.ShopItems do
			if item.Category == category then
				itemCard(add, item, owned)
			end
		end
	elseif tab == FEATURED_TAB then
		featuredTab()
	elseif tab == CHESTS_TAB then
		chestsTab()
	elseif tab == PASSES_TAB then
		passesTab()
	else
		questsTab()
	end
	content.CanvasPosition = scroll
	for _, tabButton in tabButtons do
		tabButton.NextSelectionRight = contentButtons()[1] -- else a gamepad's right from a tab goes up to the X
	end
	if place then
		local buttons = contentButtons()
		GuiService.SelectedObject = buttons[math.min(place, #buttons)] or tabButtons[tab]
	end
end

local function refresh()
	local allowed = canShop()
	toggle.Visible = allowed and not panel.Visible
	questToggle.Visible = toggle.Visible
	emoteButton.Visible = toggle.Visible
	inviteButton.Visible = toggle.Visible
	local ready = if allowed then (getQuests().ready or 0) + (if getDaily().ready == true then 1 else 0) else 0
	badge.Visible = ready > 0
	badgeCount.Text = tostring(ready)
	if not allowed then
		panel.Visible = false
		ChestOpening.Close()
	elseif panel.Visible then
		render()
	end
end

local function setOpen(openIt: boolean, openTab: number?)
	panel.Visible = openIt and canShop()
	if not panel.Visible then
		refresh()
	end
	tab = if panel.Visible and openTab then openTab else tab
	if panel.Visible then
		say("")
		oddsFor = nil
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
emoteButton.Activated:Connect(function()
	playEmote:FireServer()
end)
local function notify(title: string, text: string)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = title, Text = text, Duration = 8 })
	end)
end
inviteButton.Activated:Connect(function()
	local ok, canInvite = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	if ok and canInvite then
		pcall(function()
			SocialService:PromptGameInvite(player)
		end)
	else
		notify(
			"Invite friends",
			"Invites are not available for this account right now. Friends can still join you from your Roblox profile."
		)
	end
end)
ReplicatedStorage:WaitForChild("ReferralNotice").OnClientEvent:Connect(function(text: string)
	notify("Friends bonus", text)
end)
close.Activated:Connect(function()
	setOpen(false)
end)
for i, tabButton in tabButtons do
	tabButton.Activated:Connect(function()
		tab = i
		oddsFor = nil
		say("")
		render()
	end)
end
openRemote.OnClientEvent:Connect(function()
	setOpen(true)
end)
chestResult.OnClientEvent:Connect(showResult)
-- The card grid is measured from the content, so it is laid out again when the screen changes
content:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if panel.Visible then
		render()
	end
end)

player:GetPropertyChangedSignal("Team"):Connect(refresh)
workspace:GetAttributeChangedSignal("RoundState"):Connect(refresh)
local watched = {
	"Spectating",
	"Coins",
	"OwnedCosmetics",
	"HasVIP",
	"Has2xCoins",
	"HasRoleGuarantee",
	"GuaranteeChoice",
	"ChestsAllowed",
	"DataReady",
	Keys.Quest.Attribute,
	"DailyReward",
}
for _, category in CosmeticCatalogue.Categories do
	table.insert(watched, `Equipped{category}`)
end
for _, attribute in watched do
	player:GetAttributeChangedSignal(attribute):Connect(refresh)
end
refresh()
-- The character moves between the museum and the lobby without any attribute changing, so look for it (a quarter second)
task.spawn(function()
	local was = inLobby()
	while true do
		task.wait(0.25)
		local now = inLobby()
		if now ~= was then
			was = now
			refresh()
		end
	end
end)
