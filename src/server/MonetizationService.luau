--!strict
-- The lobby shop's server side: buying and equipping cosmetics with Coins, the Robux game passes, and Coin Packs.
-- Everything here is checked on the server: the player must own or be able to afford the item, and must be in the lobby
-- (no team, not a spectating ghost), so nobody can swap outfits or beams in the middle of a round.
-- The ONE `MarketplaceService.ProcessReceipt` of the game is here. Never set it anywhere else, or one of them silently
-- replaces the other and Robux purchases go unpaid.
-- Player attributes "HasVIP" and "Has2xCoins" say which passes a player owns. RemoteFunctions "BuyCosmetic" and
-- "EquipCosmetic" take an item id and return (success: boolean, message: string); RemoteEvent "OpenShop" tells a client to
-- open the shop (from the lobby kiosk's prompt).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Analytics = require(ServerScriptService.Analytics)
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
local function reject(player: Player, id: unknown): (string?, CosmeticCatalogue.Item?)
	local now = os.clock()
	if now - (lastRequest[player] or -math.huge) < REQUEST_GAP then
		return "Slow down", nil
	end
	lastRequest[player] = now
	local item = CosmeticCatalogue.Get(id)
	if not item then
		return "Unknown item", nil
	elseif not PlayerDataService.IsReady(player) then
		return "Your saved data isn't available right now", nil
	elseif not inLobby(player) then
		return "The shop is only open in the lobby", nil
	end
	return nil, item
end

local function buy(player: Player, id: unknown): (boolean, string)
	local problem, item = reject(player, id)
	if problem or not item then
		return false, problem or "Unknown item"
	elseif PlayerDataService.Owns(player, item.Id) then
		return false, "You already own this"
	elseif item.VipOnly and not player:GetAttribute("HasVIP") then
		return false, "VIP only"
	elseif not PlayerDataService.SpendCoins(player, item.Price) then
		return false, "Not enough Tokens"
	end
	PlayerDataService.Grant(player, item.Id)
	Analytics.Coins(
		player,
		-item.Price,
		PlayerDataService.GetCoins(player),
		Enum.AnalyticsEconomyTransactionType.Shop,
		item.Id
	)
	PlayerDataService.Save(player) -- a failed save is retried with the periodic one
	return true, `Bought {item.Name}`
end

local function equip(player: Player, id: unknown): (boolean, string)
	local problem, item = reject(player, id)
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

local function onReceipt(info: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox asks again when they rejoin
	end
	local pack = CosmeticCatalogue.GetPack(info.ProductId)
	if not pack then
		warn(`MonetizationService: no Coin Pack has product id {info.ProductId}`)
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
		PlayerDataService.AddCoins(player, pack.Coins)
		PlayerDataService.AddReceipt(player, receiptId)
		local balance = PlayerDataService.GetCoins(player)
		Analytics.Coins(player, pack.Coins, balance, Enum.AnalyticsEconomyTransactionType.IAP, pack.Name)
	end
	-- Only say it's granted once the Coins and the receipt are saved, so a crash can't lose either
	if PlayerDataService.Save(player) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function MonetizationService.Start()
	ReplicatedStorage.BuyCosmetic.OnServerInvoke = buy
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

	local function addPlayer(player: Player)
		task.spawn(checkPasses, player)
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
