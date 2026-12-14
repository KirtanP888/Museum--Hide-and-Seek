--!strict
-- Puts a player's lobby hat and trail on them, takes them off as soon as they have a role, and starts their emote when
-- they ask (remote "PlayEmote"; the character attribute "Emote" is the move every client draws, see Emotes).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticCatalogue = require(ReplicatedStorage.CosmeticCatalogue)
local Emotes = require(ReplicatedStorage.Emotes)
local HatModel = require(ReplicatedStorage.HatModel)

local FOLDER = "LobbyWear"

local LobbyCosmetics = {}

local function inLobby(player: Player): boolean
	return player.Team == nil and player:GetAttribute("Spectating") ~= true
end

local function weld(part: BasePart, to: BasePart, offset: CFrame)
	local joint = Instance.new("Weld")
	joint.Part0 = to
	joint.Part1 = part
	joint.C0 = offset
	joint.Parent = part
end

local function dress(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local old = character:FindFirstChild(FOLDER)
	if old then
		old:Destroy()
	end
	local head = character:FindFirstChild("Head") :: BasePart?
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (inLobby(player) and head and root) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER

	local hat = CosmeticCatalogue.Resolve(player:GetAttribute("EquippedHat"), "Hat")
	for _, piece in HatModel.Pieces(hat.Shape or "None", hat.Color) do
		local part = HatModel.Part(piece)
		weld(part, head, CFrame.new(0, head.Size.Y / 2, 0) * piece.offset)
		part.Parent = folder
	end

	local trail = CosmeticCatalogue.Resolve(player:GetAttribute("EquippedTrail"), "Trail")
	if not trail.Default then
		local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
		top.Name, bottom.Name = "LobbyTrailTop", "LobbyTrailBottom"
		top.Position, bottom.Position = Vector3.new(0, 0.6, 0.5), Vector3.new(0, -0.9, 0.5)
		top.Parent, bottom.Parent = root, root
		local ribbon = Instance.new("Trail")
		ribbon.Attachment0, ribbon.Attachment1 = top, bottom
		ribbon.Color = ColorSequence.new(trail.Color, trail.Handle or trail.Color)
		ribbon.Transparency = NumberSequence.new(0.2, 1)
		ribbon.Lifetime = 0.6
		ribbon.Destroying:Connect(function()
			top:Destroy()
			bottom:Destroy()
		end)
		ribbon.Parent = folder
	end
	folder.Parent = character
end

function LobbyCosmetics.Start()
	local ready: { [Player]: number } = {}
	(ReplicatedStorage.PlayEmote :: RemoteEvent).OnServerEvent:Connect(function(player)
		local character = player.Character
		if not character or not inLobby(player) or os.clock() < (ready[player] or 0) then
			return
		end
		ready[player] = os.clock() + Emotes.SECONDS
		local move = CosmeticCatalogue.Resolve(player:GetAttribute("EquippedEmote"), "Emote").Move
		character:SetAttribute("Emote", move)
		task.delay(Emotes.SECONDS, function()
			character:SetAttribute("Emote", nil)
		end)
	end)

	local function addPlayer(player: Player)
		local function refresh()
			task.defer(dress, player)
		end
		player.CharacterAppearanceLoaded:Connect(refresh)
		player:GetPropertyChangedSignal("Team"):Connect(refresh)
		for _, attribute in { "EquippedHat", "EquippedTrail", "Spectating" } do
			player:GetAttributeChangedSignal(attribute):Connect(refresh)
		end
		refresh()
	end
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		ready[player] = nil
	end)
end

return LobbyCosmetics
