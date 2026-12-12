--!strict
-- Helpers for building the interfaces in code. Positions are pixels at the interface's design size.
-- UIScale doesn't reach Path2Ds, so their points are stored as fractions of the parent and Ui.fit sizes their strokes.

local Ui = {}

function Ui.create(className: string, properties: { [string]: any }): any
	local instance: any = Instance.new(className)
	for property, value in properties do
		if property ~= "Parent" then
			instance[property] = value
		end
	end
	instance.Parent = properties.Parent
	return instance
end

-- A plain filled rectangle, rounded if a radius is given.
function Ui.box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, radius: number?): Frame
	local frame = Ui.create("Frame", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = parent,
	})
	if radius then
		Ui.create("UICorner", { CornerRadius = UDim.new(0, radius), Parent = frame })
	end
	return frame
end

-- An empty path whose stroke scales with the interface.
function Ui.path(parent: Frame, color: Color3, thickness: number): Path2D
	local path = Ui.create("Path2D", { Color3 = color, ZIndex = 1, Parent = parent })
	path:SetAttribute("Thickness", thickness)
	return path
end

local function fraction(path: Path2D, offset: Vector2): UDim2
	local size = (path.Parent :: Frame).Size
	return UDim2.fromScale(offset.X / size.X.Offset, offset.Y / size.Y.Offset)
end

-- A line through the given points.
function Ui.line(parent: Frame, points: { Vector2 }, color: Color3, thickness: number, closed: boolean?): Path2D
	local path = Ui.path(parent, color, thickness)
	path.Closed = closed == true
	local controls = {}
	for _, point in points do
		table.insert(controls, Path2DControlPoint.new(fraction(path, point)))
	end
	path:SetControlPoints(controls)
	return path
end

-- Bends a path into an arc. Angles are degrees clockwise from straight up.
function Ui.setArc(path: Path2D, center: Vector2, radius: number, from: number, to: number)
	local a, b = math.rad(from - 90), math.rad(to - 90)
	local reach = radius * 4 / 3 * math.tan((b - a) / 4) -- handle length that makes a cubic match a circle
	local function control(angle: number): Path2DControlPoint
		local position = center + radius * Vector2.new(math.cos(angle), math.sin(angle))
		local handle = reach * Vector2.new(-math.sin(angle), math.cos(angle))
		return Path2DControlPoint.new(fraction(path, position), fraction(path, -handle), fraction(path, handle))
	end
	path:SetControlPoints({ control(a), control(b) })
end

-- Scales `root` so `design` pixels fit inside the gui. Call once root's contents exist.
function Ui.fit(gui: ScreenGui, root: Frame, design: Vector2)
	local uiScale = Ui.create("UIScale", { Parent = root })
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets -- keep it clear of a phone's notch and rounded corners
	local function update()
		local scale = math.min(gui.AbsoluteSize.X / design.X, gui.AbsoluteSize.Y / design.Y)
		uiScale.Scale = scale
		for _, path in root:GetDescendants() do
			if path:IsA("Path2D") then
				path.Thickness = path:GetAttribute("Thickness") * scale
			end
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	update()
end

return Ui
