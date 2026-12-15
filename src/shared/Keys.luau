--!strict
-- What each action is called on screen, in one place, so the Help cards, the pose hint and the touch buttons agree. The
-- keys themselves are the InputBindings in the *Input models; a touch screen has a button per action instead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

export type Device = "Touch" | "Gamepad" | "Keyboard"

local KEY_LABELS: { [string]: string } = {
	LeftShift = "Shift",
	RightShift = "Shift",
	ButtonB = "B",
	ButtonY = "Y",
	ButtonX = "X",
	ButtonL1 = "L1",
	ButtonR1 = "R1",
	ButtonL3 = "L3",
	ButtonR3 = "R3",
	DPadLeft = "D-pad left",
	DPadRight = "D-pad right",
	DPadUp = "D-pad up",
	DPadDown = "D-pad down",
}

local Keys = {}

-- What the on-screen button for each action says (TouchControls, the accuse button and the tablet).
Keys.TOUCH = {
	TurnLeft = "◀",
	TurnRight = "▶",
	NextPose = "POSE",
	Sprint = "RUN",
	Camouflage = "BLEND",
	Taunt = "WAVE",
	Accuse = "ACCUSE",
	Power = "POWER",
	SwitchFeed = "SWITCH",
	Zoom = "ZOOM",
	Map = "MAP",
	Alerts = "NOISE",
	Alarm = "ALARM",
	Toggle = "MAP",
	Previous = "<",
	Next = ">",
	Ping = "PING",
	Mischief = "SPOOK",
	Help = "?",
} :: { [string]: string }

-- Names the quest server and the lobby panel share: the RemoteFunction a claim goes through and the player attribute (JSON,
-- from Challenges.View) the panel draws. The names are not saved, so they can change.
Keys.Quest = {
	Remote = "ClaimQuest",
	Attribute = "Quests",
}

-- The player's saved settings, each a boolean player attribute that is true or nil (PlayerDataService; the settings card in
-- HelpClient). "name" is also the attribute.
Keys.SETTINGS = {
	{ name = "ReducedMotion", label = "Reduce flashing and shake" },
	{ name = "LargeText", label = "Larger text" },
	{ name = "SoundOff", label = "Mute sounds" },
	{ name = "MusicOff", label = "Mute music" },
}
Keys.SettingRemote = "SetSetting"

-- How much bigger the local player wants the game's text. Client only.
function Keys.TextScale(): number
	return if game:GetService("Players").LocalPlayer:GetAttribute("LargeText") then 1.5 else 1
end

function Keys.Device(): Device
	local preferred = UserInputService.PreferredInput
	return if preferred == Enum.PreferredInput.Touch
		then "Touch"
		elseif preferred == Enum.PreferredInput.Gamepad then "Gamepad"
		else "Keyboard"
end

function Keys.Label(code: Enum.KeyCode): string
	return KEY_LABELS[code.Name] or code.Name
end

-- The name of an action's key or button on the device in use.
function Keys.Get(contextName: string, actionName: string): string
	local device = Keys.Device()
	if device == "Touch" then
		return Keys.TOUCH[actionName] or actionName
	end
	local context = ReplicatedStorage:WaitForChild(contextName)
	local binding = context:WaitForChild(actionName):WaitForChild(device) :: InputBinding
	return Keys.Label(binding.KeyCode)
end

return Keys
