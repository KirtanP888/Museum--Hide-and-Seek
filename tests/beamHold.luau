-- Run with `lune run tests/beamHold`. Tables stand in for distinct attachment and model identities.
local BeamHold = require("../src/server/BeamHold")
local a, b, bot = {}, {}, {}
local thief, other, decoy = {}, {}, {}
local previous, current = BeamHold.new(0), BeamHold.new(0)

local function tickAt(now: number)
	previous, current = current, BeamHold.new(now)
end

local function hit(light, model, seconds: number, exposed: boolean): boolean
	return BeamHold.ready(previous, current, light, model, seconds, exposed)
end

-- A lights the thief for four tenths. B arrives on the very next scan, with no dark frame.
for i = 0, 4 do
	tickAt(i / 10)
	assert(not hit(a, thief, 0.5, true), "early catch")
end
tickAt(0.5)
assert(not hit(b, thief, 0.5, true), "B inherited A's hold")
tickAt(0.75)
assert(not hit(b, thief, 0.5, true))
assert(not hit(a, thief, 0.5, true), "A's interrupted hold survived")
tickAt(1)
assert(not hit(a, thief, 0.5, true), "the crossing beam stole B's catch")
assert(hit(b, thief, 0.5, true), "B should finish a continuous hold")
assert(not hit(a, thief, 0, true), "two catches in one scan")
assert(not hit(b, other, 0.5, true), "different targets shared time")

tickAt(2)
tickAt(3)
assert(not hit(b, other, 0.5, true), "a missed scan must reset the timer")
assert(not hit(a, thief, 0, false), "close range ignored a good disguise")
assert(hit(bot, other, 0, true), "the practice guard lost its close catch")
tickAt(3.5)
assert(hit(a, thief, 0.5, true), "moving under an uninterrupted light should expose the thief")
assert(not hit(a, {}, 0.5, true), "new character inherited a prior life")

-- A switch or dazzle between scans clears only the affected light.
tickAt(4)
assert(not hit(a, decoy, 2, true))
assert(not hit(b, decoy, 2, true))
current.started[a] = nil
tickAt(6)
assert(not hit(a, decoy, 2, true), "switched light kept its timer")
assert(hit(b, decoy, 2, true), "switch interrupted the other guard")

tickAt(7)
tickAt(8)
assert(not hit(bot, decoy, 2, true))
tickAt(9.9)
assert(not hit(bot, decoy, 2, true))
tickAt(10)
assert(not hit(b, decoy, 2, true), "decoy inherited another beam's time")
assert(hit(bot, decoy, 2, true), "continuous practice beam should reveal decoy")
-- A camouflaged, still thief (exposed = false) is caught by the scan's second check after CAMOUFLAGE_HOLD_TIME (2 s) of
-- unbroken light, not before; a missed scan resets it. Same two calls as FlashlightService.scan.
local hidden = {}
local function scanHidden(): boolean
	local caught = hit(a, hidden, 0.5, false)
	if not caught then
		caught = hit(a, hidden, 2, true)
	end
	return caught
end
for i = 0, 19 do
	tickAt(20 + i / 10)
	assert(not scanHidden(), "hidden thief caught before 2 s")
end
tickAt(22)
assert(scanHidden(), "hidden thief should be caught after 2 s of light")
tickAt(25) -- a scan that does not light them
tickAt(30)
assert(not scanHidden(), "a gap in the light kept the timer")
tickAt(31.9) -- not lit this scan: the hold starts again below
tickAt(32.5)
assert(not scanHidden(), "a missed scan did not reset the camouflage hold")
tickAt(34.4)
assert(not scanHidden(), "caught before 2 s after the reset")
tickAt(34.5)
assert(scanHidden(), "hidden thief should be caught 2 s after the reset")
print("Beam holds passed")
