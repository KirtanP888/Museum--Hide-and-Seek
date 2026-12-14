--!strict
-- Walls, floors, stairs and roofs: everything that holds the museum up. Styles.luau says how each room looks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local MuseumPlan = require(ReplicatedStorage.MuseumPlan)
local Styles = require(script.Parent.Styles) :: { [string]: { [string]: any } }

local STOREY = MuseumPlan.Storey
local CLEAR = 24 -- floor to ceiling
local SPRING = 10 -- where an arch starts to curve
local ROOF = 50 -- underside of the first floor's ceilings
local UPPER_FLOOR_FINISH = 0.08 -- keep the floor surface above ground-floor wall tops
local INLAY_LIFT = 0.08 -- floor borders and grid lines stand this far above the floor: 0.03 flickered at a distance
local TIE = 0.05 -- studs: two faces this far apart no longer flicker

local Shell = {}

type Opening = { At: number, Width: number }

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function turn(degrees: number): CFrame
	return CFrame.Angles(0, math.rad(degrees), 0)
end

-- A ceiling or upper floor, stopping just short of the building's outer faces: flush with the walls' it flickered.
local function slabSpan(parent: Instance, material: string, a: Vector3, b: Vector3, options: any)
	local edge = MuseumPlan.HalfSize - Vector2.one * TIE
	local function held(p: Vector3): Vector3
		return v(math.clamp(p.X, -edge.X, edge.X), p.Y, math.clamp(p.Z, -edge.Y, edge.Y))
	end
	Kit.span(parent, material, held(a), held(b), options)
end

-- A wall with arches and doors. frame: its start on the floor, X along it, Z into the room. Returns nothing.
local function wall(
	parent: Instance,
	style: { [string]: any },
	frame: CFrame,
	length: number,
	height: number,
	openings: { Opening },
	depth: number?
)
	local theme = style.Theme
	local thick = depth or 1
	local clear = if height > CLEAR then CLEAR else height
	table.sort(openings, function(a, b)
		return a.At < b.At
	end)

	local function solid(x0: number, x1: number)
		if x1 - x0 < 0.05 then
			return
		end
		local middle, width = (x0 + x1) / 2, x1 - x0
		Kit.block(
			parent,
			"Wall",
			v(width, height, thick),
			frame * CFrame.new(middle, height / 2, thick / 2),
			{ Theme = theme }
		)
		if style.Dado then
			local top = style.DadoHeight or 4.4
			Kit.block(
				parent,
				style.Dado,
				v(width - TIE * 4, top - TIE, 0.24), -- not level with the baseboard's underside or ends
				frame * CFrame.new(middle, (top + TIE) / 2, thick + 0.12),
				{ Theme = theme, CanCollide = false }
			)
			Kit.block(
				parent,
				"Trim",
				v(width - TIE * 2, 0.45, 0.5),
				frame * CFrame.new(middle, top + 0.2, thick + 0.25),
				{ Theme = theme, CanCollide = false, CastShadow = false }
			)
		end
		if style.Panels and width > 6 then -- raised frames, with pilasters between them if the style has any
			local low, high = if style.Dado then 5.8 else 2.4, 21
			local count = math.max(1, math.round(width / 14))
			local slot = width / count
			for i = 1, count do
				local place = frame * CFrame.new(x0 + slot * (i - 0.5), (low + high) / 2, thick)
				Kit.put(parent, "PanelFrame", place, theme, v((slot - 4) / 10, (high - low) / 13, 1))
				if style.Pilasters and i < count then
					Kit.put(parent, "Pilaster", frame * CFrame.new(x0 + slot * i, 0, thick), theme, v(1, 21.9 / 24, 1))
				end
			end
		end
		if not style.Plain then
			Kit.block(
				parent,
				"Trim",
				v(width - TIE * 2, 1.3, 0.42), -- ends short of the outer face of the wall it runs into
				frame * CFrame.new(middle, 0.65, thick + 0.21),
				{ Theme = theme, CanCollide = false, CastShadow = false }
			)
		end
	end

	local x = 0
	for _, opening in openings do
		local half = opening.Width / 2
		solid(x, opening.At - half)
		if opening.Width > 8 then
			Kit.put(
				parent,
				`ArchHead_{opening.Width}`,
				frame * CFrame.new(opening.At, SPRING, thick / 2),
				theme,
				v(1, 1, thick)
			)
			if height > CLEAR then
				Kit.block(
					parent,
					"Wall",
					v(opening.Width, height - CLEAR - TIE, thick), -- short of the floor above
					frame * CFrame.new(opening.At, (height + CLEAR - TIE) / 2, thick / 2),
					{ Theme = theme }
				)
			end
			if not style.Plain then
				Kit.put(parent, `ArchTrim_{opening.Width}`, frame * CFrame.new(opening.At, 0, thick), theme)
			end
		else
			Kit.block(
				parent,
				"Wall",
				v(opening.Width, height - SPRING - TIE, thick), -- short of the floor above
				frame * CFrame.new(opening.At, (height + SPRING - TIE) / 2, thick / 2),
				{ Theme = theme }
			)
			if not style.Plain then
				Kit.put(parent, "DoorTrim", frame * CFrame.new(opening.At, 0, thick), theme)
			end
		end
		x = opening.At + half
	end
	solid(x, length)

	if not style.Plain then
		local pieces = math.max(1, math.round(length / 14))
		for i = 1, pieces do
			local place = frame * CFrame.new(length * (i - 0.5) / pieces, clear, thick)
			Kit.put(parent, "Cornice", place, theme, v(length / pieces / 12, 1, 1))
		end
	end
