-- Capital stone, enamel copper roof, carved timber. Also used on the arena skyline.
local G = require(script.Parent.Geometry)
local Arch = {}
local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local M = Enum.Material
local wall, trim, roof, slate, gold, ink = "EACE9F", "FFF0C9", "2B7B86", "434F70", "F1B447", "253854"
function Arch.cypress(m, cf, s, variant)
	G.post(m, cf * C(0, s * 1.9, 0), 0.78 * s, s * 3.8, "74514A", M.Wood)
	local leaf = ({ "247969", "659548", "BE6536", "B35367" })[variant or 1]
	G.orb(m, cf * C(0, 5.21 * s, 0), V(3.2, 7.6, 3.3) * s, leaf, M.Grass)
	G.orb(
		m,
		cf * C(0.26 * s, 7.08 * s, 0.23 * s),
		V(2.54, 5.42, 2.52) * s,
		G.color(leaf):Lerp(G.color("FFE893"), 0.16),
		M.Grass
	)
end
function Arch.bell(m, cf, s, color, detail, solid)
	local function post(y, d, h, tint, mat, collide)
		return G.post(m, cf * C(0, y * s, 0), d * s, h * s, tint, mat, collide)
	end
	post(11, 11, 22, wall, M.Sandstone, solid)
	post(1, 13, 2, slate, M.Slate, solid)
	post(17.4, 11.9, 1.1, gold, M.Metal)
	post(22.2, 14.3, 1.7, trim, M.Sandstone)
	post(25, 10.4, 6.1, ink)
	post(28.1, 15, 0.87, gold, M.Metal)
	G.orb(m, cf * C(0, 28.51 * s, 0), V(14.1, 13, 14.1) * s, color or roof, M.Metal)
	if detail then
		for i = 1, 8 do
			local side = cf * A(0, i * math.pi * 0.25, 0)
			G.box(m, side * C(0, 25 * s, -5.43 * s), V(0.94, 6.51, 1) * s, trim, M.Sandstone)
			if i % 2 == 0 then
				G.box(m, side * C(0, 11 * s, -5.43 * s), V(1.6, 6.5, 0.37) * s, ink, M.Glass)
				G.orb(m, side * C(0, 14 * s, -5.45 * s), V(1.63, 2.37, 0.41) * s, ink)
			end
		end
	end
	post(35, 0.44, 7.8, gold, M.Metal)
	G.box(m, cf * C(0, 38 * s, 0) * A(0.61, 0.61, 0.61), V(1.73, 1.73, 1.73) * s, gold, M.Metal)
end
function Arch.house(m, cf, s, color, solid, detail)
	local facade = color or roof
	local function box(x, y, z, w, h, d, c, mat, collide)
		return G.box(m, cf * C(x * s, y * s, z * s), V(w, h, d) * s, c, mat, collide)
	end
	box(0, 7, 0, 22, 14, 14, wall, M.Sandstone, solid)
	box(0, 1, 0, 23, 2.1, 14.7, slate, M.Brick, solid)
	box(0, 13.8, 0, 23.3, 1.14, 15.1, trim, M.Sandstone)
	for _, d in { -1, 1 } do
		G.wedge(
			m,
			cf * C(0, 16.98 * s, 4 * d * s) * A(0, if d == 1 then math.pi else 0, 0),
			V(24.65, 6.14, 8) * s,
			facade,
			M.Slate
		)
		box(10.45 * d, 7, -7.1, 1.08, 14, 1, trim, M.Sandstone)
		box(6.7 * d, 7, -7.14, 3.66, 6, 0.4, ink, M.Glass)
		box(6.7 * d, 3.9, -7.35, 4.6, 0.81, 1.04, trim)
		if detail then
			box(6.7 * d, 7, -7.39, 0.33, 6, 0.25, gold)
			box(6.7 * d, 7, -7.42, 3.66, 0.27, 0.25, gold)
			G.orb(m, cf * C(d * 6.7 * s, 10 * s, -7.18 * s), V(3.6, 3, 0.35) * s, ink, M.Glass)
		end
	end
	box(0, 20, 0, 24.75, 0.5, 1, gold, M.Metal)
	box(0, 4, -7.46, 5, 8, 0.66, "704343", M.WoodPlanks)
	box(0, 8.5, -8, 7, 1.03, 2.41, trim)
