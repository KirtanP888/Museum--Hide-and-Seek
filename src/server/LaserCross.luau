--!strict
-- Did a step go through a laser? All numbers are in the doorway's own frame: `across` is the signed distance from the
-- beam's line, `along` the distance along it from the middle of the doorway, `feet` how high the thief's feet are above
-- the floor. A step over the beam (a jump), past its end, on another floor, or too long to be a step (a teleport) is
-- not a crossing.
local LaserCross = {}

local MAX_STEP = 10 -- studs across between two checks; a sprinting thief covers about 3

export type Point = { across: number, along: number, feet: number }

function LaserCross.crossed(from: Point, to: Point, halfWidth: number, height: number): boolean
	if (from.across > 0) == (to.across > 0) or math.abs(to.across - from.across) > MAX_STEP then
		return false
	end
	local t = from.across / (from.across - to.across)
	local along = from.along + (to.along - from.along) * t
	local feet = from.feet + (to.feet - from.feet) * t
	return math.abs(along) <= halfWidth and feet <= height and feet > -3
end

return LaserCross