end
Shell.Wall = wall

-- The four sides of a rectangle: normal into the room, and the length of the wall.
local function getSides(room: any): { { any } }
	local x0, x1, z0, z1 = room.X0, room.X1, room.Z0, room.Z1
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	return {
		{ v(x0, 0, cz), Vector3.xAxis, z1 - z0 },
		{ v(x1, 0, cz), -Vector3.xAxis, z1 - z0 },
		{ v(cx, 0, z0), Vector3.zAxis, x1 - x0 },
		{ v(cx, 0, z1), -Vector3.zAxis, x1 - x0 },
	}
end

local function getWallFrame(middle: Vector3, normal: Vector3, length: number, y: number): CFrame
	local along = v(0, 1, 0):Cross(normal)
	return CFrame.fromMatrix(middle + Vector3.yAxis * y - along * length / 2, along, Vector3.yAxis, normal)
end

local function findOpenings(frame: CFrame, length: number): { Opening }
	local found = {}
	for _, doorway in MuseumPlan.Doorways do
		local p = frame:PointToObjectSpace(v(doorway[1], doorway[3], doorway[2]))
		if math.abs(p.Y) < 0.1 and math.abs(p.Z) < 0.1 and p.X > 0 and p.X < length then
			table.insert(found, { At = p.X, Width = doorway[4] })
		end
	end
	return found
end

