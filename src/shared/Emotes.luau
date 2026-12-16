--!strict
-- The lobby emotes: each move is the joint turns at a time `t` (seconds since it started). Drawn by every client on the
-- character whose "Emote" attribute names it.

local Emotes = {}

Emotes.SECONDS = 2.5 -- how long one plays

local rad, sin = math.rad, math.sin

local moves: { [string]: (t: number) -> { [string]: CFrame } } = {
	Wave = function(t)
		return {
			RightShoulder = CFrame.Angles(0, 0, rad(150)),
			RightElbow = CFrame.Angles(0, 0, sin(t * 14) * rad(40)),
		}
	end,
	Salute = function()
		return {
			RightShoulder = CFrame.Angles(rad(30), 0, rad(80)),
			RightElbow = CFrame.Angles(0, 0, rad(130)),
		}
	end,
	Bow = function(t)
		local down = math.clamp(sin(t / 2.5 * math.pi) * 1.6, 0, 1)
		return {
			Waist = CFrame.Angles(rad(-55) * down, 0, 0),
			RightShoulder = CFrame.Angles(rad(40) * down, 0, rad(-20) * down),
		}
	end,
	Cheer = function(t)
		local pump = sin(t * 10) * rad(20)
		return {
			RightShoulder = CFrame.Angles(0, 0, rad(155) + pump),
			LeftShoulder = CFrame.Angles(0, 0, rad(-155) - pump),
		}
	end,
	Flex = function(t)
		local pump = sin(t * 9) * rad(12)
		return {
			RightShoulder = CFrame.Angles(0, 0, rad(95)),
			LeftShoulder = CFrame.Angles(0, 0, rad(-95)),
			RightElbow = CFrame.Angles(0, 0, rad(105) + pump),
			LeftElbow = CFrame.Angles(0, 0, rad(-105) - pump),
		}
	end,
	Spin = function(t)
		return {
			Waist = CFrame.Angles(0, t * 12, 0),
			RightShoulder = CFrame.Angles(0, 0, rad(155)),
			LeftShoulder = CFrame.Angles(0, 0, rad(-155)),
		}
	end,
	Dance = function(t)
		local beat = t * 7
		return {
			Waist = CFrame.Angles(0, sin(beat) * rad(30), 0),
			RightShoulder = CFrame.Angles(0, 0, rad(90) + sin(beat) * rad(60)),
			LeftShoulder = CFrame.Angles(0, 0, rad(-90) + sin(beat) * rad(60)),
			RightHip = CFrame.Angles(math.max(0, sin(beat)) * rad(35), 0, 0),
			LeftHip = CFrame.Angles(math.max(0, -sin(beat)) * rad(35), 0, 0),
		}
	end,
}

function Emotes.Joints(move: string, t: number): { [string]: CFrame }?
	local make = moves[move]
	return if make then make(t) else nil
end

return Emotes
