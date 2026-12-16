--!strict
-- The lobby shop's server side: buying and equipping cosmetics, bundles and chests, the Robux game passes and products.
-- Everything here is checked on the server: the player must own or be able to afford the item, and must be in the lobby
-- (no team, not a spectating ghost), so nobody can swap outfits or beams in the middle of a round.
-- The ONE `MarketplaceService.ProcessReceipt` of the game is here. Never set it anywhere else, or one of them silently
-- replaces the other and Robux purchases go unpaid.
-- Player attributes "HasVIP", "Has2xCoins" and "HasRoleGuarantee" say which passes a player owns. RemoteFunctions
-- "BuyCosmetic", "BuyBundle" and "EquipCosmetic" take an id and return (success: boolean, message: string); "OpenChest"
-- takes a chest id and returns (success, message, result: {ItemId, Duplicate, Gems}?). RemoteEvent "ChestResult" sends the
-- same result after a Robux chest; "OpenShop" tells a client to open the shop (from the lobby kiosk's prompt).
-- "ChestsAllowed" is false where the law or Roblox policy rules out paid random items (every chest is one, as Gems can be
-- bought), and until that has been checked.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PolicyService = game:GetService("PolicyService")
local ServerScriptService = game:GetService("ServerScriptService")

local Analytics = require(ServerScriptService.Analytics)
local ChestCatalogue = require(ReplicatedStorage.ChestCatalogue)
local ChestService = require(ServerScriptService.ChestService)
local CosmeticCatalogue = require(ReplicatedStorage.CosmeticCatalogue)
local PlayerDataService = require(ServerScriptService.PlayerDataService)

local REQUEST_GAP = 0.25 -- seconds between one player's shop requests
local DATA_WAIT = 10 -- seconds a receipt waits for the player's data to load
local COIN_MULTIPLIER = 2 -- with the 2x Coins pass

local MonetizationService = {}

local lastRequest: { [Player]: number } = {}

local function inLobby(player: Player): boolean
	return player.Team == nil and player:GetAttribute("Spectating") ~= true
end

-- Common checks for every shop request. Returns an error message, or nil if the request may go ahead.
local function reject(player: Player): string?
	local now = os.clock()
	if now - (lastRequest[player] or -math.huge) < REQUEST_GAP then
		return "Slow down"
	end
	lastRequest[player] = now
	if not PlayerDataService.IsReady(player) then
		return "Your saved data isn't available right now"
	elseif not inLobby(player) then
		return "The shop is only open in the lobby"
	end
	return nil
end

-- Takes the price and records it, if the player has it.
local function spend(player: Player, price: number, what: string): boolean
	if not PlayerDataService.SpendCoins(player, price) then
		return false
	end
	local balance = PlayerDataService.GetCoins(player)
	Analytics.Coins(player, -price, balance, Enum.AnalyticsEconomyTransactionType.Shop, what)
	return true
end

-- Gives every item of a bundle; one already owned pays its duplicate value in Gems instead.
local function grantBundle(player: Player, bundle: CosmeticCatalogue.Bundle)
	for _, id in bundle.ItemIds do
		ChestService.Award(player, CosmeticCatalogue.Get(id) :: CosmeticCatalogue.Item)
	end
	if bundle.Gems then
		PlayerDataService.AddCoins(player, bundle.Gems)
		local balance = PlayerDataService.GetCoins(player)
		Analytics.Coins(player, bundle.Gems, balance, Enum.AnalyticsEconomyTransactionType.IAP, bundle.Name)
	end
end

local function buy(player: Player, id: unknown): (boolean, string)
	local problem = reject(player)
	local item = CosmeticCatalogue.Get(id)
	if problem or not item then
		return false, problem or "Unknown item"
	elseif PlayerDataService.Owns(player, item.Id) then
		return false, "You already own this"
	elseif item.Price <= 0 then
		return false, "Sold for Robux only"
	elseif not CosmeticCatalogue.IsOpen(item, os.time()) then
		return false, "This offer is not on"
	elseif item.VipOnly and not player:GetAttribute("HasVIP") then
		return false, "VIP only"
	elseif not spend(player, item.Price, item.Id) then
		return false, "Not enough Gems"
	end
	PlayerDataService.Grant(player, item.Id)
	PlayerDataService.Save(player) -- a failed save is retried with the periodic one
	return true, `Bought {item.Name}`
end

local function buyBundle(player: Player, id: unknown): (boolean, string)
	local problem = reject(player)
	local bundle = CosmeticCatalogue.GetBundle(id)
	if problem or not bundle then
		return false, problem or "Unknown bundle"
	end
	local missing = false
	for _, itemId in bundle.ItemIds do
		missing = missing or not PlayerDataService.Owns(player, itemId)
	end
	if not missing then
		return false, "You already own all of it"
	elseif not bundle.GemPrice then
		return false, "Sold for Robux only"
	elseif not CosmeticCatalogue.IsOpen(bundle, os.time()) then
		return false, "This offer is not on"
	elseif not spend(player, bundle.GemPrice, bundle.Id) then
		return false, "Not enough Gems"
	end
	grantBundle(player, bundle)
	PlayerDataService.Save(player)
	return true, `Bought {bundle.Name}`
end

local function openChest(player: Player, id: unknown): (boolean, string, ChestService.Result?)
	local problem = reject(player)
	local chest = ChestCatalogue.Get(id)
	if problem or not chest then
		return false, problem or "Unknown chest", nil
	elseif not player:GetAttribute("ChestsAllowed") then
		return false, "Chests are not available to you", nil
	elseif chest.Price <= 0 then
		return false, "Sold for Robux only", nil
	elseif not spend(player, chest.Price, chest.Id) then
		return false, "Not enough Gems", nil
	end
	-- Nothing is rolled until the payment is saved
	if not PlayerDataService.Save(player) then
		PlayerDataService.AddCoins(player, chest.Price)
		return false, "Could not save, so nothing was taken. Try again", nil
	end
	local result = ChestService.Open(player, chest)
	PlayerDataService.Save(player) -- if this fails the reward stays in memory and is retried with the periodic save
	return true, `Opened the {chest.Name}`, result
end

local function equip(player: Player, id: unknown): (boolean, string)
	local problem = reject(player)
	local item = CosmeticCatalogue.Get(id)
	if problem or not item then
		return false, problem or "Unknown item"
	elseif not PlayerDataService.Equip(player, item) then
		return false, "You don't own this"
	end
	return true, `Equipped {item.Name}`
end

-- Coins for a finished round, doubled with the 2x Coins pass. Returns what was granted.
function MonetizationService.GrantRoundCoins(player: Player, amount: number): number
	local granted = if player:GetAttribute("Has2xCoins") then amount * COIN_MULTIPLIER else amount
	PlayerDataService.AddCoins(player, granted)
	if PlayerDataService.IsReady(player) then
		local balance = PlayerDataService.GetCoins(player)
		Analytics.Coins(player, granted, balance, Enum.AnalyticsEconomyTransactionType.Gameplay, "Round")
	end
	return granted
end

-- A small gold tag over a VIP's head, in the lobby only.
local function updateVipTag(player: Player)
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then
		return
	end
	local tag = head:FindFirstChild("VipTag")
	local wanted = player:GetAttribute("HasVIP") == true and inLobby(player)
	if tag and not wanted then
		tag:Destroy()
	elseif wanted and not tag then
		local gui = Instance.new("BillboardGui")
		gui.Name = "VipTag"
		gui.Size = UDim2.fromOffset(64, 22)
		gui.StudsOffset = Vector3.new(0, 2.4, 0)
		gui.MaxDistance = 60
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = "★ VIP"
		label.TextColor3 = Color3.fromRGB(255, 208, 96)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 16
		label.TextStrokeTransparency = 0.4
		label.Parent = gui
		gui.Parent = head
	end
end

local function grantPass(player: Player, key: string)
	player:SetAttribute(`Has{key}`, true)
	updateVipTag(player)
end

local function checkPasses(player: Player)
	for _, pass in CosmeticCatalogue.Passes do
		if pass.GamePassId ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.GamePassId)
			end)
			if ok and owns and player.Parent == Players then
				grantPass(player, pass.Key)
			end
		end
	end