-- Stone strips laid in the floor: a border, and a grid if the style asks for one.
local function layFloor(parent: Instance, style: { [string]: any }, room: any, y: number)
	local x0, x1, z0, z1 = room.X0 + 1, room.X1 - 1, room.Z0 + 1, room.Z1 - 1
	local theme = style.Theme
	local surfaceY = if room.Storey > 0 then y + UPPER_FLOOR_FINISH else y
	slabSpan(parent, style.Floor, v(room.X0, y - 1, room.Z0), v(room.X1, surfaceY, room.Z1), { Theme = theme })
	if style.Border then
		local inset, wide, top = 3, 1.6, surfaceY + INLAY_LIFT
		local bottom = surfaceY - 0.1
		local flat = { Theme = theme, CanCollide = false, CastShadow = false, CanQuery = false }
		for _, strip in
			{
				{ x0 + inset, x1 - inset, z0 + inset, z0 + inset + wide },
				{ x0 + inset, x1 - inset, z1 - inset - wide, z1 - inset },
				{ x0 + inset, x0 + inset + wide, z0 + inset + wide, z1 - inset - wide },
				{ x1 - inset - wide, x1 - inset, z0 + inset + wide, z1 - inset - wide },
			}
		do
			Kit.span(parent, style.Border, v(strip[1], bottom, strip[3]), v(strip[2], top, strip[4]), flat)
		end
		if style.Grid then
			local function lines(a0: number, a1: number, place: (number) -> ())
				local count = math.max(1, math.round((a1 - a0) / style.Grid))
				for i = 1, count - 1 do
					place(a0 + (a1 - a0) * i / count)
				end
			end
			local a, b = inset + wide, 0.2
			lines(x0 + a, x1 - a, function(x)
				Kit.span(
					parent,
					style.Border,
					v(x - b, bottom, z0 + a),
					v(x + b, surfaceY + INLAY_LIFT - 0.03, z1 - a),
					flat
				)
			end)
			lines(z0 + a, z1 - a, function(z)
				Kit.span(
					parent,
					style.Border,
					v(x0 + a, bottom, z - b),
					v(x1 - a, surfaceY + INLAY_LIFT + 0.01, z + b),
					flat
				)
			end)
		end
	end
end

-- A flat ceiling whose underside is at y, with coffers, beams or a glazed laylight hung from it.
local function layCeiling(parent: Instance, style: { [string]: any }, room: any, y: number)
	local theme = style.Theme
	local w, d = room.X1 - room.X0 - 2, room.Z1 - room.Z0 - 2
	local cx, cz = (room.X0 + room.X1) / 2, (room.Z0 + room.Z1) / 2
	local kind = style.Ceiling
	local under = y + TIE -- the lintels over the arches start at y
	if kind == "Laylight" then
		local gx, gz = w * 0.34, d * 0.3 -- half the glass
		local top = { Theme = theme }
		slabSpan(parent, "Ceiling", v(cx - w / 2 - 1, under, cz - d / 2 - 1), v(cx + w / 2 + 1, y + 1, cz - gz), top)
		slabSpan(parent, "Ceiling", v(cx - w / 2 - 1, under, cz + gz), v(cx + w / 2 + 1, y + 1, cz + d / 2 + 1), top)
		slabSpan(parent, "Ceiling", v(cx - w / 2 - 1, under, cz - gz), v(cx - gx, y + 1, cz + gz), top)
		slabSpan(parent, "Ceiling", v(cx + gx, under, cz - gz), v(cx + w / 2 + 1, y + 1, cz + gz), top)
		Kit.span(parent, "GlassSky", v(cx - gx, y + 1.4, cz - gz), v(cx + gx, y + 1.6, cz + gz))
		local bars = { CanCollide = false }
		for i = 0, 8 do
			local x = cx - gx + 2 * gx * i / 8
			Kit.span(parent, "PaintWhite", v(x - 0.2, y - 0.4, cz - gz), v(x + 0.2, y + 1.4, cz + gz), bars)
		end
		for i = 0, 4 do
			local z = cz - gz + 2 * gz * i / 4
			Kit.span(parent, "PaintWhite", v(cx - gx, y - 0.2, z - 0.15), v(cx + gx, y + 1.2, z + 0.15), bars)
		end
		return
	end

	slabSpan(parent, "Ceiling", v(room.X0, under, room.Z0), v(room.X1, y + 0.95, room.Z1), { Theme = theme })
	if kind == "Coffers" then
		local nx, nz = math.round(w / 14), math.round(d / 14)
		for i = 1, nx do
			for j = 1, nz do
				local place = CFrame.new(room.X0 + 1 + w * (i - 0.5) / nx, y, room.Z0 + 1 + d * (j - 0.5) / nz)
				Kit.put(parent, "Coffer", place, theme, v(w / nx / 12, 1, d / nz / 12))
			end
		end
	elseif kind == "Beams" then
		local alongX = w < d -- beams cross the shorter way
		local count = math.round(math.max(w, d) / 9)
		for i = 1, count do
			local t = (i - 0.5) / count
			local size = if alongX then v(w, 1.5, 1.2) else v(1.2, 1.5, d)
			local place = if alongX then v(cx, y - 0.75, room.Z0 + 1 + d * t) else v(room.X0 + 1 + w * t, y - 0.75, cz)
			Kit.block(parent, "Beam", size, CFrame.new(place), { Theme = theme, CanCollide = false })
		end
	end