end
function Arch.spire(m, cf, s, shade, cap)
	for i = 1, 4 do
		G.wedge(m, cf * A(0, i * math.pi / 2, 0) * C(0, 8 * s, -2.8 * s), V(11.52, 17, 5.73) * s, shade, M.Slate)
	end
	if cap then
		G.orb(m, cf * C(0, 15 * s, 0), V(3, 3.61, 3) * s, cap, M.Metal)
	end
end
function Arch.palace(m, cf, s, quality, solid)
	local group = G.group(m, "Sun Palace")
	G.post(group, cf * C(0, -1.8 * s, 0), 105 * s, 4 * s, wall, M.Sandstone, solid)
	G.post(group, cf * C(0, 12 * s, 0), 64 * s, 24 * s, trim, M.Sandstone, solid)
	G.post(group, cf * C(0, 22 * s, 0), 68 * s, 2.11 * s, gold, M.Metal)
	Arch.bell(group, cf * C(0, 23 * s, 0), s * 1.59, roof, quality > 1, solid)
	for i = 1, 8 do
		local side = cf * A(0, i * math.pi / 4, 0)
		Arch.bell(
			group,
			side * C(0, 0, -34 * s),
			s * (if i % 2 == 0 then 1.26 else 0.94),
			if i % 2 == 0 then "295585" else roof,
			quality > 2,
			solid
		)
		G.box(group, side * C(0, 14 * s, -31.5 * s), V(19, 2, 3) * s, gold, M.Metal)
	end
end
function Arch.stand(m, cf, s, quality, solid)
	local group = G.group(m, "Gallery")
	G.wedge(group, cf * C(0, 6 * s, 0), V(42, 12, 23) * s, slate, M.Concrete, solid)
	for row = 1, 4 do
		local banner = if row == 1 then "FBBB46" elseif row == 3 then "DB4936" else "2F6179"
		G.box(
			group,
			cf * C(0, (row * 2.67 + 0.63) * s, (row * 5.14 - 12) * s),
			V(42, 2.68, 5.14) * s,
			banner,
			M.Concrete,
			solid
		)
		if quality >= 2 then
			for n = 1, 6 do
				G.orb(
					group,
					cf * C((n - 3.5) * 6.44 * s, (row * 2.67 + 2.61) * s, (row * 5.14 - 12) * s),
					V(2.6, 2.31, 2.3) * s,
					({ "F1D289", "455398", "FFF0CC", "9E5341" })[(n * row) % 4 + 1]
				)
			end
		end
	end
	for _, d in { -1, 1 } do
		G.box(group, cf * C(d * 19 * s, 10 * s, 9 * s) * A(-0.15, 0, 0), V(1.1, 22, 1.36) * s, trim, M.Metal)
		G.rod(
			group,
			cf * V(d * 19 * s, 11 * s, 9 * s),
			cf * V(d * 19 * s, 22 * s, -10 * s),
			s * 0.65,
			gold,
			M.Metal
		)
	end
	G.box(group, cf * C(0, 20 * s, 1 * s) * A(-0.153, 0, 0), V(43.4, 1.45, 25.1) * s, trim, M.Metal)
	G.box(group, cf * C(0, 22 * s, -11 * s) * A(-0.153, 0, 0), V(43.5, 2.35, 0.82) * s, "C3493C", M.Metal)
end
function Arch.crown(m, cf, scale)
	local g = G.group(m, "Aureole")
	G.ring(g, cf, 13 * scale, 1.24 * scale, 1.72 * scale, 24, gold, M.Metal)
	G.ring(g, cf, 10.4 * scale, 0.45 * scale, 0.91 * scale, 18, trim, M.Neon)
	for i = 1, 8 do
		G.wedge(g, cf * A(0, 0, i * math.pi / 4) * C(0, 14.08 * scale, 0), V(4, 4.5, 1.75) * scale, gold, M.Metal)
	end
	G.box(g, cf * A(0.51, 0.36, 0.78), V(6, 6, 6) * scale, "4DB1A9", M.Glass)
end
return Arch
