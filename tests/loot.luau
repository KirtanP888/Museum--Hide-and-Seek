-- Checks that every round's money quota can be reached. Run from the repo root: lune run tests/loot
-- Places loot many times for 1 to 6 thieves and 3 to 14 spots, as MuseumSetup does, and asserts that the quota is never
-- more than the money placed or what the thieves can carry out, and that no piece is too heavy for one thief.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

-- Lune has no Random; a small seeded stand-in with the two methods Loot uses.
local function newRandom(seed: number)
	local state = seed
	local function next(): number
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
	return {
		NextInteger = function(_, low: number, high: number): number
			return low + math.floor(next() * (high - low + 1))
		end,
	}
end

-- Loot uses Roblox datatypes as globals, which a plain require doesn't see, so it is loaded with them.
local environment = { Vector3 = roblox.Vector3, Color3 = roblox.Color3, Enum = roblox.Enum }
local Loot = luau.load(fs.readFile("src/shared/Loot.luau"), {
	debugName = "Loot",
	environment = setmetatable(environment, { __index = _G }) :: any,
})()

local failures, runs = 0, 0
for thieves = 1, 6 do
	for spots = 3, 14 do
		for seed = 1, 300 do
			runs += 1
			local plan = Loot.plan(spots, thieves, newRandom(seed * 7919 + spots * 31 + thieves) :: any)
			local problem = nil
			if plan.Quota > plan.Placed then
				problem = "quota above the money placed"
			elseif plan.Quota > Loot.carryable(plan.Items, thieves) then
				problem = "quota above what the thieves can carry out"
			elseif #plan.Items ~= spots then
				problem = "wrong number of pieces"
			end
			for _, item in plan.Items do
				if item.Weight > Loot.MAX_CARRY then
					problem = `{item.Name} is too heavy for one thief`
				end
			end
			if problem then
				failures += 1
				print(
					`FAIL thieves={thieves} spots={spots} seed={seed}: {problem} (quota {plan.Quota}, placed {plan.Placed})`
				)
			end
		end
	end
	local plan = Loot.plan(6 + 2 * thieves, thieves, newRandom(thieves) :: any)
	print(`{thieves} thieves, {#plan.Items} pieces: quota {Loot.money(plan.Quota)} of {Loot.money(plan.Placed)} placed`)
end
assert(Loot.money(12500) == "$ 12,500" and Loot.money(500) == "$ 500" and Loot.money(1234567) == "$ 1,234,567")
print(`{runs} plans, {failures} failures`)
if failures > 0 then
	error("quota not always reachable")
end
