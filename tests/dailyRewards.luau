-- Run with `lune run tests/dailyRewards`: the daily reward ladder, who can claim when, and that every reward exists.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local function load(path: string, environment: { [string]: any }): any
	return luau.load(fs.readFile(path), { environment = environment, injectGlobals = true })()
end

local Daily = load("src/shared/DailyRewards.luau", {})
local Catalogue = load("src/shared/CosmeticCatalogue.luau", { Color3 = roblox.Color3 })
local Chests = load("src/shared/ChestCatalogue.luau", {
	game = {
		GetService = function()
			return { CosmeticCatalogue = Catalogue }
		end,
	},
	require = function(module: any)
		return module
	end,
})

-- Everything on the ladder is free and exists: a chest that is sold, a cosmetic that is not Robux-only or VIP-only.
assert(Daily.CYCLE == 7, "the ladder is not a week")
for step, reward in Daily.Ladder do
	local kinds = (if reward.Gems then 1 else 0) + (if reward.ChestId then 1 else 0) + (if reward.ItemId then 1 else 0)
	assert(kinds == 1, `day {step} pays {kinds} kinds of reward`)
	assert(reward.Gems == nil or reward.Gems > 0, `day {step} pays no Gems`)
	if reward.ChestId then
		local chest = Chests.Get(reward.ChestId)
		assert(chest and chest.Price > 0, `day {step}: a Robux-only or unknown chest`)
	end
	if reward.ItemId then
		local item = Catalogue.Get(reward.ItemId)
		assert(item and item.Price > 0 and not item.VipOnly and not item.ProductId, `day {step}: not a Gem cosmetic`)
	end
end
assert(Daily.Ladder[Daily.CYCLE].ItemId, "the last day is not a cosmetic")

-- The weekly quests (T175) pay one kind of reward each, and the chest or cosmetic exists and is free to hand out.
local Quests = load("src/shared/Challenges.luau", {})
for _, quest in Quests.Weekly do
	local reward = quest.Reward
	local kinds = (if reward.Gems then 1 else 0) + (if reward.ChestId then 1 else 0) + (if reward.ItemId then 1 else 0)
	assert(kinds == 1, `weekly {quest.Id} pays {kinds} kinds of reward`)
	if reward.ChestId then
		local chest = Chests.Get(reward.ChestId)
		assert(chest and chest.Price > 0, `weekly {quest.Id}: a Robux-only or unknown chest`)
	end
	if reward.ItemId then
		local item = Catalogue.Get(reward.ItemId)
		assert(
			item and item.Price > 0 and not item.VipOnly and not item.ProductId,
			`weekly {quest.Id}: not a Gem cosmetic`
		)
	end
end

local noon = 1797336000 -- 2026-12-15 12:00 UTC
local DAY = 86400
assert(Daily.DayKey(noon) == "2026-12-15", Daily.DayKey(noon))

-- A first claim pays day 1, a second the same day pays nothing, the next day pays day 2.
assert(Daily.Next("", 0, noon) == 1, "first claim is not day 1")
assert(Daily.Next("2026-12-15", 1, noon) == nil, "paid twice in one day")
assert(Daily.Next("2026-12-15", 1, noon + 3600 * 11) == nil, "paid twice before midnight")
assert(Daily.Next("2026-12-15", 1, noon + 3600 * 12) == 2, "did not pay the next UTC day")
assert(Daily.Next("2026-12-14", 3, noon) == 4, "a streak did not continue")
assert(Daily.Next("2026-12-14", Daily.CYCLE, noon) == 1, "the ladder did not start again after day 7")

-- A missed day starts again at day 1; a clock that went back pays nothing.
assert(Daily.Next("2026-12-13", 5, noon) == 1, "a missed day kept the streak")
assert(Daily.Next("2025-01-01", 5, noon) == 1, "an old claim kept the streak")
assert(Daily.Next("2026-12-16", 2, noon) == nil, "a claim from the future paid")

-- Seven days in a row walk the whole ladder, then start again.
local lastDay, lastStreak = "", 0
for expected = 1, Daily.CYCLE + 2 do
	local now = noon + (expected - 1) * DAY
	local step = Daily.Next(lastDay, lastStreak, now)
	assert(step == (expected - 1) % Daily.CYCLE + 1, `day {expected} paid step {step}`)
	lastDay, lastStreak = Daily.DayKey(now), step
end

-- What the panel is told
local view = Daily.View("2026-12-14", 3, noon)
assert(view.ready and view.step == 4 and view.done == 3, "ready view")
view = Daily.View("2026-12-15", 4, noon)
assert(not view.ready and view.step == 5 and view.done == 4, "claimed view")
view = Daily.View("2026-12-15", Daily.CYCLE, noon)
assert(not view.ready and view.step == 1 and view.done == Daily.CYCLE, "claimed view after day 7")
view = Daily.View("", 0, noon)
assert(view.ready and view.step == 1 and view.done == 0, "fresh view")

-- Saved values
local d, s = Daily.Sanitize(nil, nil)
assert(d == "" and s == 0)
d, s = Daily.Sanitize("2026-12-15", 0 / 0)
assert(d == "2026-12-15" and s == 1, "NaN streak")
d, s = Daily.Sanitize("2026-12-15", -4)
assert(s == 1, "negative streak")
d, s = Daily.Sanitize("2026-12-15", 2.7)
assert(s == 2, "fractional streak")
d, s = Daily.Sanitize("tomorrow", 5)
assert(d == "" and s == 0, "bad day")
print("The daily reward pays once a day, climbs the ladder and starts again after a missed day")
