-- Run with `lune run tests/rules`: guard numbers, and every way a round can end.
local RoundRules = require("../src/shared/RoundRules")

local GUARDS = { 0, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3 } -- for 1 to 12 players
for players, expected in GUARDS do
	local guards = RoundRules.CountGuards(players, math.huge)
	assert(guards == expected, `{players} players got {guards} guards, not {expected}`)
	assert(players - guards >= 1, `{players} players left no thief`)
	assert(RoundRules.CountGuards(players, 1) <= 1, "more guards than spawns")
end

local function money(amount: number): string
	return "$" .. amount
end

local function result(changes)
	local state = { HadGuards = true, Practice = false, Guards = 1, Thieves = 2, Escaped = 0, Needed = 100 }
	for key, value in changes do
		state[key] = value
	end
	return RoundRules.Result(state, money)
end

local function expect(changes, text: string?, thievesWon: boolean?)
	local gotText, gotWon = result(changes)
	assert(gotText == text and gotWon == thievesWon, `expected "{text}", got "{gotText}" ({gotWon})`)
end

expect({}, nil, nil)
expect({ Escaped = 99 }, nil, nil)
expect({ Escaped = 100 }, "The thieves got away with $100. Thieves win!", true)
expect({ Thieves = 0 }, "No thieves left. Guards win!", false)
expect({ Guards = 0 }, "The guards left. Thieves win!", true)
expect({ Guards = 0, Thieves = 0 }, "The guards left. Thieves win!", true)
expect({ Thieves = 0, Escaped = 100 }, "No thieves left. Guards win!", false)
expect({ HadGuards = false, Guards = 0 }, nil, nil) -- a practice round has no human guard to leave
expect(
	{ HadGuards = false, Practice = true, Guards = 0, Thieves = 0 },
	"The practice guard caught you. Guards win!",
	false
)
assert(RoundRules.TimeUpResult(40, 100, money) == "Time's up: $40 of $100 got out. Guards win!")

local function outcome(thievesWon, hadGuards, guards, thieves, caught, winner: string?, draw: boolean, early: boolean)
	local got = RoundRules.Outcome(thievesWon, hadGuards, guards, thieves, caught)
	assert(
		got.winner == winner and got.draw == draw and got.early == early,
		`outcome: got {got.winner} draw={got.draw} early={got.early}`
	)
end

outcome(true, true, 1, 2, 0, "Thieves", false, false) -- the quota got out
outcome(false, true, 1, 0, 2, "Guards", false, false) -- everyone caught
outcome(false, true, 1, 2, 0, "Guards", false, false) -- time up
outcome(true, true, 0, 2, 0, "Thieves", false, true) -- the guards left
outcome(false, true, 1, 0, 0, "Guards", false, true) -- the thieves left
outcome(true, true, 0, 0, 0, nil, true, true) -- everyone left
outcome(false, false, 0, 0, 1, "Guards", false, false) -- the practice guard caught the player
outcome(true, false, 0, 1, 0, "Thieves", false, false) -- the quota got out past the practice guard

assert(RoundRules.TakeoverMatch(0, 12) == 1, "facing the figure's way shows all of its look")
assert(RoundRules.TakeoverMatch(12, 12) == 1, "the whole green arc counts")
assert(RoundRules.TakeoverMatch(96, 12) == 0.5, "half way round shows half")
assert(RoundRules.TakeoverMatch(180, 12) == 0, "facing away shows none")

-- The thieves' head start: the guards are held until the server time in "GuardsHeldUntil", and only then
assert(RoundRules.HEAD_START == 3, "thieves get a 3 second head start")
assert(RoundRules.GuardsHeld(103, 100), "held at the start")
assert(RoundRules.GuardsHeld(103, 102.9), "held until the last moment")
assert(not RoundRules.GuardsHeld(103, 103), "released at GO")
assert(not RoundRules.GuardsHeld(nil, 100), "no hold when none is set")
assert(not RoundRules.GuardsHeld("soon", 100), "a bad value is no hold")

require("./catchReplay")
print("Round rules hold")
