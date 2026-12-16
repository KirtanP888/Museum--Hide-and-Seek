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

-- A fixed, reproducible sample catches a changed denominator or an inverted roll.
local rolls = newRandom(5927)
local specials = 0
for _ = 1, 10000 do
	if Loot.rollSpecial(rolls :: any) then
		specials += 1
	end
end
assert(specials >= 900 and specials <= 1100, `{specials} special rounds out of 10000`)
print(`{specials} special rounds out of 10000`)

local failures, runs = 0, 0
for thieves = 1, 6 do
	for spots = 3, 14 do
		for seed = 1, 300 do
			runs += 1
			local plan = Loot.plan(spots, thieves, newRandom(seed * 7919 + spots * 31 + thieves) :: any)
			assert(plan.SpecialIndex == nil)
			local special = Loot.plan(spots, thieves, newRandom(seed * 7919 + spots * 31 + thieves) :: any, true)
			assert(#special.Items == spots)
			local ordinary = table.clone(special.Items)
			local crown = table.remove(ordinary, assert(special.SpecialIndex))
			assert(crown.Value == special.Quota and crown.Weight <= Loot.MAX_CARRY and not Loot.canSprint(crown.Weight))
			assert(Loot.carryable(ordinary, thieves) >= special.Quota, "quota unreachable without the crown")
			for _, item in ordinary do
				assert(item.Name ~= crown.Name, "duplicate crown")
			end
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
-- Upper floor: its stands hold only the better pieces, the ground floor none of the upstairs-only ones, and the quota
-- still holds, with the special crown in any place.
local better = { [Loot.Rare.Name] = true }
for _, item in Loot.Upstairs do
	better[item.Name] = true
	assert(item.Value < Loot.QUOTA_BASE + Loot.QUOTA_PER_THIEF, `{item.Name} alone meets a lone thief's quota`)
end
assert(Loot.Rare.Value < Loot.QUOTA_BASE + Loot.QUOTA_PER_THIEF and not Loot.canSprint(Loot.Rare.Weight))
local upstairsOnly = { ["Star Sapphire"] = true, ["Imperial Egg"] = true, [Loot.Rare.Name] = true }
local rares, placedUpstairs = 0, 0
for thieves = 1, 6 do
	for seed = 1, 300 do
		local spots = 6 + 2 * thieves
		local upstairs = {}
		for i = 1, spots do
			upstairs[i] = i % 2 == 1
		end
		for _, special in { false, true } do
			local plan = Loot.plan(spots, thieves, newRandom(seed * 101 + thieves) :: any, special, upstairs)
			assert(#plan.Items == spots and plan.Quota <= Loot.carryable(plan.Items, thieves))
			for i, item in plan.Items do
				if i ~= plan.SpecialIndex then
					if upstairs[i] then
						assert(better[item.Name], `{item.Name} upstairs`)
						placedUpstairs += 1
						rares += if item == Loot.Rare then 1 else 0
					else
						assert(not upstairsOnly[item.Name], `{item.Name} on the ground floor`)
					end
				end
			end
		end
	end
end
assert(rares > placedUpstairs / 16 and rares < placedUpstairs / 4, `{rares} rare of {placedUpstairs}`)
-- Every stand upstairs: nothing on the ground to swap, and planning still ends
local all = {}
for i = 1, 4 do
	all[i] = true
end
assert(Loot.plan(4, 6, newRandom(3) :: any, false, all).Quota > 0)

-- Ordinary pieces: furniture is worth a little, treasures much more, the rest in between.
assert(Loot.propValue("Chair", 3) == Loot.propValue("Crate1", 3) and Loot.propValue("Bench_Gilt", 4) == 20)
assert(Loot.propKind("Modern_Stack") == "Modern" and Loot.propKind("Specimen2") == "Specimen")
assert(Loot.propValue("Main", 1) == 40 and Loot.propValue("Lantern1", 4) == 100)
for kind, value in Loot.TREASURES do
	assert(value > Loot.DECOR_VALUE[4] and value <= 400, `{kind} is not priced as a treasure`)
	assert(not table.find(Loot.FURNITURE, kind), `{kind} is in both lists`)
end
assert(Loot.propValue("Painting", 4) == 1000 and Loot.FURNITURE_VALUE * 20 <= Loot.PAINTING_VALUE)
assert(Loot.propValue("Painting", 4) > Loot.propValue("Specimen2", 1))
assert(Loot.money(12500) == "$ 12,500" and Loot.money(500) == "$ 500" and Loot.money(1234567) == "$ 1,234,567")
-- T182: one room never counts for the whole quota, so a thief cannot fill a bag in one room and leave
local lone = 0
for thieves = 1, 6 do
	for spots = 3, 14 do
		for seed = 1, 100 do
			local plan = Loot.plan(spots, thieves, newRandom(seed * 104729 + spots * 37 + thieves) :: any)
			if plan.Quota >= 1000 then
				local cap = Loot.roomCap(plan.Quota)
				assert(cap < plan.Quota, `a room's cap {cap} reaches the quota {plan.Quota}`)
				assert(math.ceil(plan.Quota / cap) >= 2, "one room can fill the quota")
			end
			if thieves == 1 and plan.Quota > lone then
				lone = plan.Quota
			end
		end
	end
end
assert(lone == 3000, `a lone thief's biggest quota is {lone}, not 3000`)
local topCap = Loot.roomCap(lone)
for _, piece in { "Star Sapphire", "Imperial Egg" } do
	for _, item in Loot.Upstairs do
		if item.Name == piece then
			assert(item.Value <= topCap, `{piece} is worth more than a room counts for a lone thief`)
		end
	end
end
assert(Loot.Rare.Value <= topCap, "the rare mask is worth more than a room counts for a lone thief")
assert(Loot.countedFromRoom(0, 1000, 2250) == 1000, "an empty room counts everything up to the cap")
assert(Loot.countedFromRoom(2000, 1000, 2250) == 250, "only what is left of the cap counts")
assert(
	Loot.countedFromRoom(2250, 1000, 2250) == 0 and Loot.countedFromRoom(3000, 1000, 2250) == 0,
	"a full room counts nothing"
)
assert(Loot.roomCap(3000) == 2250 and Loot.roomCap(5000) == 3750 and Loot.roomCap(9000) == 6750)
print(`{runs} plans, {failures} failures`)
if failures > 0 then
	error("quota not always reachable")
end
