-- Checks what happens to carried loot when a thief is caught. Run from the repo root: lune run tests/drop
-- Runs the real ArtifactService against small stand-ins for the Roblox objects it touches, and asserts that a piece is
-- never duplicated or lost between stealing, being caught, picking it up again, smuggling it out and the next round.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local function signal()
	local handlers = {}
	return {
		Connect = function(_, handler)
			table.insert(handlers, handler)
		end,
		Once = function(_, handler)
			table.insert(handlers, handler)
		end,
		Fire = function(_, ...)
			for _, handler in handlers do
				handler(...)
			end
		end,
	}
end

local Object = {}
local function new(class: string, name: string?): any
	local data: any =
		{ ClassName = class, Name = name or class, children = {}, attributes = {}, changed = {}, Enabled = true }
	data.Destroying, data.Triggered, data.PromptButtonHoldBegan = signal(), signal(), signal()
	return setmetatable({ data = data }, Object)
end
Object.__index = function(self, key)
	return rawget(self, "data")[key] or Object[key]
end
Object.__newindex = function(self, key, value)
	local data = rawget(self, "data")
	if key == "Parent" then
		if data.Parent then
			table.remove(data.Parent.children, table.find(data.Parent.children, self))
		end
		if value then
			table.insert(value.children, self)
		end
	end
	data[key] = value
	if key == "CFrame" then
		data.Position = value.Position
	end
end
function Object:IsA(class)
	return self.ClassName == class or (class == "BasePart" and self.ClassName == "Part")
end
function Object:GetChildren()
	return table.clone(self.children)
end
function Object:GetDescendants()
	local all = {}
	for _, child in self.children do
		table.insert(all, child)
		for _, inner in child:GetDescendants() do
			table.insert(all, inner)
		end
	end
	return all
end
function Object:FindFirstChild(name)
	for _, child in self.children do
		if child.Name == name then
			return child
		end
	end
	return nil
end
function Object:FindFirstChildOfClass(class)
	for _, child in self.children do
		if child.ClassName == class then
			return child
		end
	end
	return nil
end
function Object:FindFirstChildWhichIsA(class)
	for _, child in self.children do
		if child:IsA(class) then
			return child
		end
	end
	return nil
end
Object.WaitForChild = Object.FindFirstChild
function Object:IsDescendantOf(ancestor)
	local at = self.Parent
	while at and at ~= ancestor do
		at = at.Parent
	end
	return at == ancestor
end
function Object:GetAttribute(name)
	return self.attributes[name]
end
function Object:GetAttributeChangedSignal(name)
	self.changed[name] = self.changed[name] or signal()
	return self.changed[name]
end
function Object:SetAttribute(name, value)
	if self.attributes[name] == value then
		return
	end
	self.attributes[name] = value
	if self.changed[name] then
		self.changed[name]:Fire()
	end
end
function Object:Destroy()
	self.Destroying:Fire()
	for _, child in self:GetChildren() do
		child:Destroy()
	end
	self.Parent = nil
end
-- A model is where its first part is.
function Object:GetPivot()
	return CFrame.new(self:FindFirstChildWhichIsA("BasePart").Position)
end
function Object:PivotTo(target)
	local move = target.Position - self:GetPivot().Position
	for _, part in self:GetChildren() do
		if part:IsA("BasePart") then
			part.Position += move
		end
	end
end
function Object:GetBoundingBox()
	return self:GetPivot(), Vector3.one
end
function Object:GetExtentsSize()
	return Vector3.one
end

local tags: { [string]: { any } } = {}
local collection = {
	AddTag = function(_, instance, tag)
		tags[tag] = tags[tag] or {}
		table.insert(tags[tag], instance)
	end,
	RemoveTag = function(_, instance, tag)
		table.remove(tags[tag], table.find(tags[tag], instance))
	end,
	GetTagged = function(_, tag)
		return table.clone(tags[tag] or {})
	end,
	GetInstanceAddedSignal = signal,
	GetInstanceRemovedSignal = signal,
}

local players = {}
local playerService = {
	GetPlayers = function()
		return table.clone(players)
	end,
	PlayerAdded = signal(),
	PlayerRemoving = signal(),
}

local world = new("Workspace")
rawget(world, "data").Raycast = function(_, origin, direction)
	return if direction.Y < 0 then { Position = Vector3.new(origin.X, 0, origin.Z) } else nil
end

local function part(name: string, parent: any, at: any): any
	local made = new("Part", name)
	made.Position, made.Size = at, Vector3.one
	made.CFrame = CFrame.new(at)
	made.Anchored, made.CanCollide, made.CanQuery, made.Massless = true, true, true, false
	made.Parent = parent
	return made
end

local function join(name: string, team: string): any
	local player = new("Player", name)
	local character = new("Model", name)
	character.Parent = world
	local torso = part("UpperTorso", character, Vector3.new(0, 3, 0))
	local humanoid = new("Humanoid")
	humanoid.Health, humanoid.RootPart, humanoid.Died = 100, torso, signal()
	humanoid.Parent = character
	player.Character, player.Team = character, { Name = team }
	player.CharacterAdded, player.CharacterRemoving = signal(), signal()
	table.insert(players, player)
	return player