end

function Shell.BuildRoom(parent: Instance, room: any)
	local style = Styles[room.Id]
	local base = room.Storey * STOREY
	layFloor(parent, style, room, base)
	for _, side in getSides(room) do
		local middle, normal, length = side[1], side[2], side[3]
		for storey = 0, if room.Tall then 1 else 0 do
			local y = base + storey * STOREY
			local frame = getWallFrame(middle, normal, length, y)
			if
				not (style.OpenSide and normal:Dot(style.OpenSide) > 0.9)
				and not (style.OpenAbove and storey == 1 and math.abs(normal.X) > 0.9)
			then
				wall(parent, style, frame, length, STOREY, findOpenings(frame, length))
			end
		end
	end
	if style.Ceiling then
		layCeiling(parent, style, room, if room.Storey == 1 or room.Tall then ROOF else CLEAR)
	end
end

-- ---------------------------------------------------------------- rails, stairs and balconies

-- A railing between two points on the same floor. kind: Balustrade, RailingIron or RailingGlass.
function Shell.Rail(parent: Instance, kind: string, a: Vector3, b: Vector3, theme: any)
	local length = (b - a).Magnitude
	local along = (b - a).Unit
	local count = math.max(1, math.round(length / 6))
	local frame = CFrame.fromMatrix(a, along, Vector3.yAxis, along:Cross(Vector3.yAxis))
	for i = 1, count do
		Kit.put(parent, kind, frame * CFrame.new(length * (i - 0.5) / count, 0, 0), theme, v(length / count / 6, 1, 1))
	end
	if kind == "Balustrade" then
		for _, x in { 0, length } do
			Kit.put(parent, "BalustradePost", frame * CFrame.new(x, 0, 0), theme)
		end
	end
end

-- A balcony floor with a moulded edge. The rails are separate.
function Shell.Balcony(parent: Instance, theme: any, floor: string, a: Vector3, b: Vector3)
	Kit.span(parent, floor, a - Vector3.yAxis * 0.8, b + Vector3.yAxis * UPPER_FLOOR_FINISH, { Theme = theme }) -- above the wall tops it meets
	Kit.span(parent, "Trim", a - Vector3.yAxis * 2, b - Vector3.yAxis * 0.8, { Theme = theme })
end

