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

local function sequence(...: Color3): ColorSequence
	local colors = { ... }
	local points = {}
	for i, color in colors do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color))
	end
	return ColorSequence.new(points)
end

local RAINBOW = sequence(
	Color3.fromRGB(255, 80, 80),
	Color3.fromRGB(255, 200, 60),
	Color3.fromRGB(90, 230, 120),
	Color3.fromRGB(80, 160, 255),
	Color3.fromRGB(190, 100, 255)
)
local CONFETTI = sequence(
	Color3.fromRGB(255, 110, 190),
	Color3.fromRGB(255, 220, 80),
	Color3.fromRGB(90, 220, 255),
	Color3.fromRGB(170, 120, 255)
)
local GOLD = sequence(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 170, 40))
local FIRE = sequence(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 80, 30))

-- Light and particles on a hat or trail that others see (CosmeticCatalogue Effect). Lobby only, like the rest of the wear.
local function emitter(parent: Instance, color: ColorSequence, rate: number, speed: number, rise: number)
	local particles = Instance.new("ParticleEmitter")
	particles.Color = color
	particles.Rate = rate
	particles.Lifetime = NumberRange.new(0.6, 1.2)
	particles.Speed = NumberRange.new(speed * 0.5, speed)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Acceleration = Vector3.new(0, rise, 0)
	particles.Size = NumberSequence.new(0.5, 0)
	particles.Transparency = NumberSequence.new(0, 1)
	particles.LightEmission = 0.8
	particles.Parent = parent
end

local function glow(parent: Instance, color: Color3, range: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = 1.4
	light.Parent = parent
end

local function hatEffect(effect: string?, part: BasePart)
	if effect == "Glow" then
		glow(part, Color3.fromRGB(255, 214, 110), 9)
		emitter(part, GOLD, 8, 1.5, 1)
	elseif effect == "Flames" then
		glow(part, Color3.fromRGB(255, 130, 50), 10)
		emitter(part, FIRE, 45, 2, 5)
	elseif effect == "Confetti" then
		glow(part, Color3.fromRGB(255, 240, 200), 8)
		emitter(part, CONFETTI, 18, 2, -4)
	end
end

local function trailEffect(effect: string?, ribbon: Trail, at: Attachment, trail: CosmeticCatalogue.Item)
	if effect == "Rainbow" then
		ribbon.Color = RAINBOW
	elseif effect == "Sparks" then
		emitter(at, ColorSequence.new(trail.Color, trail.Handle or trail.Color), 30, 3, 1)
	elseif effect == "Coins" then
		emitter(at, GOLD, 50, 3, -3)
	elseif effect == "Confetti" then
		ribbon.Color = CONFETTI
		emitter(at, CONFETTI, 24, 3, -4)
	end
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
	local hatParts = {}
	for _, piece in HatModel.Pieces(hat.Shape or "None", hat.Color) do
		local part = HatModel.Part(piece)
		weld(part, head, CFrame.new(0, head.Size.Y / 2, 0) * piece.offset)
		part.Parent = folder
		table.insert(hatParts, part)
	end
	if hatParts[1] then
		hatEffect(hat.Effect, hatParts[1])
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
		ribbon.Lifetime = if trail.Effect then 0.9 else 0.6
		trailEffect(trail.Effect, ribbon, bottom, trail)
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
