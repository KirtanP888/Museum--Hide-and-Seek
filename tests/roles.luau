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
	local guardCount = math.ceil(players / 3) -- as RoundManager counts them
	local fair = math.ceil(players / guardCount)

	-- With no preferences it is a straight rotation
	local _, longest = play(filled(players, "Any"), guardCount)
	assert(longest <= fair - 1, `{players} players: someone waited {longest} rounds`)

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

print("Guard rotation is fair")