-- A straight flight from `foot`, climbing `rise` over `run` along `direction`.
function Shell.Flight(
	parent: Instance,
	theme: any,
	foot: Vector3,
	direction: Vector3,
	width: number,
	run: number,
	rise: number
)
	local frame = CFrame.fromMatrix(foot, direction:Cross(Vector3.yAxis), Vector3.yAxis, -direction) -- climbs towards -Z
	local steps = 32
	local going, riser = run / steps, rise / steps
	for i = 1, steps do
		local top = riser * i
		local low = math.max(0, top - riser - 1.6)
		Kit.block(
			parent,
			"MarbleCream",
			v(width, top - low, going),
			frame * CFrame.new(0, (top + low) / 2, -going * (i - 0.5)),
			{ CanCollide = false }
		)
		Kit.block(
			parent,
			"Accent",
			v(width * 0.6, 0.08, going + 0.02),
			frame * CFrame.new(0, top + 0.02, -going * (i - 0.5)),
			{ Theme = theme, CanCollide = false, CastShadow = false }
		)
	end
	local slope = math.atan2(rise, run)
	local length = math.sqrt(rise * rise + run * run)
	local ramp = frame * CFrame.new(0, rise / 2, -run / 2) * CFrame.Angles(slope, 0, 0)
	Kit.barrier(parent, v(width, 1, length), ramp * CFrame.new(0, -0.35, 0))
	for _, side in { -1, 1 } do
		local x = side * (width / 2 + 0.25)
		Kit.block(parent, "Trim", v(0.7, 2.6, length), ramp * CFrame.new(x, -0.2, 0), { Theme = theme })
		Kit.block(parent, "Brass", v(0.35, 0.35, length), ramp * CFrame.new(x, 3.6, 0), { CanCollide = false })
		for i = 0, 15 do
			Kit.block(
				parent,
				"Brass",
				v(0.14, 2.9, 0.14),
				frame * CFrame.new(x, rise * (i + 0.5) / 16 + 2.6, -run * (i + 0.5) / 16),
				{ CanCollide = false, CastShadow = false }
			)
		end
		Kit.barrier(parent, v(0.4, 4, length), ramp * CFrame.new(x, 2, 0), true)
	end
end

-- ---------------------------------------------------------------- atrium

local WELL = MuseumPlan.WellRadius
local APOTHEM = MuseumPlan.AtriumApothem

-- The curved railings' collision: straight pieces between two angles (degrees, anticlockwise from east).
local function curvedBarrier(parent: Instance, r: number, a0: number, a1: number, y: number, center: Vector3?)
	local count = math.max(1, math.ceil((a1 - a0) / 11.25))
	local step = (a1 - a0) / count
	for i = 1, count do
		local place = CFrame.new(center or Vector3.zero) * turn(a0 + step * (i - 0.5)) * CFrame.new(r, y + 1.9, 0)
		Kit.barrier(parent, v(0.8, 3.8, 2 * r * math.tan(math.rad(step / 2)) + 0.2), place, true)
	end
end
Shell.CurvedBarrier = curvedBarrier

local function buildGrandStairs(parent: Instance, theme: any)
	Kit.put(parent, "Atrium_StairEast", CFrame.identity, theme)
	Kit.put(parent, "Atrium_StairWest", CFrame.identity, theme)
	local first, last, inner, outer, count = 104, 168, 36, 46, 16 -- as STAIR in blender/grand/architecture.py
	local step = math.rad((last - first) / count)
	local middle = (inner + outer) / 2
	local run, rise = middle * step, STOREY / count
	for _, side in { 1, -1 } do
		for i = 1, count do
			local angle = math.rad(first) + step * (i - 0.5)
			local place = CFrame.Angles(0, side * angle, 0) * CFrame.new(0, rise * (i - 0.5), middle) -- round from the south
			local climb = place * CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.Angles(-math.atan2(rise, run), 0, 0)
			Kit.barrier(parent, v(outer - inner - 1, 1, run * 1.14 + 0.6), climb * CFrame.new(0, -0.45, 0))
			for _, edge in { -1, 1 } do
				local long = (middle + edge * 5) * step + 0.4
				Kit.barrier(parent, v(0.7, 5.5, long * 1.15), climb * CFrame.new(edge * 4.8, 2, 0), true)
			end
		end
	end
end

