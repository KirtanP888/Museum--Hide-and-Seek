--!strict
-- A player's saved shop data: Coins (called Gems on screen; the old name stays in saved data and code), the cosmetics they own, what they have equipped, and the Robux receipts already
-- handled. One DataStore entry per player ("User_<UserId>" in "PlayerData_v1"), loaded once when they join and kept in
-- server memory. If the load fails the player gets no data at all (DataReady = false) and nothing of theirs is ever saved,
-- so a bad load cannot wipe their real progress. Saves go through UpdateAsync: on purchases, every SAVE_INTERVAL seconds,
-- when the player leaves and when the server shuts down.
-- Player attributes (for the shop and the other services): "DataReady", "Coins", "OwnedCosmetics" (JSON list of ids) and
-- one "Equipped<Category>" for each category in the catalogue, and "TutorialSeen" once the first-time tutorial is done. The
-- server owns them; the only things a client can ask for are that its own tutorial is marked seen (remote "TutorialDone")
-- and that one of its own settings is turned on or off (remote "SetSetting"; the attributes are named in Keys.SETTINGS).

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Challenges = require(ReplicatedStorage.Challenges)
local Keys = require(ReplicatedStorage.Keys)
local CosmeticCatalogue = require(ReplicatedStorage.CosmeticCatalogue)
local DailyRewards = require(ReplicatedStorage.DailyRewards)
local Referrals = require(ReplicatedStorage.Referrals)

local STORE_NAME = "PlayerData_v1"
local SAVE_INTERVAL = 180 -- seconds between saves of changed data
local LOAD_ATTEMPTS = 4
local SHUTDOWN_WAIT = 25 -- seconds BindToClose waits for the saves
local MAX_RECEIPTS = 200 -- the newest receipt ids kept for the idempotency check

export type Equipped = { [string]: string } -- item id by category; a category added later loads as its default
export type Data = {
	Coins: number,
	OwnedCosmetics: { [string]: boolean },
	Equipped: Equipped,
	ProcessedReceipts: { string },
	Record: Challenges.Record, -- quest state and badge counters (ChallengeService): StarterQuestStep, StarterQuestProgress,
	-- DailyQuestDay, DailyQuests, ClaimedDailyQuests, the Weekly* fields (T175), Wins. Old saves without them get the defaults in Challenges.Sanitize.
	TutorialSeen: boolean,
	Settings: { [string]: true }, -- the settings that are on (Keys.SETTINGS)
	Referrals: number, -- invites that paid this player (ReferralService), up to Referrals.MAX_REWARDED
	Referred: boolean, -- this player's own joining through an invite has been paid, which can happen once
	DailyDay: string, -- the UTC day of the last daily reward claim (DailyRewardService), "" before the first
	DailyStreak: number, -- the ladder step that claim paid, 1 to DailyRewards.CYCLE (0 before the first)
}

local PlayerDataService = {}

local store = DataStoreService:GetDataStore(STORE_NAME)
local profiles: { [Player]: Data } = {}
local failed: { [Player]: boolean } = {} -- the load failed: never save for these players
local dirty: { [Player]: boolean } = {}
local revision: { [Player]: number } = {} -- bumped on every change, so a save knows whether more changed while it wrote

local function markDirty(player: Player)
	dirty[player] = true
	revision[player] = (revision[player] or 0) + 1
end

local function newData(): Data
	return {
		Coins = 0,
		OwnedCosmetics = {},
		Equipped = table.clone(CosmeticCatalogue.Defaults) :: any,
		ProcessedReceipts = {},
		Record = Challenges.New(),
		TutorialSeen = false,
		Settings = {},
		Referrals = 0,
		Referred = false,
		DailyDay = "",
		DailyStreak = 0,
	}
end

local function isOwned(data: Data, id: string): boolean
	local item = CosmeticCatalogue.Get(id)
	return item ~= nil and (item.Default == true or data.OwnedCosmetics[id] == true)
end

-- Rebuilds saved data into a safe shape, dropping anything unknown, so a bad or old entry can't break the shop.
local function sanitize(raw: any): Data
	local data = newData()
	if typeof(raw) ~= "table" then
		return data
	end
	if typeof(raw.Coins) == "number" and raw.Coins == raw.Coins then
		data.Coins = math.max(0, math.floor(raw.Coins))
	end
	if typeof(raw.OwnedCosmetics) == "table" then
		for id, owned in raw.OwnedCosmetics do
			if owned == true and CosmeticCatalogue.Get(id) then
				data.OwnedCosmetics[id] = true
			end
		end
	end
	if typeof(raw.ProcessedReceipts) == "table" then
		for _, id in raw.ProcessedReceipts do
			if typeof(id) == "string" then
				table.insert(data.ProcessedReceipts, id)
			end
		end
	end
	data.Record = Challenges.Sanitize(raw.Record)
	data.TutorialSeen = raw.TutorialSeen == true
	if typeof(raw.Referrals) == "number" and raw.Referrals == raw.Referrals then
		data.Referrals = math.clamp(math.floor(raw.Referrals), 0, Referrals.MAX_REWARDED)
	end
	data.Referred = raw.Referred == true
	data.DailyDay, data.DailyStreak = DailyRewards.Sanitize(raw.DailyDay, raw.DailyStreak)
	local settings = if typeof(raw.Settings) == "table" then raw.Settings else {}
	for _, setting in Keys.SETTINGS do
		data.Settings[setting.name] = if settings[setting.name] == true then true else nil
	end
	local equipped = if typeof(raw.Equipped) == "table" then raw.Equipped else {}
	for _, category in CosmeticCatalogue.Categories do
		local item = CosmeticCatalogue.Resolve(equipped[category], category)
		if isOwned(data, item.Id) then
			(data.Equipped :: any)[category] = item.Id
		end
	end
	return data
