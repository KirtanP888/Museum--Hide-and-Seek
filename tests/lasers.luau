-- Run with `lune run tests/lasers`: what counts as walking through a laser tripwire.
local LaserCross = require("../src/server/LaserCross")

local function at(across: number, along: number, feet: number)
	return { across = across, along = along, feet = feet }
end

local function crossed(from, to)
	return LaserCross.crossed(from, to, 6, 1.5)
end

assert(crossed(at(-1, 0, 0), at(1, 0, 0)), "walking through")
assert(crossed(at(1, 3, 0), at(-1, 5, 0)), "walking back through")
assert(crossed(at(-4, 0, 0), at(4, 0, 0)), "a long step must not tunnel through")
assert(not crossed(at(1, 0, 0), at(2, 0, 0)), "walking beside it")
assert(not crossed(at(-1, 0, 4), at(1, 0, 4)), "jumping over")
assert(not crossed(at(-1, 7, 0), at(1, 7, 0)), "past the end of the beam")
assert(not crossed(at(-1, 0, -26), at(1, 0, -26)), "on the floor below")
assert(not crossed(at(-1, 0, 26), at(1, 0, 26)), "on the floor above")
assert(not crossed(at(-40, 0, 0), at(40, 0, 0)), "teleported")

print("lasers: ok")