-- A lobby with a spiral stair behind one of the octagon's slanted walls. Drawn for the south-east; quarter turns for the rest.
local function buildLobby(parent: Instance, quarters: number, toDome: boolean)
	local frame = turn(90 * quarters)
	local style = Styles.Lobby
	local theme = style.Theme
	-- The room at the top stands out above the roof: it is clad in stone like the rest of the roofline, not the lobby's dark green.
	local roofStyle = {
		Plain = true,
		Theme = {
			Wall = { Material = Enum.Material.Limestone, Color = Color3.fromRGB(208, 196, 168) },
			Trim = theme.Trim,
			Accent = theme.Accent,
			Ceiling = Color3.fromRGB(208, 196, 168),
		},
	}
	local edge, corner = 94.75, 72 -- the slanted wall's line is x + z = edge

	local function doorways(x: number, z: number, y: number): boolean
		local p = frame * v(x, y, z)
		for _, doorway in MuseumPlan.Doorways do
			if (v(doorway[1], doorway[3], doorway[2]) - p).Magnitude < 0.5 then
				return true
			end
		end
		return false
	end
	local function triangle(
		x0: number,
		z0: number,
		size: number,
		y: number,
		thick: number,
		material: string,
		clad: { [string]: any }?
	)
		-- right angle at (x0, z0), legs towards -x and -z
		local place = CFrame.fromMatrix(
			v(x0 - size / 2, y - thick / 2, z0 - size / 2),
			Vector3.yAxis,
			-Vector3.xAxis,
			Vector3.zAxis
		)
		Kit.block(parent, material, v(thick, size, size), frame * place, { Wedge = true, Theme = clad or theme })
	end
	local function slab(x0: number, x1: number, z0: number, z1: number, y: number, thick: number, material: string)
		local size = v(x1 - x0, thick, z1 - z0)
		Kit.block(
			parent,
			material,
			size,
			frame * CFrame.new((x0 + x1) / 2, y - thick / 2, (z0 + z1) / 2),
			{ Theme = theme }
		)
	end

	local legs = 2 * corner - edge
	triangle(corner, corner, legs, 0, 1, "MarbleBlack")
	local hole = 58.2 -- the stair fills the corner beyond this
	local function holedFloor(y: number)
		local far = corner - TIE -- short of the wall's far face
		triangle(far, hole, corner + hole - edge, y, 1.9, "MarbleBlack")
		slab(edge - hole, hole, hole, far, y, 1.9, "MarbleBlack")
		triangle(edge - hole, far, edge - hole - (edge - corner), y, 1.9, "MarbleBlack")
	end
	holedFloor(STOREY)
	if toDome then
		holedFloor(56)
	else
		triangle(corner, corner, legs, ROOF + 1, 1, "Ceiling")
	end

	for storey = 0, 1 do
		local y = storey * STOREY
		local length = legs
		for _, side in
			{
				{ v(corner, y, corner - length / 2), -Vector3.xAxis, v(corner, y, 52) },
				{ v(corner - length / 2, y, corner), -Vector3.zAxis, v(52, y, corner) },
			}
		do
			local wallFrame = getWallFrame(side[1] - Vector3.yAxis * y, side[2], length, y)
			local openings = {}
			if doorways(side[3].X, side[3].Z, y) then
				table.insert(openings, { At = wallFrame:PointToObjectSpace(side[3]).X, Width = 8 })
			end
			wall(parent, style, frame * wallFrame, length, STOREY, openings)
		end
	end

	local axis = v(64.5, 0, 64.5)
	local function spiral(piece: string, y: number, rise: number, turns: number, start: number, lands: boolean)
		local place = frame * CFrame.new(axis + Vector3.yAxis * y) * turn(start)
		Kit.put(parent, piece, place)
		local count = math.round(rise / 0.82)
		local step = 360 * turns / count
		for i = 0, count - 1 do
			local tread = place * turn(step * i) * CFrame.new(3.2, rise * (i + 1) / count - 0.15, 0)
			Kit.barrier(parent, v(5.6, 0.3, math.max(1.6, 4.2 * math.rad(step) * 1.4)), tread)
		end
		if lands then -- where the stair stops, a landing carries you over the well to the floor
			slab(hole, 64.5, hole, 64.5, y + rise, 1.9, "MarbleBlack")
		end
	end
	-- A stair that stops at a floor must arrive heading for open floor, not the wall: hence the start angles.
	spiral("Spiral_Lower", 0, STOREY, 1.25, if toDome then 90 else 0, not toDome)
	if toDome then
		spiral("Spiral_Upper", STOREY, 30, 1.75, 180, true)
	end
	-- Rails round the stairwell on the upper floors, open where the stair arrives.
	for _, y in if toDome then { STOREY, 56 } else { STOREY } do
		local side = if y == STOREY then { 64.6, 71 } else { hole, 64.4 } -- the upper stair arrives the other way round
		local rail = { { v(hole, y, 64.6), v(hole, y, 71) }, { v(side[1], y, hole), v(side[2], y, hole) } }
		for _, ends in rail do
			local a, b = frame * ends[1], frame * ends[2]
			Shell.Rail(parent, "RailingIron", a, b, theme)
		end
	end
	for _, y in { 22, 46 } do
		Kit.put(parent, "Lantern", frame * CFrame.new(51, y + 2, 51), theme)
		Kit.light(
			parent,
			"PointLight",
			frame * CFrame.new(53, y - 6, 53),
			{ Range = 34, Brightness = 1.1, Color = Color3.fromRGB(255, 206, 150) }
		)
	end

	if toDome then -- the room at the top, behind the drum
		local back = turn(90 * quarters - 45) -- +X now points along the diagonal
		local room = { { v(67, 56, 23), -Vector3.zAxis, 26 }, { v(67, 56, -23), Vector3.zAxis, 26 } }
		for _, side in room do
			local wallFrame = getWallFrame(side[1] - Vector3.yAxis * 56, side[2], side[3], 56)
			wall(parent, roofStyle, back * wallFrame, side[3], 22, {})
		end
		for _, side in
			{ { v(corner, 0, corner - legs / 2), -Vector3.xAxis }, { v(corner - legs / 2, 0, corner), -Vector3.zAxis } }
		do
			wall(parent, roofStyle, frame * getWallFrame(side[1], side[2], legs, STOREY * 2), legs, 26, {})
		end
		triangle(corner, corner, legs, 77, 1, "Ceiling", roofStyle.Theme)
		Kit.block(parent, "Ceiling", v(14, 1, 48), back * CFrame.new(61, 76.5, 0), { Theme = roofStyle.Theme })
		Kit.block(parent, "MarbleBlack", v(1, 1, 48), back * CFrame.new(67.2, 55.45, 0), { Theme = theme })
		Kit.put(parent, "Lantern", back * CFrame.new(74, 76, 0), theme)
		Kit.light(
			parent,
			"PointLight",
			back * CFrame.new(74, 66, 0),
			{ Range = 44, Brightness = 1.4, Color = Color3.fromRGB(255, 206, 150) }
		)
	end
