--!strict
-- Numbers the server (BreachService) and the clients (IntroCutscene) must agree on for the helicopter breach: how long
-- the intro lasts and where the ropes hang. Workspace attributes "BreachType" ("Helicopter" | "WallBlast"), "BreachCFrame"
-- (the entry point; +X looks into the room for a wall blast) and "BreachStartsAt" (server time) announce a breach.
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
}

-- How long the cutscene for a kind of breach ("Helicopter" | "WallBlast") lasts.
function BreachLayout.IntroTime(kind: string): number
	return if kind == "Helicopter" then BreachLayout.HELICOPTER_INTRO_TIME else BreachLayout.INTRO_TIME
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
