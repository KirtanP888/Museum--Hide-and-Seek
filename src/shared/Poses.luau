--!strict
-- Statue poses. Complexity multiplies stamina drain. Joints are R15 joint names; any left out stay straight.
-- Statue is the museum statue the pose copies (the `Statue` attribute of a blend prop, from blender/grand/statues.py):
-- a thief who blends in beside that statue starts in its pose. Angles come from the statue's joints; a statue's legs
-- are only copied where its robe doesn't hide them. Standing is for the bust, and for anything that isn't a statue.

export type Pose = { Name: string, Statue: string?, Complexity: number, Joints: { [string]: CFrame } }

local function rotate(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local Poses: { Pose } = {
	{ Name = "Standing", Statue = "Bust", Complexity = 1, Joints = {} },
	{
		Name = "Venus",
		Statue = "Venus",
		Complexity = 1.5,
		Joints = {
			Neck = rotate(0, -18, 0),
			LeftShoulder = rotate(18, 0, -32),
			LeftElbow = rotate(89, 0, 0),
			RightShoulder = rotate(-4, 0, 23),
			RightElbow = rotate(74, 0, 0),
		},
	},
	{
		Name = "Muse",
		Statue = "Muse",
		Complexity = 1.5,
		Joints = { -- holding a lyre
			Neck = rotate(0, 14, 0),
			LeftShoulder = rotate(15, 0, -30),
			LeftElbow = rotate(111, 0, 0),
			RightShoulder = rotate(16, 0, 24),
			RightElbow = rotate(101, 0, 0),
		},
	},
	{
		Name = "Athlete",
		Statue = "Athlete",
		Complexity = 2,
		Joints = {
			Neck = rotate(0, 28, 0),
			LeftShoulder = rotate(-5, 0, -45),
			LeftElbow = rotate(120, 0, 0),
			RightShoulder = rotate(-3, 0, 20),
			RightElbow = rotate(32, 0, 0),
			RightHip = rotate(13, 0, 8),
			RightKnee = rotate(-35, 0, 0),
		},
	},
	{
		Name = "Warrior",
		Statue = "Warrior",
		Complexity = 2,
		Joints = { -- spear in the right hand, shield on the left arm
			LeftShoulder = rotate(6, 0, -29),
			LeftElbow = rotate(66, 0, 0),
			LeftHip = rotate(11, 0, -6),
			LeftKnee = rotate(-11, 0, 0),
			RightShoulder = rotate(-5, 0, 42),
			RightElbow = rotate(125, 0, 0),
		},
	},
	{
		Name = "Orator",
		Statue = "Orator",
		Complexity = 2.5,
		Joints = { -- right arm raised
			Neck = rotate(0, -15, 0),
			LeftShoulder = rotate(11, 0, -22),
			LeftElbow = rotate(99, 0, 0),
			RightShoulder = rotate(147, 0, 39),
			RightElbow = rotate(47, 0, 0),
		},
	},
	{
		Name = "Victory",
		Statue = "Victory",
		Complexity = 2.5,
		Joints = { -- arms swept up and back where the statue has wings
			Neck = rotate(8, 0, 0),
			Waist = rotate(8, 0, 0),
			LeftShoulder = rotate(25, 0, -120),
			LeftElbow = rotate(20, 0, 0),
			RightShoulder = rotate(25, 0, 120),
			RightElbow = rotate(20, 0, 0),
		},
	},
	{
		Name = "Thinker",
		Statue = "Thinker",
		Complexity = 2,
		Joints = { -- seated, chin on the right hand; Root lowers the whole body onto the invisible seat
			Root = CFrame.new(0, -1.2, 0),
			Waist = rotate(-22, 0, 0),
			LeftShoulder = rotate(43, 0, -1),
			LeftElbow = rotate(71, 0, 0),
			RightShoulder = rotate(47, 0, -24),
			RightElbow = rotate(146, 0, 0),
			LeftHip = rotate(87, 0, -7),
			LeftKnee = rotate(-107, 0, 0),
			RightHip = rotate(93, 0, 5),
			RightKnee = rotate(-99, 0, 0),
		},
	},
}

return Poses