end

-- What a developer product gives: a name and the grant itself. Nil for a product this game does not sell.
local function findProduct(productId: number): (string?, ((player: Player) -> ())?, boolean?)
	local pack = CosmeticCatalogue.GetPack(productId)
	if pack then
		return pack.Name,
			function(player)
				PlayerDataService.AddCoins(player, pack.Coins)
				local balance = PlayerDataService.GetCoins(player)
				Analytics.Coins(player, pack.Coins, balance, Enum.AnalyticsEconomyTransactionType.IAP, pack.Name)
			end,
			false
	end
	if productId == 0 then
		return nil, nil, nil
	end
	for _, item in CosmeticCatalogue.ShopItems do
		if item.ProductId == productId then
			return item.Name, function(player)
				ChestService.Award(player, item)
			end, false
		end
	end
	for _, bundle in CosmeticCatalogue.Bundles do
		if bundle.ProductId == productId then
			return bundle.Name, function(player)
				grantBundle(player, bundle)
			end, false
		end
	end
	for _, chest in ChestCatalogue.Chests do
		if chest.ProductId == productId then
			return chest.Name,
				function(player)
					local result = ChestService.Open(player, chest)
					ReplicatedStorage.ChestResult:FireClient(player, chest.Id, result)
				end,
				true
		end
	end
	return nil, nil, nil
