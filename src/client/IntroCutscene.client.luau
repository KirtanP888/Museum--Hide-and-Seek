--!strict
-- The short cutscene that opens a round, played on every client when BreachService announces the breach (workspace
-- attributes "BreachType", "BreachCFrame", "BreachStartsAt"). The camera follows a script, gameplay input is off, and
-- Space (or the button) votes to skip it, and it ends for everyone once a majority of players have voted (BreachService
-- counts them). Everything drawn here is local to this client and removed when it ends; the server
-- builds the real ropes or hole at the same moment.
-- The helicopter breach plays as five shots: the museum from outside at night, the helicopter roaring past, the thieves
-- sitting in its open door, the hover that bursts the glass, then a white cut to the atrium floor as they slide down the
-- ropes. The aircraft and the figures aboard come from HeliModel.
-- A painting breach swings a large canvas open and thieves climb out; a stragglers breach has a guard lock the front
-- doors, then four statues blink, drop their poses and scatter.

local ContentProvider = game:GetService("ContentProvider")
local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BreachLayout = require(ReplicatedStorage:WaitForChild("BreachLayout"))
local CosmeticCatalogue = require(ReplicatedStorage:WaitForChild("CosmeticCatalogue"))
local HeliModel = require(ReplicatedStorage:WaitForChild("HeliModel"))
local SoundBank = require(ReplicatedStorage:WaitForChild("SoundBank"))
local MuseumPlan = require(ReplicatedStorage:WaitForChild("MuseumPlan"))

local ACTION = "IntroCutscene"
local LATE = 1.5 -- seconds after the start that joining the cutscene is still worth it
local BARS = 0.1 -- of the screen's height, top and bottom
local BARS_IN = 0.6 -- seconds the letterbox takes to slide in (it slides out during the final swoop)
local GAME_FOV = 70 -- the field of view gameplay uses
local FAR_BLUR = 0.35 -- depth of field behind the focal point, only while the cutscene plays
local SWOOP, SWOOP_SKIPPED = 1.2, 0.6 -- seconds of the final move to behind the player's character
-- When the helicopter cutscene's shots start, in seconds (the first starts at 0).
local FLY_PAST, AT_THE_DOOR, HOVER = 3, 6, 8.5
local GLASS_BREAKS = 9.7
local OUTSIDE = 10.5 -- the cut to the atrium floor
local SLIDE_TIME = 2 -- seconds a thief takes down a rope

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera :: Camera

local rng = Random.new()
local playing = false

-- The helicopter is meshes (ReplicatedStorage.HeliAsset, when the place has it). They are fetched as the player joins:
-- so that the first intro does not have to wait for them.
task.spawn(function()
	local asset = ReplicatedStorage:WaitForChild("HeliAsset", 10)
	if asset then
		ContentProvider:PreloadAsync(asset:GetChildren())
	end
end)

-- At `at` seconds the field of view eases to `fov`, taking until the next beat.
type Beat = { at: number, fov: number }

type Scene = {
	beats: { Beat },
	setup: (cleanup: { Instance }) -> (),
	frame: (t: number) -> Vector3, -- places the camera and returns the point it is focused on
}

local function smooth(a: number): number
	return a * a * (3 - 2 * a)
end

local function between(t: number, from: number, to: number): number
	return smooth(math.clamp((t - from) / (to - from), 0, 1))
end

local function makePart(
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	cleanup: { Instance }
): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = workspace
	table.insert(cleanup, part)
	return part
end

-- A little shaking of the camera, `strength` studs.
local function shake(cframe: CFrame, strength: number): CFrame
	if player:GetAttribute("ReducedMotion") then
		return cframe
	end
	return cframe * CFrame.new(rng:NextNumber(-1, 1) * strength, rng:NextNumber(-1, 1) * strength, 0)
end

-- ------------------------------------------------------------------ the screen

local gui = Instance.new("ScreenGui")
gui.Name = "IntroCutscene"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Enabled = false

local function createBar(anchorY: number): Frame
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0, anchorY)
	bar.Position = UDim2.fromScale(0, anchorY)
	bar.Size = UDim2.fromScale(1, 0) -- slid open by `tweenBars`
	bar.BackgroundColor3 = Color3.new(0, 0, 0)
	bar.BorderSizePixel = 0
	bar.Parent = gui
	return bar
end
local bars = { createBar(0), createBar(1) }

local function tweenBars(height: number, seconds: number, style: Enum.EasingStyle)
	for _, bar in bars do
		TweenService:Create(bar, TweenInfo.new(seconds, style, Enum.EasingDirection.InOut), {
			Size = UDim2.fromScale(1, height),
		}):Play()
	end
end

local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BorderSizePixel = 0
flash.BackgroundTransparency = 1
flash.Parent = gui
local function applyReducedMotion()
	flash.Visible = not player:GetAttribute("ReducedMotion")
end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(applyReducedMotion)
applyReducedMotion()

local caption = Instance.new("TextLabel")
caption.AnchorPoint = Vector2.new(0.5, 1)
caption.Position = UDim2.fromScale(0.5, 1 - BARS - 0.05)
caption.Size = UDim2.fromScale(0.8, 0.06)
caption.BackgroundTransparency = 1
caption.Font = Enum.Font.GothamMedium
caption.Text = "M I D N I G H T"
caption.TextScaled = true
caption.TextColor3 = Color3.fromRGB(235, 238, 245)
caption.TextTransparency = 1
caption.Parent = gui
local captionLimit = Instance.new("UITextSizeConstraint")
captionLimit.Parent = caption
local function sizeCaption()
	local size = if player:GetAttribute("LargeText") then 1.5 else 1
	caption.Size = UDim2.fromScale(0.8, 0.06 * size)
	captionLimit.MaxTextSize = 30 * size
end
player:GetAttributeChangedSignal("LargeText"):Connect(sizeCaption)
sizeCaption()

local skipButton = Instance.new("TextButton")
skipButton.AnchorPoint = Vector2.new(1, 1)
skipButton.Position = UDim2.new(1, -16, 1 - BARS, -8)
skipButton.Size = UDim2.fromOffset(190, 34)
skipButton.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
skipButton.BackgroundTransparency = 0.7
skipButton.Font = Enum.Font.GothamMedium
skipButton.Text = "[Space / A / Tap to Skip]"
skipButton.TextTransparency = 0.4
skipButton.TextColor3 = Color3.fromRGB(240, 240, 245)
skipButton.TextSize = 16
skipButton.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

-- ------------------------------------------------------------------ helicopter

-- The body colour of each thief in the round (all the same, as they are in the museum; see ThiefOutfit).
local function thiefColors(): { Color3 }
	local colors = {}
	for _, other in Players:GetPlayers() do
		if other.Team and other.Team.Name == "Thieves" then
			table.insert(colors, CosmeticCatalogue.Resolve(nil, "Outfit").Color)
		end
	end
	return colors
