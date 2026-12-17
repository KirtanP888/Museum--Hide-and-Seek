-- Checks that the guard's turn gets round. Run from the repo root: lune run tests/roles

local fs = require("@lune/fs")
local luau = require("@lune/luau")

local RolePicker = luau.load(fs.readFile("src/server/RolePicker.luau"), { debugName = "RolePicker" })()

local random = 0
local function nextRandom(): number
	random = (random * 1103515245 + 12345) % 2147483648
	return random / 2147483648
end

local PREFERENCES = { "Guard", "Any", "Thief" }
local ROUNDS = 200

-- Plays ROUNDS rounds. Returns how often each player guarded and the longest anyone waited.
local function play(preferences: { string }, guardCount: number): ({ number }, number)
	local waited, turns, longest = {}, {}, 0
	for i in preferences do
		waited[i], turns[i] = 0, 0
	end
	for _ = 1, ROUNDS do
		local candidates = {}
		for i, preference in preferences do
			candidates[i] = { waited = waited[i], preference = preference }
		end
		local picked = {}
		local list = RolePicker.Pick(candidates, guardCount, nextRandom)
		assert(#list == guardCount, "wrong number of guards")
		for _, i in list do
			assert(not picked[i], "picked twice")
			picked[i] = true
			turns[i] += 1
		end
		for i in preferences do
			waited[i] = if picked[i] then 0 else waited[i] + 1
			longest = math.max(longest, waited[i])
		end
	end
	return turns, longest
end

local function filled(count: number, value: string): { string }
	local list = {}
	for i = 1, count do
		list[i] = value
	end
	return list
end

for players = 2, 12 do
	local guardCount = math.ceil(players / 4) -- as RoundManager counts them
	local fair = math.ceil(players / guardCount)

	-- With no preferences an odd count is a straight rotation; an even one is random, but a turn still comes round
	local _, longest = play(filled(players, "Any"), guardCount)
	local most = if players % 2 == 0 then 3 * fair - 1 else fair - 1
	assert(longest <= most, `{players} players: someone waited {longest} rounds`)

	-- Whatever people ask for, a turn still comes round
	for _ = 1, 100 do
		local preferences = {}
		for i = 1, players do
			preferences[i] = PREFERENCES[1 + math.floor(nextRandom() * 3)]
		end
		local _, waited = play(preferences, guardCount)
		assert(waited < 3 * fair, `{table.concat(preferences, " ")}: someone waited {waited} rounds`)
	end
end

-- Two players do not just swap: the same one often guards twice running, and each still guards about half the time
local waited, previous, repeats, mine = { 0, 0 }, 0, 0, 0
for _ = 1, 1000 do
	local guard = RolePicker.Pick({ { waited = waited[1] }, { waited = waited[2] } }, 1, nextRandom)[1]
	repeats += if guard == previous then 1 else 0
	mine += if guard == 1 then 1 else 0
	previous = guard
	for i = 1, 2 do
		waited[i] = if i == guard then 0 else waited[i] + 1
	end
end
assert(repeats > 300, `two players swapped almost every round ({repeats} repeats in 1000)`)
assert(mine > 400 and mine < 600, `one player guarded {mine} of 1000 rounds`)

-- Asking to guard gets it more often, asking to be a thief less often
local turns = play({ "Guard", "Any", "Any" }, 1)
assert(turns[1] > turns[2] and turns[1] > turns[3], "asking to guard did not help")
turns = play({ "Thief", "Any", "Any" }, 1)
assert(turns[1] < turns[2] and turns[1] < turns[3], "asking to be a thief did not help")

-- Someone who has just joined does not jump the queue, and still gets a turn
local candidates = {
	{ waited = 0, preference = "Any" }, -- guarded last round
	{ waited = 2, preference = "Any" },
	{ waited = 0, preference = "Any" }, -- new
}
assert(RolePicker.Pick(candidates, 1, nextRandom)[1] == 2, "a newcomer went ahead of someone waiting")

-- The Role Guarantee pass. Plays rounds as RoundManager does and returns who guarded each one.
local function guaranteed(players: { { guarantee: string?, preference: string? } }, guardCount: number): { { number } }
	local waited, paid, rounds = {}, {}, {}
	for i in players do
		waited[i], paid[i] = 0, 0
	end
	for round = 1, ROUNDS do
		local list = {}
		for i, p in players do
			list[i] = { waited = waited[i], paid = paid[i], guarantee = p.guarantee, preference = p.preference }
		end
		local picked, paying = RolePicker.Pick(list, guardCount, nextRandom)
		assert(#picked == guardCount, "wrong number of guards")
		rounds[round] = picked
		for i in players do
			waited[i] = if table.find(picked, i) then 0 else waited[i] + 1
			paid[i] = if paying[i] then paid[i] + 1 else 0
			assert(paid[i] <= 2, "someone paid for a pass three rounds running")
		end
	end
	return rounds
end

local function share(rounds: { { number } }, index: number): number
	local count = 0
	for _, picked in rounds do
		if table.find(picked, index) then
			count += 1
		end
	end
	return count / #rounds
end

-- One holder who wants to guard: guards most rounds, but the other still gets a turn
local rounds = guaranteed({ { guarantee = "Guard" }, {} }, 1)
assert(share(rounds, 1) > 0.6 and share(rounds, 2) > 0.2, `guard holder {share(rounds, 1)}`)
-- One holder who wants to steal: guards only now and then, to spare the other
rounds = guaranteed({ { guarantee = "Thief" }, {} }, 1)
assert(share(rounds, 1) < 0.4 and share(rounds, 1) > 0.2, `thief holder {share(rounds, 1)}`)
-- Two holders for one place take turns
rounds = guaranteed({ { guarantee = "Guard" }, { guarantee = "Guard" }, {}, {} }, 1)
assert(share(rounds, 1) > 0.25 and share(rounds, 2) > 0.25, "one guard holder was left out")
assert(share(rounds, 3) + share(rounds, 4) > 0.15, "players without the pass never guard")
-- Everyone holds it and wants to steal: the turn still goes round
rounds = guaranteed({ { guarantee = "Thief" }, { guarantee = "Thief" }, { guarantee = "Thief" } }, 1)
for i = 1, 3 do
	assert(share(rounds, i) > 0.3, `holder {i} guarded {share(rounds, i)} of the time`)
end
-- With no pass in the game nobody is ever marked as paying
for _ = 1, 50 do
	local _, paying = RolePicker.Pick({ { waited = 0 }, { waited = 1 }, { waited = 2 } }, 1, nextRandom)
	assert(next(paying) == nil)
end

print("Guard rotation is fair")
