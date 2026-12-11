--!strict
-- Statue poses. Complexity multiplies stamina drain. Joints are R15 joint names; any left out stay straight.

export type Pose = { Name: string, Complexity: number, Joints: { [string]: CFrame } }

local function rotate(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local Poses: { Pose } = {
	{ Name = "Standing", Complexity = 1, Joints = {} },
	{
		Name = "Venus",
		Complexity = 1.5,
		Joints = {
			Neck = rotate(0, 25, 0),
			Waist = rotate(0, -10, 5),
			RightShoulder = rotate(20, 0, 10),
			RightElbow = rotate(100, 0, 0),
			LeftShoulder = rotate(-15, 0, -10),
		},
	},
	{
		Name = "Hunter",
		Complexity = 2.5,
		Joints = {
			Neck = rotate(10, 0, 0),
			Waist = rotate(0, -20, 0),
			RightShoulder = rotate(170, 0, 20),
			RightElbow = rotate(40, 0, 0),
			LeftShoulder = rotate(80, 0, -10),
			RightHip = rotate(-25, 0, 0),
			LeftHip = rotate(35, 0, 0),
			LeftKnee = rotate(-45, 0, 0),
		},
	},
}

return Poses