end

local function lerp(a: number, b: number, alpha: number): number
	return a + (b - a) * alpha
end

-- A thin part from one point to another; nothing when they are (nearly) the same.
local function stretch(rope: Part, from: Vector3, to: Vector3)
	local length = (to - from).Magnitude
	rope.Transparency = if length < 0.2 then 1 else 0
	if length >= 0.2 then
		rope.Size = Vector3.new(0.25, 0.25, length)
		rope.CFrame = CFrame.lookAt((from + to) / 2, to)
	end
end

local function helicopterScene(entry: CFrame): Scene
	local origin = MuseumPlan.Origin.Position
	local function over(x: number, y: number, z: number): Vector3
		return origin + Vector3.new(x, y, z)
	end
	local oculus = MuseumPlan.Origin * CFrame.new(0, 124, 0) -- the glass
	local ropes = BreachLayout.GetRopes(entry, MuseumPlan.Origin)
	local hover = over(0, BreachLayout.HELICOPTER_HEIGHT, 0)
	local east = CFrame.Angles(0, math.rad(-90), 0) -- the way it flies in: a door each to the north and south
	-- Where each rope leaves the helicopter.
	local anchors = {
		Vector3.new(-3.7, -3.1, 1.3),
		Vector3.new(-3.7, -3.1, -0.9),
		Vector3.new(3.7, -3.1, -0.9),
		Vector3.new(3.7, -3.1, 1.3),
	}

	local heli: HeliModel.Heli
	local figures: { HeliModel.Figure } = {}
	local upper: { Part }, lower: { Part } = {}, {} -- each rope above and below the glass
	local liveCleanup: { Instance }

	local function setup(cleanup: { Instance })
		liveCleanup = cleanup
		heli = HeliModel.Create()
		table.insert(cleanup, heli.Model)
		for i, color in thiefColors() do
			if i > #HeliModel.Seats then
				break -- no more room aboard
			end
			figures[i] = HeliModel.Figure(color)
			table.insert(cleanup, figures[i].Model)
		end
		local hemp = Color3.fromRGB(176, 150, 98)
		for i = 1, #ropes do
			for _, list in { upper, lower } do
				list[i] = makePart(Vector3.one * 0.1, CFrame.identity, hemp, Enum.Material.Fabric, cleanup)
				list[i].Transparency = 1
			end
		end
		SoundBank.Create("HeliRotor", heli.Body):Play()
	end

	local broke = false
	local function breakGlass()
		broke = true
		for _ = 1, 90 do
			local angle = rng:NextNumber(0, math.pi * 2)
			local radius = rng:NextNumber(0, 11)
			local size = rng:NextNumber(0.4, 1.6)
			local shard = makePart(
				Vector3.new(size, size * 0.2, size * rng:NextNumber(0.6, 1.2)),
				oculus * CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius),
				Color3.fromRGB(190, 225, 240),
				Enum.Material.Glass,
				liveCleanup
			)
			shard.Transparency = 0.3
			shard.Anchored = false
			shard.AssemblyLinearVelocity =
				Vector3.new(rng:NextNumber(-14, 14), rng:NextNumber(-20, 18), rng:NextNumber(-14, 14))
			shard.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-6, 6), 0)
			Debris:AddItem(shard, 3.5)
		end
	end

	-- A thief sitting at their seat, legs swinging. `kick` (0 to 1) straightens the legs, to send the ropes out.
	local function sit(i: number, at: CFrame, t: number, kick: number)
		local swing = math.sin(t * 3 + i * 1.7) * 10
		local seat = HeliModel.Seats[i] * CFrame.new(0, 0, -heli.SeatOut) -- a seat faces out of its door
		figures[i].Pose(at * seat, 90, lerp(-90 + swing, -5, kick), 25)
	end

	local function aboard(at: CFrame, t: number, kick: number)
		for i = 1, #figures do
			sit(i, at, t, if i == 1 then kick else 0)
		end
	end

	-- Ropes hanging from the doors, `length` studs long.
	local function dangle(at: CFrame, length: number, t: number)
		for i = 1, #ropes do
			local top = at * anchors[i]
			local sway = Vector3.new(math.sin(t * 3 + i) * 0.04, 0, math.cos(t * 2.4 + i) * 0.04) * length
			stretch(upper[i], top, top - Vector3.yAxis * math.max(0, length) + sway)
			stretch(lower[i], top, top)
		end
	end

	-- Puts the camera at `eye` looking at `look`, and returns `look` for the focus.
	local function shoot(eye: Vector3, look: Vector3, fov: number, rumble: number): Vector3
		camera.FieldOfView = fov
		camera.CFrame = shake(CFrame.lookAt(eye, look), rumble)
		return look
	end

	-- 1: the museum at night, and a light coming.
	local function approach(t: number): Vector3
		local s = t / FLY_PAST
		local position = over(-60, 205, -130):Lerp(over(-100, 185, -20), s)
		heli.Place(CFrame.lookAt(position, position + Vector3.new(-40, -20, 110)), t)
		heli.Aim(position + Vector3.new(30, -60, 30))
		aboard(heli.Model:GetPivot(), t, 0)
		caption.TextTransparency = 1 - math.min(between(t, 0.3, 1), 1 - between(t, 2.3, 2.9))
		return shoot(over(-330, 40, 335):Lerp(over(-305, 56, 322), smooth(s)), over(0, 90, 0), lerp(56, 48, s), 0.03)
	end

	-- 2: it roars past, close enough to fill the screen.
	local function flyPast(t: number): Vector3
		local s = (t - FLY_PAST) / (AT_THE_DOOR - FLY_PAST)
		local u = s + 0.08 * math.sin(math.pi * 2 * s) -- lingers as it passes
		local eye = over(-70, 150, 95)
		local p0 = eye + Vector3.new(-130, 30, -60)
		local p1 = eye + Vector3.new(-8, 6, -24)
		local p2 = eye + Vector3.new(110, 16, -30)
		local position = p0:Lerp(p1, u):Lerp(p1:Lerp(p2, u), u)
		local ahead = (p1 - p0):Lerp(p2 - p1, u)
		local bank = 0.45 * math.sin(math.pi * u)
		heli.Place(CFrame.lookAt(position, position + ahead) * CFrame.Angles(-0.08, 0, bank), t)
		heli.Aim(position + ahead.Unit * 30 + Vector3.new(0, -45, 0))
		aboard(heli.Model:GetPivot(), t, 0)
		local near = math.clamp(1 - ((position - eye).Magnitude - 30) / 90, 0, 1)
		return shoot(eye, position, 58, 0.05 + 0.6 * near * near)
	end

	-- 3: at the open door, over the roof. A thief kicks the ropes out.
	local function atTheDoor(t: number): Vector3
		local s = (t - AT_THE_DOOR) / (HOVER - AT_THE_DOOR)
		local position = over(-130, 176, 36):Lerp(over(-55, 170, 10), s) + Vector3.yAxis * math.sin(t * 4) * 0.4
		local at = CFrame.new(position) * east * CFrame.Angles(-0.06, 0, math.sin(t * 2.2) * 0.04)
		heli.Place(at, t)
		heli.Aim(position + Vector3.new(45, -50, -10))
		aboard(at, t, between(t, 7.3, 7.6) - between(t, 7.8, 8.2))
		dangle(at, 34 * between(t, 7.5, 8.3), t)
		local eye = at * Vector3.new(21, 6, -9):Lerp(Vector3.new(15, 3.5, -4.5), smooth(s))
		return shoot(eye, at * Vector3.new(0, -3, 0.2), 55, 0.07)
	end

	-- 4: it flares, stops over the glass and breaks it.
	local function overTheGlass(t: number): Vector3
		local a = math.clamp((t - HOVER) / 1.4, 0, 1)
		local position = over(-55, 170, 10):Lerp(hover, 1 - (1 - a) * (1 - a)) + Vector3.yAxis * math.sin(t * 4) * 0.4
		local flare = 0.3 * math.sin(math.pi * a) -- nose up to brake
		local at = CFrame.new(position) * east * CFrame.Angles(flare, 0, math.sin(t * 2.2) * 0.04)
		heli.Place(at, t)
		heli.Aim(Vector3.new(position.X + 8, oculus.Position.Y, position.Z))
		aboard(at, t, 0)
		dangle(at, math.min(34, position.Y - oculus.Position.Y - 3), t)
		if t >= GLASS_BREAKS and not broke then
			breakGlass()
		end
		flash.BackgroundTransparency = 1 - between(t, OUTSIDE - 0.3, OUTSIDE)
		local rumble = if broke then 0.5 else 0.05 + 0.2 * a
		return shoot(over(30, 147, 38), over(0, 135, 0), lerp(56, 48, between(t, HOVER, OUTSIDE)), rumble)
	end

	-- 5: from the atrium floor, the thieves come down the ropes.
	local function slideDown(t: number): Vector3
		-- Held back a little from the middle, so that it shows through the glass from where the camera stands.
		local position = hover + Vector3.new(0, math.sin(t * 1.7) * 0.5, -7)
		local at = CFrame.new(position) * east
		heli.Place(at, t)
		heli.Aim(Vector3.new(entry.Position.X, origin.Y, entry.Position.Z)) -- a shaft of light down the well
		flash.BackgroundTransparency = between(t, OUTSIDE, OUTSIDE + 0.5)

		local unroll = between(t, OUTSIDE, OUTSIDE + 0.7)
		for i, rope in ropes do
			stretch(upper[i], at * anchors[i], rope.Top)
			stretch(lower[i], rope.Top, rope.Top:Lerp(rope.Base, unroll))
		end

		local stagger = math.min(0.25, 0.9 / math.max(#figures - 1, 1))
		for i, figure in figures do
			local began = OUTSIDE + 0.5 + (i - 1) * stagger
			if t < began then
				sit(i, at, t, 0)
				continue
			end
			local rope = ropes[(i - 1) % #ropes + 1]
			local down = smooth(math.clamp((t - began) / SLIDE_TIME, 0, 1))
			local landed = began + SLIDE_TIME
			local crouch = between(t, landed - 0.15, landed + 0.1)
			local stand = between(t, landed + 0.25, landed + 0.55)
			local hip = lerp(lerp(25, 70, crouch), 0, stand)
			local knee = lerp(lerp(-45, -120, crouch), 0, stand)
			local arm = lerp(lerp(165, 45, crouch), 0, stand)
			local feet = rope.Top:Lerp(rope.Base, down) + Vector3.new(0, 0, 0.8 * (1 - crouch))
			-- They face as the real characters will when the round puts them here.
			figure.Pose(CFrame.new(feet + Vector3.yAxis * HeliModel.RootHeight(hip, knee)), hip, knee, arm)
		end

		local tilt = between(t, OUTSIDE + 0.8, OUTSIDE + 2.3)
		local look = position:Lerp(entry.Position + Vector3.new(0, 4, 0), tilt)
		local rumble = if t < OUTSIDE + 0.7 then 0.35 else 0.04
		return shoot(over(0, 8, 46), look, lerp(34, 60, tilt), rumble)
	end

	return {
		beats = {}, -- each shot sets its own field of view, so that the cuts are clean
		setup = setup,
		frame = function(t: number)
			if t < OUTSIDE then
				flash.BackgroundTransparency = 1
			end
			if t < FLY_PAST then
				return approach(t)
			end
			caption.TextTransparency = 1
			if t < AT_THE_DOOR then
				return flyPast(t)
			elseif t < HOVER then
				return atTheDoor(t)
			elseif t < OUTSIDE then
				return overTheGlass(t)
			end
			return slideDown(t)
		end,
	}
end

-- ------------------------------------------------------------------ wall blast

local BLAST = 3.2 -- seconds into the wall blast intro that the charge goes off
local RUN = 3.7 -- when the crew starts running in

-- Filmed from outside, or with `fromInside` from in the room, watching the wall burst inwards and the crew run at the camera.
local function wallBlastScene(wall: CFrame, fromInside: boolean): Scene
	local into = wall.RightVector
	local push = if fromInside then into else -into -- the side of the wall the camera is on, and the debris flies to
	local centre = wall.Position + Vector3.yAxis * 5
	local blast: Part, crater: Part, shockwave: Part, glow: PointLight
	local fired = false
	local liveCleanup: { Instance }
	local along = wall.LookVector
	local ground = Vector3.new(wall.Position.X, wall.Position.Y, wall.Position.Z)

	-- A thief in black sets a bundle of dynamite against the wall and walks off; after the blast he and the rest of the
	-- crew run in through the hole.
	local placer: HeliModel.Figure
	local crew: { HeliModel.Figure } = {}
	local dynamite: { Part } = {}
	local spark: Part
	local walkFrom = ground - into * 5.6
	local walkTo = ground - into * 17 + along * 11
	local away = (walkTo - walkFrom) * Vector3.new(1, 0, 1)
	local inside = ground + into * 9

	-- A figure on the ground at `feet`, facing `heading` (flat).
	local function stand(
		figure: HeliModel.Figure,
		feet: Vector3,
		heading: Vector3,
		hip: number,
		knee: number,
		arm: number,
		stride: number?
	)
		local height = HeliModel.RootHeight(hip, knee)
		local at = feet + Vector3.yAxis * height
		figure.Pose(CFrame.lookAt(at, at + heading), hip, knee, arm, stride)
	end

	-- Running in from `from` to the hole and on, `began` seconds in.
	local function runIn(figure: HeliModel.Figure, from: Vector3, began: number, t: number)
		local length = (inside - from).Magnitude
		local travelled = math.clamp((t - began) * 26, 0, length)
		local heading = ((inside - from) * Vector3.new(1, 0, 1)).Unit
		local feet = from + (inside - from).Unit * travelled
		local moving = t >= began and travelled < length
		local stride = if moving then 55 * math.sin(t * 15) else 0
		stand(
			figure,
			feet,
			heading,
			if moving then 25 else 0,
			if moving then -45 else 0,
			if moving then 70 else 0,
			stride
		)
		return not moving and travelled >= length
	end

	-- A burst of particles from the blast: made once, emitted by hand.
	local function burst(parent: Instance, count: number, properties: { [string]: any })
		local emitter = Instance.new("ParticleEmitter")
		emitter.Rate = 0
		emitter.Enabled = false
		for property, value in properties do
			(emitter :: any)[property] = value
		end
		emitter.Parent = parent
		emitter:Emit(count)
	end

	-- The hole itself: the wall (and the facade's lower bay over it) is cut open for the scene, so the thieves really do
	-- run in through a gap. Local only, and undone with the scene; the round's own wall is untouched.
	local HOLE_WIDTH, HOLE_HEIGHT = 9, 10
	local function openHole()
		local hidden: { [BasePart]: number } = {}
		local space = wall * CFrame.new(0, HOLE_HEIGHT / 2, 0)
		local parts = workspace:GetPartBoundsInBox(space, Vector3.new(8, HOLE_HEIGHT, HOLE_WIDTH))
		for _, part in parts do
			if not part:IsDescendantOf(workspace.Terrain) and not part:IsA("Terrain") and part.Anchored then
				local exterior = part:FindFirstAncestor("Exterior") ~= nil
				local lower = wall:PointToObjectSpace(part.Position).Y < 25
				if exterior and lower then
					hidden[part] = part.Transparency
					part.Transparency = 1
				elseif part.Name == "Wall" and part.ClassName == "Part" then
					-- Cut the block in wall space: left and right of the hole, and the piece over it.
					local at = wall:ToObjectSpace(part.CFrame)
					local size = (at.Rotation * part.Size)
					local sx, sy, sz = math.abs(size.X), math.abs(size.Y), math.abs(size.Z)
					local lo = Vector3.new(at.X - sx / 2, at.Y - sy / 2, at.Z - sz / 2)
					local hi = Vector3.new(at.X + sx / 2, at.Y + sy / 2, at.Z + sz / 2)
					local halfHole = HOLE_WIDTH / 2
					local function piece(a: Vector3, b: Vector3)
						if b.X - a.X < 0.05 or b.Y - a.Y < 0.05 or b.Z - a.Z < 0.05 then
							return
						end
						local copy = part:Clone()
						for _, child in copy:GetChildren() do
							child:Destroy()
						end
						copy.Size = b - a
						copy.CFrame = wall * CFrame.new((a + b) / 2)
						copy.CanCollide = false
						copy.Parent = workspace
						table.insert(liveCleanup, copy)
					end
					piece(lo, Vector3.new(hi.X, hi.Y, math.min(hi.Z, -halfHole)))
					piece(Vector3.new(lo.X, lo.Y, math.max(lo.Z, halfHole)), hi)
					piece(
						Vector3.new(lo.X, math.max(lo.Y, HOLE_HEIGHT), math.max(lo.Z, -halfHole)),
						Vector3.new(hi.X, hi.Y, math.min(hi.Z, halfHole))
					)
					hidden[part] = part.Transparency
					part.Transparency = 1
				end
			end
		end
		local restore = Instance.new("Folder")
		restore.Name = "HoleRestore"
		restore.Parent = workspace
		restore.Destroying:Connect(function()
			for part, transparency in hidden do
				part.Transparency = transparency
			end
		end)
		table.insert(liveCleanup, restore)
	end

	local function explode()
		fired = true
		blast.Transparency = 0
		openHole()
		shockwave.Transparency = 0.2
		glow.Brightness = 12
		flash.BackgroundTransparency = 0.05
		-- fire, hot sparks, a ball of dust and long streaks of fragments
		burst(blast, 60, {
			Texture = "rbxasset://textures/particles/fire_main.dds",
			Lifetime = NumberRange.new(0.6, 1.4),
			Speed = NumberRange.new(20, 55),
			SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 7), NumberSequenceKeypoint.new(1, 18) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
			Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(230, 70, 20)),
			LightEmission = 1,
		})
		burst(blast, 90, {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Lifetime = NumberRange.new(0.8, 2),
			Speed = NumberRange.new(40, 110),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -60, 0),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) }),
			Color = ColorSequence.new(Color3.fromRGB(255, 210, 110)),
			LightEmission = 1,
		})
		burst(crater, 40, {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Lifetime = NumberRange.new(3, 5),
			Speed = NumberRange.new(6, 26),
			SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 10), NumberSequenceKeypoint.new(1, 34) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
			Color = ColorSequence.new(Color3.fromRGB(70, 66, 62)),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-40, 40),
		})
		for _ = 1, 14 do -- big slabs of the wall itself
			local size = Vector3.new(rng:NextNumber(2, 5), rng:NextNumber(2, 4), rng:NextNumber(1, 2.5))
			local slab = makePart(
				size,
				CFrame.new(
					centre
						+ push * 1.2
						+ Vector3.new(rng:NextNumber(-2, 2), rng:NextNumber(-4, 4), rng:NextNumber(-4, 4))
				) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0),
				Color3.fromRGB(196, 186, 168),
				Enum.Material.Limestone,
				liveCleanup
			)
			slab.Anchored = false
			slab.CanCollide = true
			slab.AssemblyLinearVelocity = push * rng:NextNumber(18, 45)
				+ Vector3.new(rng:NextNumber(-10, 10), rng:NextNumber(10, 30), rng:NextNumber(-14, 14))
			slab.AssemblyAngularVelocity =
				Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-6, 6), rng:NextNumber(-6, 6))
			Debris:AddItem(slab, 4)
		end
		for _ = 1, 28 do
			local size = rng:NextNumber(0.6, 2)
			local chunk = makePart(
				Vector3.one * size,
				CFrame.new(
					centre
						+ push * 1.5
						+ Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), rng:NextNumber(-3, 3))
				) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0),
				Color3.fromRGB(110, 106, 100),
				Enum.Material.Concrete,
				liveCleanup
			)
			chunk.Anchored = false
			chunk.CanCollide = true
			chunk.AssemblyLinearVelocity = push * rng:NextNumber(30, 65)
				+ Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(8, 28), rng:NextNumber(-12, 12))
			chunk.AssemblyAngularVelocity =
				Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8))
			Debris:AddItem(chunk, 4)
		end
		local smoke = Instance.new("Smoke")
		smoke.Size = 12
		smoke.Opacity = 0.5
		smoke.RiseVelocity = 6
		smoke.Parent = crater
	end

	return {
		beats = { { at = 0, fov = 64 }, { at = BLAST, fov = 56 }, { at = 4.6, fov = 52 } },
		setup = function(cleanup)
			liveCleanup = cleanup
			local colors = thiefColors()
			local plain = CosmeticCatalogue.Resolve(nil, "Outfit").Color
			placer = HeliModel.Figure(Color3.fromRGB(16, 16, 20)) -- all in black
			table.insert(cleanup, placer.Model)
			for i = 1, math.clamp(#colors - 1, 2, 3) do
				crew[i] = HeliModel.Figure(colors[i] or plain)
				table.insert(cleanup, crew[i].Model)
			end
			local at = ground - into * 3.6 + Vector3.yAxis * 0.4 + along * 0.5
			for i = -1, 1 do
				local stick = makePart(
					Vector3.new(2.4, 0.55, 0.55),
					CFrame.lookAt(at + along * i * 0.6, at + along * i * 0.6 + along)
						* CFrame.Angles(0, 0, 0)
						* CFrame.Angles(0, 0, math.pi / 2),
					Color3.fromRGB(190, 30, 28),
					Enum.Material.SmoothPlastic,
					cleanup
				)
				stick.Shape = Enum.PartType.Cylinder
				stick.Transparency = 1
				table.insert(dynamite, stick)
			end
			spark = makePart(
				Vector3.one * 0.5,
				CFrame.new(at + Vector3.yAxis * 1.5),
				Color3.fromRGB(255, 190, 70),
				Enum.Material.Neon,
				cleanup
			)
			spark.Shape = Enum.PartType.Ball
			spark.Transparency = 1
			local fuse = Instance.new("PointLight")
			fuse.Color = Color3.fromRGB(255, 170, 60)
			fuse.Range = 10
			fuse.Brightness = 2
			fuse.Parent = spark
			blast = makePart(
				Vector3.one * 2,
				CFrame.new(centre + push),
				Color3.fromRGB(255, 160, 40),
				Enum.Material.Neon,
				cleanup
			)
			blast.Shape = Enum.PartType.Ball
			blast.Transparency = 1
			glow = Instance.new("PointLight")
			glow.Color = Color3.fromRGB(255, 170, 70)
			glow.Range = 80
			glow.Brightness = 0
			glow.Parent = blast
			-- A ring that races out across the ground from the blast
			shockwave = makePart(
				Vector3.new(0.6, 2, 2),
				CFrame.new(centre + push * 1.5 - Vector3.yAxis * 4.5) * CFrame.Angles(0, 0, math.pi / 2),
				Color3.fromRGB(255, 226, 170),
				Enum.Material.Neon,
				cleanup
			)
			shockwave.Shape = Enum.PartType.Cylinder
			shockwave.Transparency = 1
			-- The hole as seen from the camera's side of the wall.
			crater = makePart(
				Vector3.new(0.6, 10, 9),
				wall * CFrame.new(if fromInside then 0.4 else -0.4, 5, 0),
				Color3.fromRGB(22, 20, 20),
				Enum.Material.Slate,
				cleanup
			)
			crater.Transparency = 1
			if fromInside then -- a soft light, so the room shows before the blast even in a guard's darkness
				local lamp = makePart(
					Vector3.one * 0.2,
					CFrame.new(centre + into * 14 + Vector3.yAxis * 8),
					Color3.new(),
					Enum.Material.SmoothPlastic,
					cleanup
				)
				lamp.Transparency = 1
				local light = Instance.new("PointLight")
				light.Color = Color3.fromRGB(170, 190, 225)
				light.Range = 36
				light.Brightness = 1
				light.Parent = lamp
			end
		end,
		frame = function(t: number)
			if t >= BLAST and not fired then
				explode()
			end
			if fired then
				local age = t - BLAST
				blast.Size = Vector3.one * (2 + 40 * between(age, 0, 0.5))
				blast.Transparency = math.clamp(age / 0.8, 0, 1)
				flash.BackgroundTransparency = math.clamp(0.05 + age / 0.6, 0, 1)
				glow.Brightness = 12 * math.exp(-age * 2.2)
				local reach = 6 + 120 * between(age, 0, 1.1)
				shockwave.Size = Vector3.new(0.6, reach, reach)
				shockwave.Transparency = math.clamp(0.2 + age / 1.1, 0, 1)
			end
			-- The thief in black: crouches to set the dynamite, walks away, watches, then runs in with the others.
			local crouch = between(t, 0.35, 0.8) * (1 - between(t, 1.3, 1.65))
			local walk = between(t, 1.65, 3.0)
			local feet = walkFrom + away * walk
			for _, stick in dynamite do
				stick.Transparency = if t >= 0.8 and not fired then 0 else 1
			end
			spark.Transparency = if t >= 1.3 and not fired and t % 0.16 < 0.1 then 0 else 1
			local toWall = into
			local heading = if t < 1.65 then toWall else away.Unit:Lerp(toWall, between(t, 2.95, 3.3)).Unit
			local walking = t >= 1.65 and t < 3.0
			if t < RUN then
				stand(
					placer,
					feet,
					heading,
					70 * crouch,
					-120 * crouch,
					60 * crouch,
					if walking then 35 * math.sin(t * 11) else 0
				)
			else
				runIn(placer, walkTo, RUN, t)
			end
			for i, figure in crew do
				local from = ground - into * (30 + 4 * i) + along * ((i - 1.5) * 7)
				if t < RUN - 0.3 then
					stand(figure, from - Vector3.yAxis * 500, into, 0, 0, 0) -- not in shot until it runs
				else
					runIn(figure, from, RUN + 0.25 * i, t)
				end
			end
			-- A slow push-in towards the wall, which the blast then rocks.
			local far = if fromInside then BreachLayout.INSIDE_CAMERA else 52
			local back = far - (if fromInside then 8 else 14) * between(t, 0, 5.5)
			local from = centre + push * back + Vector3.yAxis * (if fromInside then 4 else 6)
			local rock = if fired then 1.8 * math.exp(-(t - BLAST) * 1.1) else 0.05
			camera.CFrame = shake(CFrame.lookAt(from, centre), rock)
			return centre
		end,
	}
end

-- ------------------------------------------------------------------ the painting door and the stragglers

-- A figure with its feet at `feet`, facing the flat direction `heading`.
local function standAt(
	figure: HeliModel.Figure,
	feet: Vector3,
	heading: Vector3,
	hip: number,
	knee: number,
	arm: number,
	stride: number?
)
	local at = feet + Vector3.yAxis * HeliModel.RootHeight(hip, knee)
	figure.Pose(CFrame.lookAt(at, at + heading * Vector3.new(1, 0, 1)), hip, knee, arm, stride)
end

-- Walks or runs a figure along the floor from `from` to `to`, `speed` studs a second from `began`, then stands it there.
local function walkTo(figure: HeliModel.Figure, from: Vector3, to: Vector3, began: number, t: number, speed: number)
	local length = (to - from).Magnitude
	local travelled = math.clamp((t - began) * speed, 0, length)
	local moving = t > began and travelled < length
	local stride = if moving then math.min(35 + speed, 55) * math.sin((t - began) * speed * 0.6) else 0
	standAt(figure, from:Lerp(to, travelled / length), to - from, 0, 0, if moving then 30 else 0, stride)
end

local function softLight(at: Vector3, color: Color3, range: number, brightness: number, cleanup: { Instance })
	local holder = makePart(Vector3.one * 0.2, CFrame.new(at), color, Enum.Material.SmoothPlastic, cleanup)
	holder.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Parent = holder
end

-- Runs `undo` when the cutscene's things are destroyed.
local function onCleanup(cleanup: { Instance }, undo: () -> ())
	local marker = Instance.new("Folder")
	marker.Name = "CutsceneUndo"
	marker.Parent = workspace
	marker.Destroying:Connect(undo)
	table.insert(cleanup, marker)
end

local function paintingScene(wall: CFrame): Scene
	local into = wall.RightVector
	local along = wall.LookVector -- to the right, for someone facing the canvas; it is hinged on the left
	local centre = wall * BreachLayout.PAINTING_CENTRE
	local sill = centre.Y - 5.1
	local SWING, SWING_TIME, OUT = 1.3, 1.3, 2.6 -- seconds: the latch, the swing, the first thief
	local HINGE = CFrame.new(centre - along * 9.2)
	local swinging: { { part: BasePart, from: CFrame } } = {}
	local crew: { HeliModel.Figure } = {}
	local clicked = false

	-- Feet of the thief in lane `lane` (-1, 0, 1), `age` seconds after it sets off: through the gap, a hop down, a walk.
	local function climbOut(figure: HeliModel.Figure, lane: number, age: number)
		local across = along * lane * 3
		local base = Vector3.new(wall.X, 0, wall.Z)
		local behind = base - into * 3.5 + across + Vector3.yAxis * sill
		local lip = base + into * 0.8 + across + Vector3.yAxis * sill
		local landing = base + into * 4 + along * lane * 4.5 + Vector3.yAxis * wall.Y
		local spawnAt = base + into * 6 + along * lane * 5 + Vector3.yAxis * wall.Y
		if age < 0 then
			standAt(figure, behind - Vector3.yAxis * 500, into, 0, 0, 0)
		elseif age < 0.7 then
			walkTo(figure, behind, lip, 0, age, (lip - behind).Magnitude / 0.7)
		elseif age < 1.2 then
			local a = (age - 0.7) / 0.5
			local feet = lip:Lerp(landing, a) + Vector3.yAxis * math.sin(a * math.pi) * 2
			standAt(figure, feet, into, 40, -80, 90)
		else
			walkTo(figure, landing, spawnAt, 1.2, age, 8)
		end
	end

	return {
		beats = { { at = 0, fov = 54 }, { at = SWING, fov = 50 }, { at = OUT, fov = 62 } },
		setup = function(cleanup)
			local museum = workspace:FindFirstChild("Museum")
			for _, part in if museum then museum:GetDescendants() else {} do
				if not (part:IsA("BasePart") and math.max(part.Size.X, part.Size.Y, part.Size.Z) > 10) then
					continue
				end
				local offset = wall:PointToObjectSpace(part.Position) - BreachLayout.PAINTING_CENTRE
				if math.abs(offset.Z) < 1 and math.abs(offset.Y) < 1.5 and offset.X > -0.6 and offset.X < 0.6 then
					-- the canvas and its frame: copies swing, the real ones are hidden meanwhile
					local copy = part:Clone()
					copy.CanCollide = false
					copy.CanQuery = false
					copy.Parent = workspace
					table.insert(cleanup, copy)
					table.insert(swinging, { part = copy, from = copy.CFrame })
					local faces = {}
					for _, child in part:GetChildren() do
						if child:IsA("SurfaceGui") and child.Enabled then
							child.Enabled = false
							table.insert(faces, child)
						end
					end
					part.LocalTransparencyModifier = 1
					onCleanup(cleanup, function()
						part.LocalTransparencyModifier = 0
						for _, face in faces do
							face.Enabled = true
						end
					end)
				end
			end
			local gap = makePart(
				Vector3.new(0.06, 10, 16),
				wall * CFrame.new(BreachLayout.PAINTING_CENTRE + Vector3.new(-0.15, 0, 0)),
				Color3.new(),
				Enum.Material.Neon,
				cleanup
			)
			gap.Transparency = 0
			local colors = thiefColors()
			local plain = CosmeticCatalogue.Resolve(nil, "Outfit").Color
			for i = 1, math.clamp(#colors, 2, 3) do
				crew[i] = HeliModel.Figure(colors[i] or plain)
				table.insert(cleanup, crew[i].Model)
			end
			softLight(centre + into * 9 + Vector3.yAxis * 5, Color3.fromRGB(170, 190, 230), 34, 0.8, cleanup)
			softLight(centre + into * 3 - Vector3.yAxis * 6, Color3.fromRGB(255, 190, 110), 14, 0.6, cleanup)
		end,
		frame = function(t: number)
			if t >= SWING - 0.2 and not clicked then
				clicked = true
				SoundBank.PlayOnce("FuseTrip", gui)
			end
			local turn = CFrame.fromAxisAngle(along:Cross(into), math.rad(105) * between(t, SWING, SWING + SWING_TIME))
			for _, entry in swinging do
				entry.part.CFrame = HINGE * turn * HINGE:Inverse() * entry.from
			end
			for i, figure in crew do
				climbOut(figure, i - 2, t - OUT - 0.6 * (i - 1))
			end
			local from = Vector3.new(wall.X, wall.Y + 9, wall.Z)
				+ into * (25 - 8 * between(t, 0, 5.5))
				+ along * (14 - 2 * between(t, 2.6, 5.5))
			local focus = centre - Vector3.yAxis * (2 + 3 * between(t, 3.2, 5))
			camera.CFrame = shake(CFrame.lookAt(from, focus), 0.03)
			return focus
		end,
	}
end

local function stragglersScene(): Scene
	local function over(at: Vector3): Vector3
		return MuseumPlan.Origin * at
	end
	local PAN = 2.6 -- the cut from the doors to the statues
	local DROPS = { 3, 3.9, 4.5, 5.1 } -- when each statue in BreachLayout.STRAGGLERS comes to life
	local GUARD_AT, GUARD_TO = over(Vector3.new(0, 0, 146)), over(Vector3.new(-9, 0, 108))
	type Straggler = {
		figure: HeliModel.Figure,
		statue: { BasePart },
		eyes: { Part },
		feet: Vector3, -- on the plinth
		heading: Vector3,
		floor: Vector3,
		to: Vector3,
	}
	local guard: HeliModel.Figure
	local cap: Part
	local stragglers: { [number]: Straggler } = {}
	local locked = false

	-- The museum's statue standing on the spot (from the origin), and its hitbox.
	local function findStatue(spot: Vector3): (Model?, BasePart?)
		local museum = workspace:FindFirstChild("Museum")
		local room = museum and museum:FindFirstChild("Room_Entrance")
		for _, model in if room then room:GetDescendants() else {} do
			local hitbox = model:FindFirstChild("Hitbox")
			if model:IsA("Model") and hitbox and hitbox:IsA("BasePart") then
				if ((hitbox.Position - over(spot)) * Vector3.new(1, 0, 1)).Magnitude < 2 then
					return model, hitbox
				end
			end
		end
		return nil, nil
	end

	return {
		beats = { { at = 0, fov = 56 }, { at = PAN, fov = 66 } },
		setup = function(cleanup)
			guard = HeliModel.Figure(Color3.fromRGB(34, 48, 92))
			table.insert(cleanup, guard.Model)
			cap = makePart(
				Vector3.new(1.6, 0.5, 1.6),
				CFrame.new(),
				Color3.fromRGB(18, 22, 44),
				Enum.Material.Fabric,
				cleanup
			)
			for i, spot in BreachLayout.STRAGGLERS do
				local model, hitbox = findStatue(spot.Statue)
				if not (model and hitbox) then
					continue
				end
				local statue: { BasePart } = {}
				for _, part in model:GetDescendants() do
					if part:IsA("BasePart") and part.Transparency < 1 then
						table.insert(statue, part)
					end
				end
				onCleanup(cleanup, function()
					for _, part in statue do
						part.LocalTransparencyModifier = 0
					end
				end)
				local figure = HeliModel.Figure(CosmeticCatalogue.Resolve(nil, "Outfit").Color)
				table.insert(cleanup, figure.Model)
				local heading = hitbox.CFrame.LookVector * Vector3.new(1, 0, 1)
				local head = model:FindFirstChild("Head")
				local face = if head and head:IsA("BasePart")
					then head.Position
					else hitbox.Position + Vector3.yAxis * 2
				local eyes = {}
				for _, side in { -0.25, 0.25 } do
					local eye = makePart(
						Vector3.new(0.22, 0.14, 0.1),
						CFrame.lookAt(face, face + heading) * CFrame.new(side, 0.1, -0.68),
						Color3.fromRGB(235, 250, 255),
						Enum.Material.Neon,
						cleanup
					)
					eye.Transparency = 1
					table.insert(eyes, eye)
				end
				local feet = hitbox.Position - Vector3.yAxis * (hitbox.Size.Y / 2)
				local to = over(spot.Spawn)
				local away = ((to - feet) * Vector3.new(1, 0, 1)).Unit
				stragglers[i] = {
					figure = figure,
					statue = statue,
					eyes = eyes,
					feet = feet,
					heading = heading,
					floor = Vector3.new(feet.X, to.Y, feet.Z) + away * 3,
					to = to,
				}
				softLight(feet + Vector3.yAxis * 8 + away * 5, Color3.fromRGB(170, 190, 230), 18, 0.6, cleanup)
			end
			softLight(over(Vector3.new(0, 12, 136)), Color3.fromRGB(255, 214, 160), 30, 0.7, cleanup)
		end,
		frame = function(t: number)
			-- The guard turns the key, then walks off down the hall.
			local south = over(Vector3.new(0, 0, 1)) - over(Vector3.zero)
			if t < 1.3 then
				standAt(guard, GUARD_AT, south, 0, 0, 85 * between(t, 0.1, 0.6) * (1 - between(t, 1.1, 1.3)))
			else
				walkTo(guard, GUARD_AT, GUARD_TO, 1.3, t, 14)
			end
			local guardHead = guard.Model:GetChildren()[2] :: BasePart
			cap.CFrame = guardHead.CFrame * CFrame.new(0, 0.75, 0)
			if t >= 0.9 and not locked then
				locked = true
				SoundBank.PlayOnce("FuseTrip", gui)
			end

			for i, straggler in stragglers do
				local age = t - DROPS[i]
				for _, eye in straggler.eyes do
					eye.Transparency = if age > -0.6 and age < 0 and (age % 0.3) < 0.2 then 0 else 1
				end
				for _, part in straggler.statue do
					part.LocalTransparencyModifier = if age < 0 then 0 else 1
				end
				if age < 0 then
					standAt(straggler.figure, straggler.feet - Vector3.yAxis * 500, straggler.heading, 0, 0, 0)
				elseif age < 0.35 then -- the pose drops
					local slump = between(age, 0, 0.2)
					standAt(straggler.figure, straggler.feet, straggler.heading, 25 * slump, -50 * slump, 15)
				elseif age < 0.8 then -- off the plinth
					local a = (age - 0.35) / 0.45
					local feet = straggler.feet:Lerp(straggler.floor, a) + Vector3.yAxis * math.sin(a * math.pi) * 2
					standAt(straggler.figure, feet, straggler.to - straggler.feet, 40, -80, 70)
				else
					walkTo(straggler.figure, straggler.floor, straggler.to, 0.8, age, 20)
				end
			end

			local from, focus
			if t < PAN then
				from = over(Vector3.new(11, 9, 110)):Lerp(over(Vector3.new(8, 8, 118)), between(t, 0, PAN))
				focus = over(Vector3.new(-1, 5, 146))
			else
				-- starts on the near side of the information board that stands in front of the first statue
				from = over(Vector3.new(-10, 14, 84)):Lerp(over(Vector3.new(6, 17, 101)), between(t, 3.3, 4.7))
				focus = over(Vector3.new(-30, 5, 96)):Lerp(over(Vector3.new(2, 4, 137)), between(t, 3.3, 4.7))
			end
			camera.CFrame = shake(CFrame.lookAt(from, focus), 0.03)
			return focus
		end,
	}
end

-- ------------------------------------------------------------------ playing it

-- The final move: the camera arcs round to the side of the local character and settles behind it, where the default
-- camera sits, while the bars slide away and the field of view returns to the game's.
-- Ends the camera 12 studs behind the character, or in front of it when `inFront` (T111: a wall-blast thief stands just
-- inside the wall facing in, so "behind" would be outside the wall).
local function swoopBehindCharacter(seconds: number, inFront: boolean?)
	-- The server moves everyone into the museum as the game starts, so the swoop waits for that and follows the character.
	local waited = os.clock()
	while workspace:GetAttribute("RoundState") ~= "InGame" and os.clock() - waited < 2 do
		RunService.RenderStepped:Wait()
	end
	local function getRoot(): BasePart?
		local character = player.Character
		return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	if not getRoot() then
		return
	end
	local start = camera.CFrame

	tweenBars(0, seconds, Enum.EasingStyle.Sine)
	TweenService:Create(camera, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		FieldOfView = GAME_FOV,
	}):Play()
	local began = os.clock()
	while true do
		local a = math.clamp((os.clock() - began) / seconds, 0, 1)
		local eased = smooth(a)
		local root = getRoot()
		if not root then
			break
		end
		local focus = root.Position + Vector3.yAxis * 2
		local behind = root.Position + root.CFrame.LookVector * (if inFront then 12 else -12) + Vector3.yAxis * 5
		local side = root.Position + root.CFrame.RightVector * 14 + Vector3.yAxis * 10 -- the bend of the arc
		local goal = CFrame.lookAt(behind, focus)
		local position = start.Position:Lerp(side, eased):Lerp(side:Lerp(behind, eased), eased) -- quadratic Bezier
		camera.CFrame = CFrame.new(position) * start.Rotation:Lerp(goal.Rotation, eased)
		if a >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	end
end

local function play(kind: string, entry: CFrame)
	local scene = if kind == "Helicopter"
		then helicopterScene(entry)
		elseif kind == "Painting" then paintingScene(entry)
		elseif kind == "Stragglers" then stragglersScene()
		else wallBlastScene(entry, workspace:GetAttribute("BreachInside") == true)
	local cleanup: { Instance } = {}
	local skipped = workspace:GetAttribute("IntroSkipped") == true -- set by the server once a majority has voted
	local voted = false
	local fovTween: Tween? = nil

	-- The key sink below stops the keys; this also stops touch and gamepad movement when the default controls exist.
	local voteRemote = ReplicatedStorage:WaitForChild("IntroSkipVote") :: RemoteEvent
	local function refreshButton()
		local needed = workspace:GetAttribute("IntroSkipNeeded") or 1
		local count = if needed > 1 then ` {workspace:GetAttribute("IntroSkipVotes") or 0}/{needed}` else ""
		skipButton.Text = (if voted then "Voted to skip" else "[Space / A / Tap to Skip]") .. count
		-- On a touch screen the jump button is in the corner: sit to the left of it
		local touch = game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch
		skipButton.Position = UDim2.new(1, if touch then -110 else -16, 1 - BARS, -8)
	end
	local function vote()
		if not voted then
			voted = true
			voteRemote:FireServer()
			refreshButton()
		end
	end
	refreshButton()
	local watching = {
		workspace:GetAttributeChangedSignal("IntroSkipped"):Connect(function()
			skipped = workspace:GetAttribute("IntroSkipped") == true
		end),
		workspace:GetAttributeChangedSignal("IntroSkipVotes"):Connect(refreshButton),
		workspace:GetAttributeChangedSignal("IntroSkipNeeded"):Connect(refreshButton),
	}

	local module = player:WaitForChild("PlayerScripts"):FindFirstChild("PlayerModule")
	local controls = if module then (require(module :: ModuleScript) :: any):GetControls() else nil
	if controls then
		controls:Disable()
	end
	ContextActionService:BindActionAtPriority(ACTION, function(_, state, input)
		if
			state == Enum.UserInputState.Begin
			and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA)
		then
			vote()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.UserInputType.Keyboard, Enum.UserInputType.Gamepad1)
	table.insert(
		watching,
		skipButton.Activated:Connect(function()
			vote()
		end)
	)

	-- Only exists while the cutscene does: `endScene` destroys it, so it never runs in a round, skipped or not.
	local blur = Instance.new("DepthOfFieldEffect")
	blur.Name = "IntroCutsceneBlur"
	blur.FarIntensity = FAR_BLUR
	blur.NearIntensity = 0
	blur.InFocusRadius = 40
	blur.FocusDistance = 60
	blur.Parent = Lighting

	-- Everything the scene drew or changed, undone. The one cleanup for the end and for a skip.
	local function endScene()
		for _, connection in watching do
			connection:Disconnect()
		end
		if fovTween then
			fovTween:Cancel()
		end
		blur:Destroy()
		for _, instance in cleanup do
			instance:Destroy()
		end
		flash.BackgroundTransparency = 1
	end

	camera.CameraType = Enum.CameraType.Scriptable
	gui.Enabled = true
	flash.BackgroundTransparency = 1
	tweenBars(BARS, BARS_IN, Enum.EasingStyle.Sine)

	local ok, err = pcall(function()
		scene.setup(cleanup)
		local started = os.clock()
		local beat = 1
		while not skipped do
			local t = os.clock() - started
			if t >= BreachLayout.IntroTime(kind) then
				break
			end
			-- Each waypoint eases the field of view towards its own until the next one.
			local beats = scene.beats
			while beat <= #beats and t >= beats[beat].at do
				local nextAt = if beats[beat + 1] then beats[beat + 1].at else beats[beat].at + 1.5
				local tween = TweenService:Create(
					camera,
					TweenInfo.new(nextAt - beats[beat].at, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
					{ FieldOfView = beats[beat].fov }
				)
				fovTween = tween
				tween:Play()
				beat += 1
			end
			local focus = scene.frame(t)
			blur.FocusDistance = (camera.CFrame.Position - focus).Magnitude
			RunService.RenderStepped:Wait()
		end
	end)
	if not ok then
		warn(`Intro cutscene failed: {err}`)
	end

	endScene()
	local swooped, swoopError =
		pcall(swoopBehindCharacter, if skipped then SWOOP_SKIPPED else SWOOP, kind == "WallBlast" or kind == "Painting")
	if not swooped then
		warn(`Intro cutscene swoop failed: {swoopError}`)
	end

	ContextActionService:UnbindAction(ACTION)
	if controls then
		controls:Enable()
	end
	gui.Enabled = false
	for _, bar in bars do
		bar.Size = UDim2.fromScale(1, 0)
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	camera.FieldOfView = GAME_FOV
	camera.CameraType = Enum.CameraType.Custom
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

local function onBreach()
	local kind = workspace:GetAttribute("BreachType")
	local entry = workspace:GetAttribute("BreachCFrame")
	local startsAt = workspace:GetAttribute("BreachStartsAt")
	if playing or not (kind and entry and startsAt) then
		return
	end
	if workspace:GetServerTimeNow() - startsAt > LATE then -- joined too late to see it
		return
	end
	playing = true
	player:SetAttribute("IntroPlaying", true) -- CameraManager holds back the guard's first person
	local ok, err = pcall(play, kind, entry)
	player:SetAttribute("IntroPlaying", nil)
	playing = false
	if not ok then
		warn(`Intro cutscene failed: {err}`)
	end
end

workspace:GetAttributeChangedSignal("BreachStartsAt"):Connect(onBreach)
task.spawn(onBreach)
