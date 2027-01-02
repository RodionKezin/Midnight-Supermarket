-- Reusable fittings. Placement, taper and scale are chosen by the species.
local O = {}
local Draft = require(script.Parent.Draft)
local V = Vector3.new
local X, Z = V(1, 0, 0), V(0, 0, 1)
function O.eye(head, d, x, y, z, yaw, roll, w, h, slit)
	local side = Draft.side(d)
	local m = head:joint("Eye" .. side, "eye", d * x, y, z, d)
	local a = CFrame.Angles(0, -d * yaw, 0) * CFrame.Angles(0, 0, d * roll)
	local function layer(t, across, up, out, rx, ry, rz, level)
		local at = a * V(across, up, -out)
		local r, s, b = a:ToEulerAnglesXYZ()
		m:egg(t, at.X, at.Y, at.Z, rx * w, ry * h, rz * w, r, s, b, level)
	end
	layer("ink", 0, 0, 0, 1.12, 1.09, 0.40)
	layer("white", 0, -0.028, 0.028, 0.982, 0.924, 0.395)
	layer("ink", -d * 0.032, 0.004, 0.065, 0.749, 0.902, 0.39, 1)
	layer("iris", -d * 0.034, -0.012, 0.092, 0.66, 0.814, 0.38)
	layer("ink", -d * 0.045, 0.004, 0.171, slit and 0.281 or 0.43, 0.611, 0.319)
	layer("glint", -0.061, 0.093, 0.246, 0.191, 0.181, 0.141)
	layer("white", 0.069, -0.094, 0.228, 0.084, 0.085, 0.087, 1)
	local base = V(d * x, y, z)
	local pts = {}
	for _, q in
		{
			{ -1, -0.15, 0.13, 0.026 },
			{ -0.61, 0.74, 0.24, 0.06 },
			{ 0.13, 1.01, 0.25, 0.085 },
			{
				0.87,
				0.68,
				0.12,
				0.073,
			},
			{
				1.44,
				0.92,
				-0.35,
				0.01,
			},
		}
	do
		local pt = base + a * V(q[1] * d * w, q[2] * h, -q[3] * w)
		table.insert(pts, { pt.X, pt.Y, pt.Z, q[4] })
	end
	head:line("ink", 0.04, pts, 1)
end
function O.core(body, x, y, z, r)
	local m = body:joint("Core", "core", x, y, z, 0, r)
	for _, row in
		{
			{ "onyx", 0.61, 0, 0.28 },
			{ "gold", 0.54, -0.135, 0.13 },
			{ "ink", 0.429, -0.21, 0.11 },
			{
				"light",
				0.328,
				-0.27,
				0.088,
			},
		}
	do
		m:disc(row[1], 0, 0, row[3], row[2], row[4], -Z)
	end
	m:cut("glint", {
		{ 0, 0.358, -0.336, 0.016, 0.024 },
		{ 0, -0.014, -0.364, 0.192, 0.133 },
		{ 0, -0.328, -0.336, 0.016, 0.024 },
	}, X)
	for d = 1, 3 do
		local t = 2 * math.pi * d / 3
		local x0, y0 = math.sin(t), math.cos(t)
		local ax = V(y0, -x0, 0)
		m:plate("porcelain", {
			{ x0 * 0.51, y0 * 0.51, -0.186, 0.139, 0.109 },
			{ x0 * 0.7, y0 * 0.7, -0.104, 0.206, 0.152 },
			{
				x0 * 0.94,
				y0 * 0.94,
				0.02,
				0.03,
				0.045,
			},
		}, ax, 1)
	end
	return m
end
function O.claws(joint, span, reach, baseY, count, pigment)
	for i = 1, count do
		local k = (i - (count + 1) / 2) / ((count - 1) / 2)
		local x = span * k
		local z = reach - 0.095 * math.abs(k)
		joint:loft(pigment or "bone", {
			{ x * 0.82, baseY + 0.09, -z + 0.27, 0.119, 0.136 },
			{ x, baseY + 0.05, -z, 0.145, 0.126 },
			{ x * 1.15, baseY - 0.072, -z - 0.245, 0.016, 0.017 },
		}, { axis = X, sides = 7, detail = if i == 1 or i == count then 0 else 1 })
	end
end
function O.flame(j, x, y, z, h, d, key, detail)
	local r = h * 0.177
	j:loft(key, {
		{ x, y, z, r * 0.7, r * 0.76 },
		{ x + d * 0.051 * h, y + 0.28 * h, z + 0.12 * h, r, r * 1.19 },
		{ x - 0.026 * d * h, y + 0.63 * h, z + 0.23 * h, r * 0.63, r * 0.68 },
		{ x + 0.113 * d * h, y + h, z + 0.36 * h, 0.015, 0.019 },
	}, { axis = X, sides = 8, detail = detail })
end
return O
