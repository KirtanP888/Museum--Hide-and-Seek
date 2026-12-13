--!strict
-- Every thief enters the museum as the same plain figure, so a guard cannot tell players apart by their avatars and a
-- pose can really match a statue. `Apply` changes the character the thief already has (R15 only); the player's own
-- avatar comes back by itself, because `RoundManager.returnToLobby` loads a new character when the round ends.
-- A caught thief has no character left, so there is nothing to restore. Every figure is the same grey: an outfit bought
-- in the lobby shop is not worn in a round, so a dark one can't hide its owner better. Nothing marks the figure as a
-- player: no name tag, no health bar, no outline.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticCatalogue = require(ReplicatedStorage.CosmeticCatalogue)

-- Every number of the look is here.
local OUTFIT = {
	-- The body colour is the default outfit's (CosmeticCatalogue), the neutral grey the blend starts from.
	-- Body proportions: the default R15 figure, the one `Poses` was written for.
	HeightScale = 1,
	WidthScale = 1,
	DepthScale = 1,
	HeadScale = 1,
	BodyTypeScale = 0,
	ProportionScale = 0,
}

local ThiefOutfit = {}

local function buildDescription(): HumanoidDescription
	local skin = CosmeticCatalogue.Resolve(nil, "Outfit").Color
	local description = Instance.new("HumanoidDescription")
	-- All ids stay 0: no shirt, pants, face, hats, hair or other accessories, the default R15 body parts.
	for property, value in OUTFIT do
		if typeof(value) == "number" then
			(description :: any)[property] = value
		end
	end
	for _, property in { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do
		(description :: any)[property .. "Color"] = skin
	end
	return description
end

-- Puts the standard figure on the thief's current character. Yields while the avatar loads.
function ThiefOutfit.Apply(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (character and humanoid) then
		return
	end
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn(`{player.Name} is not R15: the standard thief look needs R15 (set the game's avatar type to R15)`)
		return
	end

	local description = buildDescription()
	local ok, message = pcall(function()
		humanoid:ApplyDescriptionReset(description)
	end)
	description:Destroy()
	if not ok then
		warn(`ThiefOutfit: could not dress {player.Name}: {message}`)
		return
	end
	if player.Character ~= character then
		return -- respawned or left meanwhile
	end

	local head = character:FindFirstChild("Head")
	local face = head and head:FindFirstChildOfClass("Decal")
	if face then
		face:Destroy() -- the face is the one detail that still tells people apart
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	character:SetAttribute("StandardFigure", true)
end

-- Dresses a thief when they enter or respawn in the museum, without holding up the caller.
function ThiefOutfit.ApplyLater(player: Player)
	task.spawn(function()
		if player.Parent == Players then
			ThiefOutfit.Apply(player)
		end
	end)
end

return ThiefOutfit