end

local function publish(player: Player)
	local data = profiles[player]
	if not data then
		return
	end
	local owned = {}
	for id in data.OwnedCosmetics do
		table.insert(owned, id)
	end
	player:SetAttribute("Coins", data.Coins)
	player:SetAttribute("OwnedCosmetics", HttpService:JSONEncode(owned))
	for _, category in CosmeticCatalogue.Categories do
		player:SetAttribute(`Equipped{category}`, data.Equipped[category])
	end
	player:SetAttribute("TutorialSeen", if data.TutorialSeen then true else nil)
	for _, setting in Keys.SETTINGS do
		player:SetAttribute(setting.name, data.Settings[setting.name])
	end
	player:SetAttribute("DataReady", true)
end

local function keyOf(player: Player): string
	return "User_" .. player.UserId
end

local function load(player: Player)
	local raw: any, found = nil, false
	for attempt = 1, LOAD_ATTEMPTS do
		local ok, result = pcall(function()
			return store:GetAsync(keyOf(player))
		end)
		if ok then
			raw, found = result, true
			break
		end
		warn(`PlayerDataService: loading {player.Name} failed (attempt {attempt}): {result}`)
		task.wait(2 ^ attempt)
		if player.Parent ~= Players then
			return
		end
	end
	if player.Parent ~= Players then
		return
	end
	if not found then
		failed[player] = true -- no data and no saving: whatever they have saved stays untouched
		player:SetAttribute("DataReady", false)
		return
	end
	profiles[player] = sanitize(raw)
	publish(player)
end

