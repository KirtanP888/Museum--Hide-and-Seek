-- Run the actual client script without a render loop. The timer may fire before the last animation frame.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Enum = roblox.Enum

local function signal()
	local event = {}
	function event:Connect(callback)
		self.fire = callback
	end
	return event
end

local events = { RoundState = signal(), RoundReplay = signal(), Revealing = signal() }
local function getSignal(_, name)
	return events[name]
end
local function getAttribute(self, name)
	return self[name]
end

local camera = { CameraType = Enum.CameraType.Custom }
local world = { CurrentCamera = camera, GetAttribute = getAttribute, GetAttributeChangedSignal = getSignal }
function world:Raycast()
	return nil
end
local gui = roblox.Instance.new("Folder")
local player = { GetAttribute = getAttribute, GetAttributeChangedSignal = getSignal }
function player:WaitForChild(name)
	assert(name == "PlayerGui")
	return gui
end
function player:SetAttribute(name, value)
	self[name] = value
end

local keyboard = signal()
local timers, shots = {}, {}
local services = {
	Players = { LocalPlayer = player },
	UserInputService = { InputBegan = keyboard },
	HttpService = {},
	TweenService = {},
}
function services:GetService(name)
	return assert(self[name], name)
end
function services.Players:GetPlayers()
	return {}
end
function services.HttpService:JSONDecode(name)
	return { thief = name, x = 1, y = 2, z = 3 }
end
function services.TweenService:Create()
	local shot = {}
	function shot:Play()
		self.PlaybackState = Enum.PlaybackState.Playing
	end
	function shot:Cancel()
		self.PlaybackState = Enum.PlaybackState.Cancelled
	end
	table.insert(shots, shot)
	return shot
end

local function delay(seconds, callback)
	assert(seconds == 5)
	table.insert(timers, callback)
end

local environment = {
	game = services,
	workspace = world,
	task = { delay = delay },
	TweenInfo = { new = table.pack },
	RaycastParams = { new = table.pack },
}
for _, name in { "Enum", "CFrame", "Vector2", "Vector3", "UDim2", "Color3", "Instance" } do
	environment[name] = roblox[name]
end
local source = fs.readFile("src/client/CatchReplay.client.luau")
luau.load(source, { injectGlobals = true, environment = environment })()

local function begin(id)
	world.RoundState = "PostGame"
	world.RoundReplay = id
	events.RoundReplay.fire()
	assert(camera.CameraType == Enum.CameraType.Scriptable and player.Replaying)
end

local function checkLobby()
	assert(not player.Replaying and not gui.CatchReplay.Enabled, "results still blocked")
	assert(camera.CameraType == Enum.CameraType.Custom, "camera still watching the museum")
	assert(camera.CameraSubject == player.Character.humanoid, "camera missed the lobby respawn")
end

begin("late frame")
player.Character = { humanoid = {} }
function player.Character:FindFirstChildOfClass(name)
	assert(name == "Humanoid")
	return self.humanoid
end
assert(shots[1].PlaybackState == Enum.PlaybackState.Playing)
timers[1]()
checkLobby()

begin("skip")
keyboard.fire({ KeyCode = Enum.KeyCode.Space })
checkLobby()

begin("next shot")
shots[3].PlaybackState = Enum.PlaybackState.Completed
timers[2]()
assert(player.Replaying, "a skipped shot ended the next replay")
timers[3]()
checkLobby()

begin("round reset")
world.RoundState = "Intermission"
events.RoundState.fire()
checkLobby()
timers[4]()
checkLobby()
return true