end

function Shell.BuildAtrium(parent: Instance)
	local style = Styles.Atrium
	local theme = style.Theme
	local legs = 2 * APOTHEM * math.tan(math.rad(22.5))

	-- Floor: one slab under the inlaid circle.
	Kit.block(parent, style.Floor, v(144, 1, 144), CFrame.new(0, -0.53, 0), { Theme = theme })
	Kit.put(parent, "Atrium_Floor", CFrame.identity, theme)
	Kit.put(parent, "Atrium_Platform", CFrame.identity, theme)

	for k = 0, 7 do
		local place = turn(45 * k)
		Kit.put(parent, "Atrium_Balcony", place, theme)
		Kit.put(parent, "Atrium_Entablature", place, theme)
		Kit.put(parent, if k == 1 or k == 5 then "Atrium_DrumDoor" else "Atrium_Drum", place, theme)
		Kit.put(parent, "Atrium_Dome", place, theme)
		Kit.put(parent, "Atrium_RailTop", place, theme)
		Kit.put(parent, if k == 2 then "Atrium_RailGap" else "Atrium_Rail", place, theme)
		if k == 2 then
			curvedBarrier(parent, WELL + 0.9, 67.5, 79.5, STOREY)
			curvedBarrier(parent, WELL + 0.9, 100.5, 112.5, STOREY)
		else
			curvedBarrier(parent, WELL + 0.9, 45 * k - 22.5, 45 * k + 22.5, STOREY)
		end
		curvedBarrier(parent, 46.4, 45 * k - 22.5, 45 * k + 22.5, 56)
		for _, d in { -6, 6 } do
			Kit.put(parent, "Column_Giant", turn(45 * k + 22.5 + d) * CFrame.new(49.5, 0, 0), theme)
		end

		-- The octagon's wall: thick and arched on the four main sides, a door to a lobby on the slanted ones.
		local main = k % 2 == 0
		local depth = if main then 6 else 1
		for storey = 0, 1 do
			local y = storey * STOREY
			local frame = place * getWallFrame(v(APOTHEM + depth, 0, 0), -Vector3.xAxis, legs + 0.8, y)
			wall(
				parent,
				style,
				frame,
				legs + 0.8,
				if storey == 1 then CLEAR else STOREY,
				{ { At = (legs + 0.8) / 2, Width = if main then 22 else 8 } },
				depth
			)
		end
		if main then -- the floor inside the thick upper arch
			Kit.block(
				parent,
				"MarbleCream",
				v(6.2, 1.6, 22),
				place * CFrame.new(APOTHEM + 3.1 - TIE, STOREY - 0.72, 0), -- proud of the lintel under it
				{ Theme = theme }
			)
		end
	end
	Kit.put(parent, "Atrium_Oculus", CFrame.identity, theme)
	Kit.put(parent, "Atrium_Landing", CFrame.identity, theme)
	curvedBarrier(parent, 36.2, 78, 102, STOREY)
	buildGrandStairs(parent, theme)
	-- The wall the drum stands on, seen from the dome gallery's back.
	for quarters = 0, 3 do
		buildLobby(parent, quarters, quarters == 1 or quarters == 3)
	end
