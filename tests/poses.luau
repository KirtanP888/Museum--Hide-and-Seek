-- Run with `lune run tests/poses`: each statue against each pose.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Poses = luau.load(fs.readFile("src/shared/Poses.luau"), {
	debugName = "Poses",
	environment = { CFrame = roblox.CFrame },
	injectGlobals = true,
})()
local RoundRules = require("../src/shared/RoundRules")

local statues = {}
for _, pose in Poses do
	if pose.Statue then
		assert(not statues[pose.Statue], `two poses copy {pose.Statue}`)
		statues[pose.Statue] = pose.Name
	end
end
assert(next(statues), "no statue has a pose")

for statue, name in statues do
	for index, pose in Poses do
		local fits = RoundRules.PoseFits(Poses, statue, index)
		assert(fits == (pose.Name == name), `pose {pose.Name} on statue {statue}: fits = {fits}`)
	end
end
for index in Poses do
	assert(RoundRules.PoseFits(Poses, "SomeOtherFigure", index), "a figure with no pose of its own takes any")
	assert(RoundRules.PoseFits(Poses, nil, index), "so does one with no Statue name")
end

print("Every statue needs its own pose")
