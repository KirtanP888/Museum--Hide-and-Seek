--!strict
-- Numbers the server (BreachService) and the clients (IntroCutscene) must agree on for the breach: how long each intro
-- lasts, where the ropes hang, and where the painting door and the statue fake-out happen. Workspace attributes
-- "BreachType" ("Helicopter" | "WallBlast" | "Painting" | "Stragglers"), "BreachCFrame" (the entry point; +X looks into
-- the room for everything but the helicopter) and "BreachStartsAt" (server time) announce a breach.
-- "BreachInside" is true when this round's wall blast is filmed from inside the room.

export type Rope = { Top: Vector3, Base: Vector3 }

local ROPE_SPREAD = { -9, -3, 3, 9 } -- studs apart on the floor
local ROPE_TOP_HEIGHT = 118 -- just under the oculus, the glass at the top of the atrium
local ROPE_TOP_SQUEEZE = 0.3 -- the ropes fan out from the oculus down to the floor

local BreachLayout = {
	INTRO_TIME = 7, -- seconds the wall blast cutscene lasts
	HELICOPTER_INTRO_TIME = 14.5, -- the helicopter cutscene: four shots outside, then the slide down the ropes
	HELICOPTER_HEIGHT = 140, -- above the entry point's floor
	INSIDE_CAMERA = 28, -- studs into the room the wall blast's inside view starts from; shallower rooms are filmed outside
	STRAGGLERS_INTRO_TIME = 7.5,
	-- The two other ways in, from the museum's origin. +X looks into the room, as a blast wall's does.
	PAINTING = CFrame.new(-185, 0, 70.5), -- the Portrait Gallery's outer wall, under its large canvas
	PAINTING_CENTRE = Vector3.new(0.35, 12.76, 0), -- that canvas, from PAINTING
	FRONT_DOORS = CFrame.new(0, 0, 149) * CFrame.Angles(0, math.rad(90), 0), -- the Entrance Hall's front doors
	-- The four Entrance Hall statues that turn out to be thieves, and the floor each runs to (where thieves start).
	STRAGGLERS = {
		{ Statue = Vector3.new(-32, 0, 95), Spawn = Vector3.new(-24, 0, 108) },
		{ Statue = Vector3.new(-23, 0, 143), Spawn = Vector3.new(-18, 0, 132) },
		{ Statue = Vector3.new(7, 0, 143), Spawn = Vector3.new(16, 0, 134) },
		{ Statue = Vector3.new(34, 0, 131), Spawn = Vector3.new(24, 0, 116) },
	},
}

-- How long the cutscene for a kind of breach lasts.
function BreachLayout.IntroTime(kind: string): number
	if kind == "Helicopter" then
		return BreachLayout.HELICOPTER_INTRO_TIME
	end
	return if kind == "Stragglers" then BreachLayout.STRAGGLERS_INTRO_TIME else BreachLayout.INTRO_TIME
end

-- The ropes of a helicopter breach. `entry` is the point on the atrium floor where thieves arrive.
function BreachLayout.GetRopes(entry: CFrame, atriumCentre: CFrame): { Rope }
	local ropes = {}
	local lean = atriumCentre.Position - entry.Position -- the oculus is over the middle of the atrium
	for _, x in ROPE_SPREAD do
		table.insert(ropes, {
			Base = (entry * CFrame.new(x, 0, 0)).Position,
			Top = (entry * CFrame.new(x * ROPE_TOP_SQUEEZE, 0, 0)).Position
				+ Vector3.new(lean.X, 0, lean.Z)
				+ Vector3.yAxis * ROPE_TOP_HEIGHT,
		})
	end
	return ropes
end

return BreachLayout
