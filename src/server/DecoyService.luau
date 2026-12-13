--!strict
-- The thief's decoy: a still copy of their plain figure, left standing in the pose they hold. It is tagged "Decoy", so
-- clients draw its pose, a flashlight held on it breaks it (FlashlightService) and accusing it is a wrong guess
-- (AccuseService). It is nobody's thief, and none outlives the round. Its "Owner" (a UserId) is told when a guard falls
-- for it.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticCatalogue = require(ReplicatedStorage.CosmeticCatalogue)

local TAG = "Decoy"
local MESSAGE_TIME = 2

local DecoyService = {}
DecoyService.TAG = TAG

local function tell(player: Player, message: string)
	player:SetAttribute("BlendMessage", message) -- the blend meter shows it
	task.delay(MESSAGE_TIME, function()
		if player:GetAttribute("BlendMessage") == message then
			player:SetAttribute("BlendMessage", nil)
		end
	end)
end

-- Leaves a copy of the thief's figure where they stand. False when they cannot leave one here.
function DecoyService.Place(player: Player): boolean
	local character = player.Character
	if not character or workspace:GetAttribute("RoundState") ~= "InGame" then
		return false
	end
	if player:GetAttribute("BlendMode") == "Takeover" then
		tell(player, "Not while you stand in for an exhibit")
		return false
	end

	local archivable = character.Archivable
	character.Archivable = true
	local decoy = character:Clone()
	character.Archivable = archivable

	local root = decoy:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		decoy:Destroy()
		return false
	end
	for _, item in decoy:GetDescendants() do
		if item:IsA("Tool") or item:IsA("LuaSourceContainer") then
			item:Destroy()
		end
	end
	-- The plain figure, whatever look the thief has taken on from a wall
	local color = CosmeticCatalogue.Resolve(nil, "Outfit").Color
	for _, part in decoy:GetChildren() do
		if part:IsA("BasePart") then
			part.Color = color
			part.Material = Enum.Material.Plastic
			part.CanCollide = false
		end
	end
	root.Anchored = true
	decoy.Name = "Figure"
	decoy:SetAttribute("Plastered", nil)
	decoy:SetAttribute("Owner", player.UserId)
	decoy:SetAttribute("Pose", character:GetAttribute("Pose") or "Standing")
	decoy.Parent = workspace
	CollectionService:AddTag(decoy, TAG)
	-- The same face as a real thief: the smile is an animation, which the copy's lost scripts no longer play.
	local animate = character:FindFirstChild("Animate")
	local mood = animate and animate:FindFirstChild("mood")
	local smile = mood and mood:FindFirstChildOfClass("Animation")
	local animator = decoy:FindFirstChildWhichIsA("Animator", true)
	if smile and animator then
		local track = animator:LoadAnimation(smile)
		track.Looped = true
		track:Play()
	end
	return true
end

-- Falls to pieces, so whoever found it out can see it was a fake.
function DecoyService.Break(decoy: Instance)
	if not CollectionService:HasTag(decoy, TAG) then
		return
	end
	CollectionService:RemoveTag(decoy, TAG)
	local id = decoy:GetAttribute("Owner")
	local owner = if typeof(id) == "number" then Players:GetPlayerByUserId(id) else nil
	if owner then
		tell(owner, "A guard fell for your decoy!")
	end
	decoy:SetAttribute("Pose", nil)
	for _, item in decoy:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = false
			item.CanCollide = item.Name ~= "HumanoidRootPart"
			item.CanQuery = false
		end
	end
	Debris:AddItem(decoy, 3)
end

workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
	if workspace:GetAttribute("RoundState") ~= "InGame" then
		for _, decoy in CollectionService:GetTagged(TAG) do
			decoy:Destroy()
		end
	end
end)

return DecoyService
