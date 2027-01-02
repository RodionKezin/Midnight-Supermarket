-- Rotation-minimising loft frames. Used by runtime meshes and by the offline Blender builder.
local Weave = {}
local V = Vector3.new
local function pos(row)
	return V(row[1], row[2], row[3])
end
local function middle(a, b, c, d, tension)
	local m = table.create(6)
	for k = 1, 6 do
		local l, r = b[k] or 0, c[k] or 0
		local value = (l + r) * 0.5 + tension * ((l - (a[k] or 0)) + (r - (d[k] or 0)))
		if k == 4 or k == 5 then
			value = math.clamp(value, math.min(l, r) * 0.93, math.max(l, r) * 1.05)
		end
		m[k] = value
	end
	return m
end
local function project(u, normal)
	local v = u - normal * normal:Dot(u)
	if v.Magnitude < 0.0001 then
		return (if math.abs(normal.Y) < 0.8 then V(0, 1, 0) else V(0, 0, 1)):Cross(normal).Unit
	end
	return v.Unit
end
local function basis(tangent, preferred)
	local u = preferred or (if math.abs(tangent.X) < 0.87 then V(1, 0, 0) else V(0, 0, 1))
	return project(u, tangent)
end
function Weave.basis(shape, w)
	return basis(w, shape.axis)
end
local function pow(x, p)
	return math.sign(x) * math.abs(x) ^ p
end
local pi = math.pi
-- Emit closed contours in outward winding order. No duplicated vertices on UV seams.
function Weave.rings(surface, scale, high)
	local rows = surface.sections
	local path = rows
	if high and not surface.linear and #rows > 2 and surface.style ~= "egg" then
		path = {}
		for i = 1, #rows - 1 do
			table.insert(path, rows[i])
			table.insert(
				path,
				middle(
					rows[i - 1] or rows[i],
					rows[i],
					rows[i + 1],
					rows[i + 2] or rows[i + 1],
					surface.strength or 0.047
				)
			)
		end
		table.insert(path, rows[#rows])
	end
	local sides = if high then surface.sides else math.max(5, math.floor(surface.sides * 0.76 + 0.5))
	if surface.style == "cut" then
		sides = surface.sides
	end
	local centers, loops = table.create(#path), table.create(#path)
	for i, row in path do
		centers[i] = pos(row) * scale
	end
	local right
	local chord = centers[#centers] - centers[1]
	for i, row in path do
		local c = centers[i]
		local back = centers[i - 1] or c
		local front = centers[i + 1] or c
		local tangent = (front - back).Unit
		if i > 1 and i < #path then
			tangent = ((c - back).Unit + (front - c).Unit).Unit
		end
		if surface.parallel then
			tangent = chord.Unit
		end
		local u = if right then project(right, tangent) else basis(tangent, surface.axis)
		right = u
		local v = tangent:Cross(u)
		local roll = (row[6] or 0) + surface.roll
		local a = (u * math.cos(roll) + v * math.sin(roll)) * (row[4] * scale)
		local b = (v * math.cos(roll) - u * math.sin(roll)) * (row[5] * scale)
		if surface.scallop then
			-- The ribs may have different lengths. The chord is intentionally oblique.
			a = surface.axis * (row[4] * scale)
		end
		local ring = table.create(sides)
		local phi0 = if surface.power < 0.7 then 0.5 else 0
		for j = 1, sides do
			local phi = 2 * pi * (j - 1 + phi0) / sides
			local u1 = pow(math.cos(phi), surface.power)
			local shift = if surface.scallop then (c - centers[1]) * (surface.scallop * (1 - u1 * u1)) else V()
			ring[j] = c + a * u1 + b * pow(math.sin(phi), surface.power) - shift
		end
		if surface.scallop and i == #path then
			centers[i] -= (c - centers[1]) * surface.scallop
		end
		loops[i] = ring
	end
	return loops, centers
end
function Weave.faces(rings, centers, vertex, triangle)
	local n = #rings[1]
	local before
	for i, ring in rings do
		local nextRing = table.create(n)
		for j, p in ring do
			nextRing[j] = vertex(p, i, j)
		end
		local cap = if i == 1 or i == #rings then vertex(centers[i], i, 0) else nil
		for k = 1, n do
			local l = k % n + 1
			if before then
				triangle(before[k], before[l], nextRing[l], false)
				triangle(before[k], nextRing[l], nextRing[k], false)
			end
			if cap then
				if i == 1 then
					triangle(cap, nextRing[l], nextRing[k], true)
				else
					triangle(cap, nextRing[k], nextRing[l], true)
				end
			end
		end
		before = nextRing
	end
end
return Weave