-- Writes a player's data. Returns true when it was saved (or there was nothing that needed saving).
function PlayerDataService.Save(player: Player): boolean
	local data = profiles[player]
	if not data or failed[player] then
		return true
	end
	local saveRevision = revision[player] or 0
	local ok, result = pcall(function()
		return store:UpdateAsync(keyOf(player), function(old: any)
			local receipts = table.clone(data.ProcessedReceipts)
			if typeof(old) == "table" and typeof(old.ProcessedReceipts) == "table" then
				for _, id in old.ProcessedReceipts do -- keep receipts another server saved
					if typeof(id) == "string" and not table.find(receipts, id) then
						table.insert(receipts, id)
					end
				end
			end
			local oldCount = if typeof(old) == "table" and typeof(old.Referrals) == "number" then old.Referrals else 0
			-- the later daily claim wins, so a claim another server saved is never undone
			local dailyDay, dailyStreak = data.DailyDay, data.DailyStreak
			if typeof(old) == "table" then
				local oldDay, oldStreak = DailyRewards.Sanitize(old.DailyDay, old.DailyStreak)
				if oldDay > dailyDay then
					dailyDay, dailyStreak = oldDay, oldStreak
				end
			end
			return {
				Coins = data.Coins,
				OwnedCosmetics = data.OwnedCosmetics,
				Equipped = data.Equipped,
				Record = data.Record,
				TutorialSeen = data.TutorialSeen,
				Settings = data.Settings,
				Referrals = math.max(data.Referrals, oldCount), -- another server may have paid an invite meanwhile
				Referred = data.Referred or (typeof(old) == "table" and old.Referred == true),
				DailyDay = dailyDay,
				DailyStreak = dailyStreak,
				ProcessedReceipts = table.move(receipts, math.max(1, #receipts - MAX_RECEIPTS + 1), #receipts, 1, {}),
			}
		end)
	end)
	if ok then
		if (revision[player] or 0) == saveRevision then
			dirty[player] = nil -- nothing changed during the write; otherwise it stays dirty for the next save
		end
	else
		markDirty(player)
		warn(`PlayerDataService: saving {player.Name} failed: {result}`)
	end
	return ok
end

function PlayerDataService.IsReady(player: Player): boolean
	return profiles[player] ~= nil
end

function PlayerDataService.GetCoins(player: Player): number
	local data = profiles[player]
	return if data then data.Coins else 0
end

function PlayerDataService.Owns(player: Player, id: string): boolean
	local data = profiles[player]
	return data ~= nil and isOwned(data, id)
end

function PlayerDataService.GetEquipped(player: Player): Equipped?
	local data = profiles[player]
	return if data then data.Equipped else nil
end

function PlayerDataService.AddCoins(player: Player, amount: number)
	local data = profiles[player]
	if data and amount > 0 then
		data.Coins += math.floor(amount)
		markDirty(player)
		publish(player)
	end
end

-- Takes `amount` Coins if the player has them.
function PlayerDataService.SpendCoins(player: Player, amount: number): boolean
	local data = profiles[player]
	if not data or amount < 0 or data.Coins < amount then
		return false
	end
	data.Coins -= amount
	markDirty(player)
	publish(player)
	return true
end

function PlayerDataService.Grant(player: Player, id: string)
	local data = profiles[player]
	if data and CosmeticCatalogue.Get(id) then
		data.OwnedCosmetics[id] = true
		markDirty(player)
		publish(player)
	end
end

function PlayerDataService.Equip(player: Player, item: CosmeticCatalogue.Item): boolean
	local data = profiles[player]
	if not data or not isOwned(data, item.Id) then
		return false
	end
	(data.Equipped :: any)[item.Category] = item.Id
	markDirty(player)
	publish(player)
	return true
end

-- The player's quest record. Change it in place, then call Touch so it is saved.
function PlayerDataService.GetRecord(player: Player): Challenges.Record?
	local data = profiles[player]
	return if data then data.Record else nil
end

function PlayerDataService.Touch(player: Player)
	if profiles[player] then
		markDirty(player)
	end
end

function PlayerDataService.GetReferrals(player: Player): number
	local data = profiles[player]
	return if data then data.Referrals else Referrals.MAX_REWARDED -- no data: pay nothing
end

function PlayerDataService.IsReferred(player: Player): boolean
	local data = profiles[player]
	return data == nil or data.Referred
end

-- The last daily reward claim: its UTC day and the ladder step it paid. nil when the data is not loaded.
function PlayerDataService.GetDaily(player: Player): (string?, number)
	local data = profiles[player]
	if not data then
		return nil, 0
	end
	return data.DailyDay, data.DailyStreak
end

function PlayerDataService.SetDaily(player: Player, day: string, streak: number)
	local data = profiles[player]
	if data then
		data.DailyDay, data.DailyStreak = day, streak
		markDirty(player)
	end
end

-- Counts one paid invite: `invitee` can no longer be paid for, and `referrer` is one closer to the limit.
function PlayerDataService.RecordReferral(invitee: Player, referrer: Player)
	local invited, inviter = profiles[invitee], profiles[referrer]
	if invited and inviter then
		invited.Referred = true
		inviter.Referrals = math.min(inviter.Referrals + 1, Referrals.MAX_REWARDED)
		markDirty(invitee)
		markDirty(referrer)
	end
end

function PlayerDataService.HasReceipt(player: Player, receiptId: string): boolean
	local data = profiles[player]
	return data ~= nil and table.find(data.ProcessedReceipts, receiptId) ~= nil
end

function PlayerDataService.AddReceipt(player: Player, receiptId: string)
	local data = profiles[player]
	if data then
		table.insert(data.ProcessedReceipts, receiptId)
		markDirty(player)
	end
end

function PlayerDataService.Start()
	local tutorialDone = ReplicatedStorage.TutorialDone :: RemoteEvent
	tutorialDone.OnServerEvent:Connect(function(player)
		local data = profiles[player]
		if data and not data.TutorialSeen then
			data.TutorialSeen = true
			markDirty(player)
			publish(player)
		end
	end)

	local setSetting = ReplicatedStorage[Keys.SettingRemote] :: RemoteEvent
	setSetting.OnServerEvent:Connect(function(player, name: unknown, on: unknown)
		local data = profiles[player]
		if not data or typeof(on) ~= "boolean" then
			return
		end
		for _, setting in Keys.SETTINGS do
			if setting.name == name and (data.Settings[setting.name] == true) ~= on then
				data.Settings[setting.name] = if on then true else nil
				markDirty(player)
				publish(player)
			end
		end
	end)

	local function add(player: Player)
		task.spawn(load, player)
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		add(player)
	end

	-- A departing player can already be missing from GetPlayers when shutdown begins.
	-- Share the pending writes so shutdown waits for that save without starting a second one.
	local exiting: { [Player]: boolean } = {}
	local function saveOnExit(player: Player)
		if exiting[player] then
			return
		end
		exiting[player] = true
		-- There is no next autosave on exit. Retry once for a late reward or a transient error.
		if not PlayerDataService.Save(player) then
			task.wait(1)
		end
		if dirty[player] then
			PlayerDataService.Save(player)
		end
		exiting[player] = nil
		profiles[player], failed[player], dirty[player], revision[player] = nil, nil, nil, nil
	end

	Players.PlayerRemoving:Connect(saveOnExit)

	task.spawn(function()
		while true do
			task.wait(SAVE_INTERVAL)
			for player in dirty do
				task.spawn(PlayerDataService.Save, player)
			end
		end
	end)

	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			task.spawn(saveOnExit, player)
		end
		local started = os.clock()
		while next(exiting) and os.clock() - started < SHUTDOWN_WAIT do
			task.wait(0.2)
		end
	end)
end

return PlayerDataService
