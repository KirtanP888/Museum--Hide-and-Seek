--!strict
-- Every thief in the museum is the same grey figure: one R15 body, no hair, hats, clothes or face, and no name tag.
-- That way a posed thief can really match a statue, and a guard can't pick a thief out by their avatar.
-- Only the character is changed. The player's own avatar comes back by itself with their next character (the lobby).

local LOOK = {
	BodyColor = Color3.fromRGB(125, 132, 142),
	-- Same on every thief. R15 scales run from the avatar's own settings (the place's limits apply to them).
	Scales = { Height = 1, Width = 1, Depth = 1, Head = 1, BodyType = 0, Proportion = 0 },
}

local ThiefOutfit = {}

local function makeDescription(): HumanoidDescription
	local description = Instance.new("HumanoidDescription")
	for _, part in { "Head", "LeftArm", "RightArm", "LeftLeg", "RightLeg", "Torso" } do
		(description :: any)[part .. "Color"] = LOOK.BodyColor
	end
	description.HeightScale = LOOK.Scales.Height
	description.WidthScale = LOOK.Scales.Width
	description.DepthScale = LOOK.Scales.Depth
	description.HeadScale = LOOK.Scales.Head
	description.BodyTypeScale = LOOK.Scales.BodyType
	description.ProportionScale = LOOK.Scales.Proportion
	-- Everything else (body parts, face, clothes, accessories) is left at 0 or empty: the default plain R15 body.
	return description
end

function ThiefOutfit.Apply(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (character and humanoid) then
		return
	end
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn(`{player.Name} is not R15, so they keep their own avatar (the poses need R15)`)
		return
	end

	local description = makeDescription()
	humanoid:ApplyDescriptionReset(description)
	description:Destroy()
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local head = character:FindFirstChild("Head")
	for _, decal in if head then head:GetChildren() else {} do
		if decal:IsA("Decal") then
			decal:Destroy() -- no face
		end
	end
end

return ThiefOutfit
