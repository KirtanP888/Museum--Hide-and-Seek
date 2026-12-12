--!strict
-- READ-ONLY scanners for T6 (z-fighting) and the invisible-wall bugs (T44 and others). Changes nothing in the place.
-- Run in Studio (Edit mode is enough) with execute_luau: paste this file, then call `return Sweep.ZFight()` or
-- `return Sweep.Invisible()`. Each returns a text report; fix what it finds in the builder (studio/museum), not by hand.

local Sweep = {}

local SKIP_BELOW = 0.9 -- parts more transparent than this are not drawn, so they cannot flicker
local STEP = 0.04 -- studs: two faces closer than this on the same plane count as a tie

local function museum(): Instance
	return workspace:FindFirstChild("Museum") or workspace
end

-- Faces of a block-shaped part whose axes line up with the world. Returns { axis, sign, d, u0, u1, v0, v1 }.
local function faces(part: BasePart): { { number } }?
	if part:IsA("MeshPart") or part:IsA("UnionOperation") then
		return nil
	end
	if (part :: Part).Shape ~= Enum.PartType.Block then
		return nil
	end
	local c = part.CFrame
	local axes = { c.RightVector, c.UpVector, c.LookVector }
	local map = {} -- which world axis each local axis lies along
	for i, a in axes do
		local best, bi = 0, 0
		for w, comp in { a.X, a.Y, a.Z } do
			if math.abs(comp) > best then
				best, bi = math.abs(comp), w
			end
		end
		if best < 0.9995 then
			return nil -- tilted: ignore
		end
		map[i] = { bi, if (({ a.X, a.Y, a.Z })[bi] :: number) > 0 then 1 else -1 }
	end
	local half = part.Size / 2
	local halves = { half.X, half.Y, half.Z }
	local pos = { c.Position.X, c.Position.Y, c.Position.Z }
	local extent = {} -- half-size along each world axis
	for i = 1, 3 do
		extent[map[i][1]] = halves[i]
	end
	local out = {}
	for w = 1, 3 do
		local o1, o2 = (w % 3) + 1, ((w + 1) % 3) + 1
		for _, sign in { -1, 1 } do
			table.insert(out, {
				w,
				sign,
				pos[w] + sign * extent[w],
				pos[o1] - extent[o1],
				pos[o1] + extent[o1],
				pos[o2] - extent[o2],
				pos[o2] + extent[o2],
			})
		end
	end
	return out
end

-- Pairs of visible faces that point the same way, sit within STEP of one plane and overlap: they flicker.
function Sweep.ZFight(limit: number?): string
	local buckets: { [string]: { { any } } } = {}
	local count = 0
	for _, part in museum():GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < SKIP_BELOW and part.Name ~= "Collision" then
			local list = faces(part)
			if list then
				for _, f in list do
					local key = `{f[1]}:{f[2]}:{math.floor((f[3] :: number) / STEP)}`
					buckets[key] = buckets[key] or {}
					table.insert(buckets[key], { part, f })
					count += 1
				end
			end
		end
	end
	local found = {}
	for key, list in buckets do
		local axis, sign, cell = table.unpack(string.split(key, ":"))
		local neighbours = { list, buckets[`{axis}:{sign}:{tonumber(cell) :: number + 1}`] }
		for i, a in list do
			for _, other in neighbours do
				for j, b in other do
					if (other ~= list or j > i) and a[1] ~= b[1] then
						local fa, fb = a[2] :: { number }, b[2] :: { number }
						if math.abs(fa[3] - fb[3]) < STEP then
							local du = math.min(fa[5], fb[5]) - math.max(fa[4], fb[4])
							local dv = math.min(fa[7], fb[7]) - math.max(fa[6], fb[6])
							if du > 0.05 and dv > 0.05 then
								local pa, pb = a[1] :: BasePart, b[1] :: BasePart
								if pa.Parent ~= pb.Parent or pa.Material ~= pb.Material or pa.Color ~= pb.Color then
									local name = string.sub("XYZ", fa[1], fa[1])
									local dir = if fa[2] > 0 then "+" else "-"
									local at = string.format("%.2f", fa[3])
									local size = string.format("%.1f x %.1f", du, dv)
									table.insert(found, {
										du * dv,
										`{pa:GetFullName()} + {pb:GetFullName()} | {name}{dir} at {at} overlap {size} near {pa.Position}`,
									})
								end
							end
						end
					end
				end
			end
		end
	end
	table.sort(found, function(x, y)
		return x[1] > y[1]
	end)
	local lines = { `{count} faces checked, {#found} coplanar overlaps (largest first, up to {limit or 80}):` }
	for i = 1, math.min(#found, limit or 80) do
		table.insert(lines, found[i][2])
	end
	return table.concat(lines, "\n")
end

-- Solid parts that cannot be seen: the only things a player can walk into without seeing them.
-- Groups them by name; "Collision" slabs are the builder's stairs and railings (Kit.barrier).
function Sweep.Invisible(): string
	local groups: { [string]: { BasePart } } = {}
	for _, part in museum():GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide and part.Transparency >= 0.95 then
			local key = `{part.Name} [{part.CollisionGroup}]`
			groups[key] = groups[key] or {}
			table.insert(groups[key], part)
		end
	end
	local lines = {}
	for key, list in groups do
		table.insert(lines, `{key}: {#list} parts`)
		table.sort(list, function(a, b)
			return a.Size.Magnitude > b.Size.Magnitude
		end)
		for i = 1, math.min(#list, 6) do
			table.insert(lines, `   {list[i].Position} size {list[i].Size} {list[i]:GetFullName()}`)
		end
	end
	-- Convex hulls fill in hollows (arches, rings, gates): a hull much bigger than its mesh is a wall in the air.
	for _, part in museum():GetDescendants() do
		if part:IsA("MeshPart") and part.CanCollide and part.CollisionFidelity == Enum.CollisionFidelity.Hull then
			local s = part.Size
			if s.X > 6 and s.Z > 6 and s.Y > 3 then
				table.insert(lines, `HULL {part:GetFullName()} size {s} at {part.Position}`)
			end
		end
	end
	table.sort(lines)
	return table.concat(lines, "\n")
end

return Sweep
