--!strict
-- One use. Puffs a cloud of smoke at the thief's feet that spreads out over SPREAD_TIME seconds, then fades and is gone
-- SMOKE_TIME seconds after the pop. The cloud is a solid-looking ball the
-- guard's sight rays hit (it is in the default collision group and queryable, but nobody collides with it), so a thief
-- inside it can't be seen by a flashlight from outside. The pop is heard: it gives guards a noise marker, like a coin.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ThiefController = require(ReplicatedStorage.ThiefController)

local SMOKE_TIME = 10
local SMOKE_RADIUS = 14 -- studs, once spread
local START_RADIUS = 3
local SPREAD_TIME = 3
local FADE_TIME = 2 -- the last of SMOKE_TIME
local SMOKE_COLOR = Color3.fromRGB(170, 172, 178)

local tool = script.Parent :: Tool
local used = false

tool.Activated:Connect(function()
	local character = tool.Parent :: Model
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	-- A posing thief is anchored, and a statue doesn't throw smoke bombs.
	if used or not root or root.Anchored then
		return
	end
	used = true

	local position = root.Position - Vector3.yAxis * 2 -- feet
	local smoke = Instance.new("Part")
	smoke.Name = "Smoke"
	smoke.Shape = Enum.PartType.Ball
	smoke.Size = Vector3.one * START_RADIUS * 2
	smoke.Position = position + Vector3.yAxis * 4
	smoke.Color = SMOKE_COLOR
	smoke.Material = Enum.Material.SmoothPlastic
	smoke.Transparency = 0.15
	smoke.Anchored = true
	smoke.CanCollide = false
	smoke.CanTouch = false
	smoke.CanQuery = true
	smoke.CastShadow = false
	-- One emitter for the billowing, kept thin for phones.
	local puffs = Instance.new("ParticleEmitter")
	puffs.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puffs.Color = ColorSequence.new(SMOKE_COLOR)
	puffs.Shape = Enum.ParticleEmitterShape.Sphere
	puffs.Rate = 10
	puffs.Lifetime = NumberRange.new(2, 3)
	puffs.Speed = NumberRange.new(1, 3)
	puffs.RotSpeed = NumberRange.new(-20, 20)
	puffs.Size = NumberSequence.new(8, 12)
	puffs.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	puffs.Parent = smoke
	smoke.Parent = workspace
	-- Tweens and Debris run on without this script, which goes with the tool below.
	local spread = TweenInfo.new(SPREAD_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(smoke, spread, { Size = Vector3.one * SMOKE_RADIUS * 2 }):Play()
	local fade =
		TweenInfo.new(FADE_TIME, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, SMOKE_TIME - FADE_TIME)
	TweenService:Create(smoke, fade, { Transparency = 1 }):Play()
	Debris:AddItem(smoke, SMOKE_TIME)

	ThiefController.PingGuards(position)
	tool:Destroy()
end)
