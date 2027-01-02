-- A rest skeleton in studs. Each cross section is {x,y,z, halfWidth,halfDepth[,roll]}.
-- All parts are expressed in the joint's local frame. No Instances or yielding here.
local Draft = {}
local Joint = {}
Joint.__index = Joint
local V = Vector3.new
local stock = {
	ink = { "101427", "matte" },
	onyx = { "202337", "alloy" },
	steel = { "637093", "alloy" },
	titanium = { "C1D2DC", "alloy" },
	gold = { "F8AE42", "gold" },
	bone = { "FFF1CA", "ivory" },
	porcelain = { "FFEDCD", "ceramic" },
	white = { "FFF9E7", "eye" },
	glint = { "FFFFFF", "light" },
	rubber = { "171827", "rubber" },
	glass = { "264568", "glass" },
	inner = { "56162C", "matte" },
	tongue = { "E4505D", "skin" },
	jet = { "101126", "rubber" },
}
local function child(sheet, parent, name, kind, x, y, z, side, scale)
	assert(not sheet.byName[name], name)
	local s = if parent then parent.scale else 1
	local offset = V(x, y, z) * s
	local node = setmetatable({
		sheet = sheet,
		name = name,
		kind = kind,
		side = side or 0,
		parent = parent,
		scale = s * (scale or 1),
		offset = offset,
		center = (if parent then parent.center else V()) + offset,
		surfaces = {},
	}, Joint)
	table.insert(sheet.joints, node)
	sheet.byName[name] = node
	return node
end
function Draft.new(id, form, colors)
	local palette = table.clone(stock)
	for k, v in colors do
		palette[k] = v
	end
	local sheet = { id = id, form = form, colors = palette, joints = {}, byName = {} }
	sheet.root = child(sheet, nil, "Root", "root", 0, 0, 0)
	return sheet
end
function Joint:joint(name, kind, x, y, z, side, scale)
	return child(self.sheet, self, name, kind, x, y, z, side, scale)
end
-- Bake a rigid rest orientation into the surface, so all animation sockets retain identity axes.
function Joint:orient(rotation)
	for _, surface in self.surfaces do
		local rows = surface.sections
		local a, b = rows[1], rows[2]
		if not surface.axis then
			local tangent = (V(b[1], b[2], b[3]) - V(a[1], a[2], a[3])).Unit
			surface.axis = if math.abs(tangent.X) < 0.87 then V(1, 0, 0) else V(0, 0, 1)
		end
		surface.axis = rotation * surface.axis
		if surface.frame then
			surface.frame = rotation * surface.frame
		end
		for _, row in rows do
			local v = rotation * V(row[1], row[2], row[3])
			row[1], row[2], row[3] = v.X, v.Y, v.Z
		end
	end
	return self
end
function Joint:loft(pigment, section, opts)
	local info = assert(self.sheet.colors[pigment], pigment)
	opts = opts or {}
	local surface = {
		pigment = pigment,
		color = info[1],
		finish = info[2],
		axis = opts.axis,
		sections = section,
		sides = opts.sides or 10,
		power = opts.power or 1,
		linear = opts.linear == true,
		parallel = opts.parallel == true,
		detail = opts.detail or 0,
		style = opts.style or "curve",
		scallop = opts.scallop,
		strength = opts.strength,
		roll = opts.roll or 0,
	}
	table.insert(self.surfaces, surface)
	return surface
end
-- An ellipsoid with an arbitrary long axis and its own elliptical cross section.
-- rx,ry,rz are radii. ax,ay,az are Euler rotations in radians.
function Joint:egg(pigment, x, y, z, rx, ry, rz, ax, ay, az, detail)
	local cf = CFrame.Angles(ax or 0, ay or 0, az or 0)
	local path = {}
	for _, phi in { -1.48, -1.12, -0.59, 0, 0.59, 1.12, 1.48 } do
		local p = V(x, y, z) + cf.UpVector * (math.sin(phi) * ry)
		table.insert(path, { p.X, p.Y, p.Z, rx * math.cos(phi), rz * math.cos(phi) })
	end
	local s = self:loft(pigment, path, { axis = cf.RightVector, sides = 12, detail = detail, style = "egg" })
	s.frame = CFrame.new(x, y, z) * cf
	s.size = V(rx, ry, rz) * 2
	return s
end
function Joint:cut(pigment, rows, axis, detail)
	return self:loft(
		pigment,
		rows,
		{ axis = axis, style = "cut", sides = 6, linear = true, power = 0.8, detail = detail }
	)
end
function Joint:plate(pigment, rows, axis, detail)
	return self:loft(pigment, rows, { axis = axis, style = "plate", sides = 8, power = 0.53, detail = detail })
end
-- A swept line used for brows, seams, pipes, scale edges and conduits.
function Joint:line(pigment, r, points, detail)
	local rings = {}
	for _, p in points do
		local radius = p[4] or r
		table.insert(rings, { p[1], p[2], p[3], radius, radius })
	end
	return self:loft(pigment, rings, { sides = 6, detail = detail, style = "line" })
end
function Joint:disc(pigment, x, y, z, r, depth, normal, detail)
	local v = normal.Unit * (depth * 0.5)
	local a, b = V(x, y, z) - v, V(x, y, z) + v
	local s = self:loft(
		pigment,
		{ { a.X, a.Y, a.Z, r, r }, { b.X, b.Y, b.Z, r, r } },
		{ sides = 16, style = "disc", detail = detail, linear = true }
	)
	s.frame = CFrame.lookAt(
		V(x, y, z),
		b,
		if math.abs(normal.Unit.Y) < 0.94 then Vector3.yAxis else Vector3.zAxis
	) * CFrame.Angles(0, math.pi * 0.5, 0)
	s.size = V(depth, 2 * r, 2 * r)
	return s
end
function Draft.side(d)
	return if d < 0 then "L" else "R"
end
return Draft