end

local function onReceipt(info: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox asks again when they rejoin
	end
	local name, grant, randomItem = findProduct(info.ProductId)
	if not (name and grant) then
		warn(`MonetizationService: nothing is sold with product id {info.ProductId}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local started = os.clock()
	while not PlayerDataService.IsReady(player) and player.Parent == Players and os.clock() - started < DATA_WAIT do
		task.wait(0.5)
	end
	if not PlayerDataService.IsReady(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- never grant without saved data to add to
	end

	local receiptId = tostring(info.PurchaseId)
	if not PlayerDataService.HasReceipt(player, receiptId) then
		-- PolicyService and profile loading can finish in either order. Never roll or
		-- record a new paid chest unless the server has confirmed eligibility.
		if randomItem and player:GetAttribute("ChestsAllowed") ~= true then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		-- The receipt goes in first, in the same step as the grant (neither yields), so a repeated call cannot roll twice
		PlayerDataService.AddReceipt(player, receiptId)
		grant(player)
	end
	-- Only say it's granted once the reward and the receipt are saved, so a crash can't lose either
	if PlayerDataService.Save(player) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function MonetizationService.Start()
	ReplicatedStorage.BuyCosmetic.OnServerInvoke = buy
	ReplicatedStorage.BuyBundle.OnServerInvoke = buyBundle
	ReplicatedStorage.OpenChest.OnServerInvoke = openChest
	ReplicatedStorage.EquipCosmetic.OnServerInvoke = equip
	MarketplaceService.ProcessReceipt = onReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		if not wasPurchased then
			return
		end
		for _, pass in CosmeticCatalogue.Passes do
			if pass.GamePassId ~= 0 and pass.GamePassId == passId then
				grantPass(player, pass.Key)
			end
		end
	end)

	local function checkPolicy(player: Player)
		local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		player:SetAttribute("ChestsAllowed", ok and not policy.ArePaidRandomItemsRestricted)
	end

	local function addPlayer(player: Player)
		task.spawn(checkPasses, player)
		task.spawn(checkPolicy, player)
		player.CharacterAdded:Connect(function()
			task.defer(updateVipTag, player)
		end)
		player:GetPropertyChangedSignal("Team"):Connect(function()
			updateVipTag(player)
		end)
	end
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)

	-- The lobby's cosmetic kiosk (studio/build_lobby.luau), if the lobby has been rebuilt with one
	local lobby = workspace:FindFirstChild("Lobby")
	local kiosk = lobby and lobby:FindFirstChild("CosmeticKiosk", true)
	if kiosk and kiosk:IsA("BasePart") then
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Open the cosmetic shop"
		prompt.ObjectText = "Cosmetic Shop"
		prompt.RequiresLineOfSight = false
		prompt.Parent = kiosk
		prompt.Triggered:Connect(function(player)
			if inLobby(player) then
				ReplicatedStorage.OpenShop:FireClient(player)
			end
		end)
	end
end

return MonetizationService