end

-- ---------------------------------------------------------------- roofs of the great halls

function Shell.BuildHallRoof(parent: Instance, room: any, bay: string, endPiece: boolean)
	local theme = Styles[room.Id].Theme
	local count = math.round((room.X1 - room.X0) / 19)
	local cz = (room.Z0 + room.Z1) / 2
	for i = 1, count do
		Kit.put(parent, bay, CFrame.new(room.X0 + (room.X1 - room.X0) * (i - 0.5) / count, ROOF, cz), theme)
	end
	if endPiece then
		for _, x in { room.X0 + 0.6, room.X1 - 0.6 } do
			Kit.put(parent, "VaultEnd", CFrame.new(x, ROOF, cz), theme)
		end
	end
end

-- A flat ceiling with a round hole of radius 30 in its middle, for the north hall's glass eye.
function Shell.BuildEye(parent: Instance, room: any)
	local theme = Styles[room.Id].Theme
	local cx, cz = (room.X0 + room.X1) / 2, (room.Z0 + room.Z1) / 2
	local half = 46
	local y0, y1 = ROOF + TIE, ROOF + 1
	local solid = { Theme = theme }
	slabSpan(parent, "Ceiling", v(room.X0, y0, room.Z0), v(cx - half, y1, room.Z1), solid)
	slabSpan(parent, "Ceiling", v(cx + half, y0, room.Z0), v(room.X1, y1, room.Z1), solid)
	for k = 0, 7 do
		local apothem, reach = 30.3, 22
		Kit.block(
			parent,
			"Ceiling",
			v(reach, 0.94 + 0.01 * k, 2 * (apothem + reach) * math.tan(math.rad(22.5))),
			CFrame.new(cx, y0 + 0.5, cz) * turn(45 * k) * CFrame.new(apothem + reach / 2, 0, 0),
			solid
		)
	end
	Kit.put(parent, "North_Ceiling", CFrame.new(cx, ROOF, cz), theme)
end

return Shell
