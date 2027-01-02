-- Immediate, collision-free LOD. Also used when a device has no local mesh budget.
local G = require(game:GetService("ReplicatedStorage").Z.Shared.Geometry)
local Weave = require(script.Parent.Weave)
local N = {}
local C, V, A = CFrame.new, Vector3.new, CFrame.Angles
local M = Enum.Material
local finishes = {
	alloy = M.Metal,
	gold = M.Metal,
	ceramic = M.SmoothPlastic,
	glass = M.Glass,
	fur = M.Fabric,
	ice = M.Glass,
	stone = M.Slate,
	light = M.Neon,
	rubber = M.Rubber,
	feather = M.Fabric,
	matte = M.SmoothPlastic,
}
function N.material(kind)
	return finishes[kind] or M.SmoothPlastic
end
local function pos(r)
	return V(r[1], r[2], r[3])
end
local function size(v, s)
	return (v * s):Max(V(0.012, 0.012, 0.012))
end
local function axis(p, q, shape)
	local back = (p - q).Unit
	local u = Weave.basis(shape, -back)
	local v = back:Cross(u)
	local angle = shape.roll or 0
	local x = u * math.cos(angle) - v * math.sin(angle)
	return CFrame.fromMatrix((p + q) * 0.5, x, back:Cross(x), back)
end
local function body(m, cf, s, surface, first, last, detail)
	local rows = surface.sections
	local a, b = rows[first], rows[last]
	if a[4] + a[5] < b[4] + b[5] then
		a, b = b, a
	end
	local p, q = pos(a) * s, pos(b) * s
	local len = (q - p).Magnitude
	if len < 0.001 then
		return
	end
	local w, h = 0, 0
	for i = first, last do
		w, h = math.max(w, rows[i][4]), math.max(h, rows[i][5])
	end
	local frame = cf * axis(p, q, surface)
	local col, mat = surface.color, N.material(surface.finish)
	local sharp = (b[4] + b[5]) / (w + h) < 0.26 and (a[4] + a[5]) / (w + h) > 0.63
	local block = surface.style == "plate" or surface.style == "cut"
	if sharp and (block or surface.finish == "ivory") and len > math.max(w, h) * s * 0.78 then
		local y = math.max(w, h) * s
		local x = math.min(w, h) * s
		if w > h then
			frame *= A(0, 0, math.pi * 0.5)
		end
		if detail and len > y * 0.7 then
			for j = 0, 1 do
				G.wedge(
					m,
					frame * A(0, 0, math.pi * j) * C(0, y * 0.511, 0),
					size(V(x * 1.71, y * 1.03, len * 1.063), 1),
					col,
					mat
				)
			end
		else
			G.wedge(m, frame, size(V(x * 1.63, y * 1.55, len * 1.09), 1), col, mat)
		end
	else
		local broad = math.min(w, h) * s
		local extra = if sharp then 0.23 else 0.38
		local taper = if sharp then 1.612 else 1.949
		local dims = size(V(w * taper * s, h * taper * s, len + math.min(len * 0.43, broad * extra)), 1)
		local build = if block
				and last - first == 1
				and math.min(w, h) < math.max(w, h) * 0.44
			then G.box
			else G.orb
		build(m, frame, dims, col, mat)
	end
end
local function ribbon(m, cf, s, surface, detail)
	local rows = surface.sections
	local mid = rows[math.ceil(#rows / 2)]
	local wide = surface.ribbon == 1 or (not surface.ribbon and mid[4] >= mid[5])
	local lastA, lastB
	for i, row in rows do
		if not detail and i > 1 and i < #rows and i ~= math.ceil(#rows / 2) then
			continue
		end
		local a, b = pos(rows[math.max(i - 1, 1)]), pos(rows[math.min(i + 1, #rows)])
		local basis = axis(a, b, surface)
		local chord = if wide then basis.RightVector * row[4] else basis.UpVector * row[5]
		local up = if wide then basis.UpVector else basis.RightVector
		local depth = if wide then row[5] else row[4]
		if up.Y < 0 then
			up = -up
		end
		local center = pos(row) + up * depth * 0.63
		local left, right = cf * ((center - chord) * s), cf * ((center + chord) * s)
		if lastA then
			local thickness = math.max(0.046, math.min(0.422, depth * 1.178) * s)
			G.triangle(m, lastA, lastB, right, thickness, surface.color, N.material(surface.finish))
			G.triangle(m, lastA, right, left, thickness, surface.color, N.material(surface.finish))
		end
		lastA, lastB = left, right
	end
end
function N.make(m, cf, s, surface, detail)
	local rows = surface.sections
	local style = surface.style
	local col, mat = surface.color, N.material(surface.finish)
	if surface.ribbon then
		ribbon(m, cf, s, surface, detail)
	elseif surface.native then
		for _, e in surface.native do
			G.orb(
				m,
				cf * C(V(e[1], e[2], e[3]) * s) * A(e[7] or 0, e[8] or 0, e[9] or 0),
				size(V(e[4], e[5], e[6]), 2 * s),
				col,
				mat
			)
		end
	elseif style == "egg" or style == "disc" then
		local f = surface.frame
		local create = if style == "egg" then G.orb else G.round
		create(m, cf * C(f.Position * s) * f.Rotation, size(surface.size, s), col, mat)
	elseif style == "tyre" then
		local w = (pos(rows[#rows]) - pos(rows[1])).Magnitude
		local d = rows[3][4] * 2
		G.round(m, cf, size(V(w, d, d), s), col, mat)
	elseif style == "line" then
		local stride = if detail then 1 else #rows - 1
		for i = 1, #rows - 1, stride do
			local a, b = rows[i], rows[i + stride]
			G.rod(m, cf * (pos(a) * s), cf * (pos(b) * s), (a[4] + b[4]) * s, col, mat)
		end
	elseif surface.scallop then
		local a, b = pos(rows[1]), pos(rows[#rows])
		local start = cf * (a * s)
		local left, right =
			cf * ((b - surface.axis * rows[#rows][4]) * s), cf * ((b + surface.axis * rows[#rows][4]) * s)
		if detail then
			local inside = cf * ((a + (b - a) * (1 - surface.scallop)) * s)
			G.triangle(m, start, left, inside, 0.087 * s, col, mat)
			G.triangle(m, start, inside, right, 0.087 * s, col, mat)
		else
			G.triangle(m, start, left, right, 0.094 * s, col, mat)
		end
	else
		local bend = math.ceil(#rows * 0.5)
		local a, b = pos(rows[1]), pos(rows[#rows])
		local interior = pos(rows[bend])
		local redirect = (b - a).Unit:Cross(interior - a).Magnitude
		local piercing = (rows[#rows][4] + rows[#rows][5]) < (rows[bend][4] + rows[bend][5]) * 0.27
		if detail and #rows >= 3 and (redirect > 0.148 or piercing or #rows >= 6) then
			body(m, cf, s, surface, 1, bend, detail)
			body(m, cf, s, surface, bend, #rows, detail)
		else
			body(m, cf, s, surface, 1, #rows, detail)
		end
	end
end
return N
