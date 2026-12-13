--!strict
-- Two uses. Bursts a cloud of smoke at the thief's feet that spreads out over SPREAD_TIME seconds, then fades and is gone
-- SMOKE_TIME seconds after the pop. The cloud is a solid-looking ball the guard's sight rays hit (it is in the default
-- collision group and queryable, but nobody collides with it), so a thief inside it can't be seen by a flashlight from
-- outside. A guard who walks in is blind (SmokeService). The ball can't be seen from inside it, where the thief's camera
-- usually is, so thick particles show the smoke there. The pop is heard: it gives guards a noise marker, like a coin.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")

local SmokeService = require(ServerScriptService.SmokeService)
local ThiefController = require(ReplicatedStorage.ThiefController)

local USES = 2
local COOLDOWN = 3 -- seconds, so a double click doesn't spend both

local SMOKE_TIME = 12
local SMOKE_RADIUS = 14 -- studs, once spread
local START_RADIUS = 3
local SPREAD_TIME = 1
local FADE_TIME = 2 -- the last of SMOKE_TIME
local SMOKE_COLOR = Color3.fromRGB(170, 172, 178)

local tool = script.Parent :: Tool
local lastPop = -COOLDOWN
tool:SetAttribute("Uses", USES) -- the thief HUD shows it

tool.Activated:Connect(function()
	local character = tool.Parent :: Model
	local player = Players:GetPlayerFromCharacter(character)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local uses = tool:GetAttribute("Uses") :: number
	if not (player and root) or uses <= 0 or os.clock() - lastPop < COOLDOWN then
		return
	end
	-- A posing thief is anchored, and a statue doesn't throw smoke bombs.
	if root.Anchored then
		ThiefController.Tell(player, "Stop posing to use the smoke bomb")
		return
	end
	lastPop = os.clock()
	tool:SetAttribute("Uses", uses - 1)

	local position = root.Position - Vector3.yAxis * 2 -- feet
	local smoke = Instance.new("Part")
	smoke.Name = "Smoke"
	smoke.Shape = Enum.PartType.Ball
	smoke.Size = Vector3.one * START_RADIUS * 2
	smoke.Position = position + Vector3.yAxis * 4
	smoke.Color = SMOKE_COLOR
	smoke.Material = Enum.Material.SmoothPlastic
	smoke.Transparency = 0 -- even a little see-through shows the thief's outline
	smoke.Anchored = true
	smoke.CanCollide = false
	smoke.CanTouch = false
	smoke.CanQuery = true
	smoke.CastShadow = false
	-- One emitter for the billowing, few and large enough for phones.
	local puffs = Instance.new("ParticleEmitter")
	puffs.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puffs.Color = ColorSequence.new(SMOKE_COLOR)
	puffs.Shape = Enum.ParticleEmitterShape.Sphere
	puffs.Rate = 24
	puffs.Lifetime = NumberRange.new(2, 3)
	puffs.Speed = NumberRange.new(1, 3)
	puffs.RotSpeed = NumberRange.new(-20, 20)
	puffs.Size = NumberSequence.new(8, 12)
	puffs.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	puffs.Parent = smoke
	-- A second layer on the ball's skin, so that from outside it looks like smoke and not a boulder.
	local skin = puffs:Clone()
	skin.Name = "Skin"
	skin.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	skin.Rate = 30
	skin.Size = NumberSequence.new(10, 14)
	skin.Parent = smoke
	smoke.Parent = workspace
	smoke:AddTag(SmokeService.TAG)
	local bang = Instance.new("Sound")
	bang.SoundId = "rbxasset://sounds/impact_explosion_03.mp3"
	bang.PlaybackSpeed = 1.8
	bang.Volume = 0.6
	bang.RollOffMaxDistance = 150
	bang.Parent = smoke
	bang:Play()
	-- Tweens and Debris run on without this script, which goes with the tool below.
	local spread = TweenInfo.new(SPREAD_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(smoke, spread, { Size = Vector3.one * SMOKE_RADIUS * 2 }):Play()
	local fade =
		TweenInfo.new(FADE_TIME, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, SMOKE_TIME - FADE_TIME)
	TweenService:Create(smoke, fade, { Transparency = 1 }):Play()
	Debris:AddItem(smoke, SMOKE_TIME)

	ThiefController.PingGuards(position)
	ThiefController.Tell(player, "Smoke! Guards inside it are blind")
	if uses == 1 then
		Debris:AddItem(tool, 3) -- not at once: the message's own timer would go with this script
	end
end)