end

local function stand(name: string, value: number, x: number): (any, any)
	local made = part("ArtifactStand", world, Vector3.new(x, 1, 0))
	made:SetAttribute("Value", value)
	made:SetAttribute("Weight", 2)
	local model = new("Model", name)
	part("Jewel", model, Vector3.new(x, 3, 0))
	model.Parent = made
	collection:AddTag(made, "ArtifactStand")
	return made, model
end

local first, second, third = join("First", "Thieves"), join("Second", "Thieves"), join("Third", "Thieves")
local guard = join("Guard", "Guards")
local ringStand, ring = stand("Ring", 500, 20)
local eggStand, egg = stand("Egg", 300, 30)
local vase = part("Vase", world, Vector3.new(40, 1, 0))
collection:AddTag(vase, "BlendProp")
local exit = part("Exit", world, Vector3.new(50, 1, 0))
collection:AddTag(exit, "ThiefExit")

local stubs = {
	Loot = {
		MAX_CARRY = 10,
		money = tostring,
		propKind = function(name)
			return name
		end,
		propValue = function()
			return 40
		end,
		roomCap = function()
			return math.huge
		end,
	},
	-- Nothing here stands in a room, so the per-room cap (covered by tests/loot) never applies.
	MuseumPlan = {
		RoomAt = function()
			return nil
		end,
	},
	SoundBank = {
		CreateAt = function()
			return { Play = function() end }
		end,
	},
	ThiefController = {
		Tell = function() end,
		IsFigure = function()
			return false
		end,
	},
	RoundStats = { Add = function() end },
}
local services = {
	CollectionService = collection,
	Debris = { AddItem = function() end },
	Players = playerService,
	ReplicatedStorage = stubs,
	ServerScriptService = stubs,
}
local ArtifactService = luau.load(fs.readFile("src/server/ArtifactService.luau"), {
	debugName = "ArtifactService",
	injectGlobals = true,
	environment = {
		game = {
			GetService = function(_, name)
				return services[name]
			end,
		},
		workspace = world,
		require = function(module)
			return module
		end,
		task = task,
		CFrame = CFrame,
		Vector3 = Vector3,
		Enum = roblox.Enum,
		Instance = { new = new },
		RaycastParams = {
			new = function()
				return {}
			end,
		},
	},
})()
ArtifactService.Start()

local function hold(parent: any, name: string, player: any)
	local prompt = parent:FindFirstChild(name)
	if prompt then
		prompt.Triggered:Fire(player)
	end
end
local function value(player: any): number
	return player:GetAttribute("CarryValue") or 0
end
local function dropped(): number
	return #collection:GetTagged("DroppedLoot")
end

-- A caught thief's pieces fall where they were caught, not back on their stands.
hold(ringStand, "StealPrompt", first)
hold(eggStand, "StealPrompt", first)
assert(value(first) == 800, "both pieces are carried")
ArtifactService.DropAt(first, Vector3.new(100, 3, 100))
assert(value(first) == 0 and dropped() == 2, "both pieces are on the floor")
for _, model in { ring, egg } do
	local at = model:GetPivot().Position
	assert(at.Y == 0.5 and (at - Vector3.new(100, 0.5, 100)).Magnitude < 2, "a piece rests on the floor by the catch")
end
first.Team = nil
first.CharacterRemoving:Fire() -- the body goes after the catch
assert(dropped() == 2 and ring:GetPivot().Position.X > 50, "removing the body does not send them home")

-- A hold that finishes after the catch does nothing, and the stand offers nothing while its piece lies elsewhere.
hold(eggStand, "StealPrompt", first)
hold(eggStand, "StealPrompt", second)
assert(value(first) == 0 and value(second) == 0, "the empty stand gives nothing")

-- Only one thief gets a dropped piece, and a guard gets none.
local ringPart = ring:FindFirstChildWhichIsA("BasePart")
local ringPrompt = ringPart:FindFirstChild("StealPrompt")
ringPrompt.Triggered:Fire(guard)
assert(value(guard) == 0 and dropped() == 2, "a guard cannot take it")
ringPrompt.Triggered:Fire(second)
ringPrompt.Triggered:Fire(third)
assert(value(second) == 500 and value(third) == 0, "the piece exists once")
assert(dropped() == 1, "and leaves the map")

hold(exit, "EscapePrompt", second)
assert(world:GetAttribute("MoneyEscaped") == 500 and value(second) == 0, "carried out for its full value")

-- What is still lying there at the next round is cleared, and a grabbed prop goes back where it stood.
hold(vase, "GrabPrompt", third)
assert(value(third) == 40, "the vase is grabbed")
ArtifactService.DropAt(third, Vector3.new(60, 3, 60))
assert(dropped() == 2 and vase.Position == Vector3.new(60, 0.5, 60), "the vase lies where its carrier was caught")
ArtifactService.RestoreProps()
assert(dropped() == 0, "nothing is left on the floor")
assert(vase.Position == Vector3.new(40, 1, 0) and vase.Parent == world, "the vase is back")
assert(vase:FindFirstChild("GrabPrompt").Enabled and not vase:FindFirstChild("StealPrompt"), "and can be grabbed again")

print("dropped loot: ok")
