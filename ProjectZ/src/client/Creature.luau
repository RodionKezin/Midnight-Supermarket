-- Local bone pivots are shared by the garage turntable, trail companions and race bodies.
local Z = game:GetService("ReplicatedStorage").Z
local Bestiary = require(Z.Config.Bestiary).byId
local G = require(Z.Shared.Geometry)
local Rig = require(script.Parent.Art.Rig)
local Motion = require(script.Parent.Art.Motion)
local Creature = {}
local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local M = Enum.Material
local dark = "182039"
local ivory = "FFEDC6"
local alloy = "E5DAC1"
local function sculpt(model, cf, scale)
	local function part(shape, x, y, z, w, h, d, col, rot, mat)
		return G[shape](
			model,
			cf * C(x * scale, y * scale, z * scale) * (rot or C()),
			V(w, h, d) * scale,
			col,
			mat
		)
	end
	local function span(a, b, r, col, mat)
		return G.rod(model, cf * (a * scale), cf * (b * scale), r * scale, col, mat)
	end
	return part, span
end
local heads = {}
function heads.dragon(p, rod, b, s, detail)
	if s < 0 then
		p("orb", 0, -0.19, -0.86, 1.52, 0.82, 1.24, b.body)
		p("orb", 0, -0.47, -0.91, 1.3, 0.42, 1.06, b.belly)
	end
	p("wedge", s * 0.72, 0.75, 0.18, 0.54, 1.3, 0.7, b.light, A(0.38, 0, -s * 0.29), M.Metal)
	p("wedge", s * 1.05, 0.17, 0.15, 0.43, 0.71, 1.11, b.crest, A(0.36, 0, -s * 0.97))
	p("wedge", s * 0.68, 0.49, 0.93, 0.37, 0.55, 1.13, b.shade, A(0.28, s * 0.22, 0))
	if detail then
		p("orb", s * 0.31, -0.09, -1.433, 0.145, 0.092, 0.083, b.shade)
		p("wedge", s * 0.48, -0.54, -1.28, 0.145, 0.26, 0.19, ivory, A(math.pi, 0, 0))
		rod(V(s * 0.71, 0.52, 0.2), V(s * 0.93, 1.22, 0.55), 0.25, b.crest)
	end
end
function heads.wolf(p, _, b, s, detail)
	p("wedge", s * 0.78, 0.91, 0.12, 0.84, 1.32, 0.63, b.shade, A(0.14, 0, -s * 0.23))
	p("wedge", s * 0.78, 0.91, -0.106, 0.54, 0.99, 0.37, b.crest, A(0.14, 0, -s * 0.23))
	p("wedge", s * 1.01, -0.08, 0.01, 0.72, 1.24, 1.34, b.belly, A(-0.15, 0.23 * s, -s * 1.21))
	p("wedge", s * 0.92, -0.27, 0.22, 0.49, 1.15, 1.28, b.crest, A(-0.38, 0.13 * s, -s * 1.46))
	if detail then
		p("wedge", s * 0.63, 0.34, 0.79, 0.54, 0.8, 1.1, b.light, A(0.14, 0, -s * 0.67), M.Glass)
	end
	if s < 0 then
		p("orb", 0, -0.26, -0.98, 1.14, 0.78, 1.36, b.belly)
		p("orb", 0, -0.11, -1.62, 0.59, 0.34, 0.24, dark)
		p("orb", 0, -0.56, -0.98, 0.95, 0.24, 1.09, b.crest)
		p("wedge", 0, 0.42, -0.81, 0.33, 0.77, 0.28, b.light, A(0.14, 0, math.pi), M.Glass)
	end
end
function heads.lynx(p, _, b, s, detail)
	p("wedge", s * 0.88, 0.97, 0.13, 0.88, 1.65, 0.55, b.shade, A(0.18, 0, -s * 0.39))
	p("wedge", s * 0.91, 1, -0.07, 0.55, 1.16, 0.45, b.crest, A(0.18, 0, -s * 0.39))
	p("wedge", s * 1.29, 1.55, 0.24, 0.27, 0.86, 0.44, b.light, A(0.02, 0, -s * 0.24), M.Neon)
	p("orb", s * 0.27, -0.35, -0.92, 0.74, 0.62, 0.59, b.belly)
	p("wedge", s * 1.09, -0.14, 0.25, 0.61, 0.49, 1.36, b.shade, A(0.25, -s * 0.25, s * 0.48))
	p("box", s * 0.22, 0.6, -0.79, 0.215, 0.94, 0.21, b.shade, A(-0.19, 0, s * -0.58))
	if detail then
		p("orb", s * 0.84, -0.28, -0.68, 0.26, 0.23, 0.16, b.light)
	end
	if s < 0 then
		p("orb", 0, -0.19, -1.22, 0.32, 0.18, 0.13, dark)
	end
end
function heads.newt(p, rod, b, s, detail)
	-- Three translucent fronds over each gill, with tiny countershaded tips.
	for j = -1, 1 do
		local tip = V((1.91 - 0.12 * math.abs(j)) * s, 0.34 + j * 0.93, 0.18 + math.abs(j) * 0.09)
		local origin = V(0.93 * s, 0.12 + j * 0.33, 0.08)
		rod(origin, tip, 0.18, b.shade)
		p(
			"orb",
			(1.54 - 0.11 * math.abs(j)) * s,
			0.29 + j * 0.75,
			0.23,
			1.17,
			0.41,
			0.38,
			b.crest,
			A(0, 0, s * (0.15 + 0.68 * j))
		)
		if detail then
			for i = 1, 2 do
				p(
					"orb",
					s * (1.35 + i * 0.23),
					0.44 + j * 0.74,
					0.25,
					0.18,
					0.46,
					0.25,
					b.crest,
					A(0.2, 0, -s * 0.39)
				)
			end
			p("orb", tip.X, tip.Y, tip.Z, 0.22, 0.25, 0.26, b.light, nil, M.Neon)
		end
	end
	p("orb", 0.72 * s, -0.25, -0.69, 0.34, 0.17, 0.23, b.crest)
	rod(V(0, -0.31, -0.96), V(0.27 * s, -0.23, -0.96), 0.077, dark)
	if detail then
		p("orb", s * 0.28, 0.71, -0.69, 0.24, 0.29, 0.19, b.belly)
	end
end
function heads.beetle(p, rod, b, s, detail)
	p("orb", s * 0.19, 0.66, 0.11, 2.06, 1.16, 1.98, b.shade, nil, M.Metal)
	p("box", s * 0.87, -0.31, -0.58, 0.53, 0.53, 0.82, b.crest, A(0, s * 0.45, s * 0.16), M.Metal)
	p("wedge", s * 0.58, -0.55, -1.07, 0.39, 0.84, 0.72, b.light, A(0.33, s * 0.31, -s * 2.68), M.Metal)
	rod(V(s * 0.66, 0.67, 0.19), V(s * 1.34, 1.36, 0.51), 0.13, b.crest, M.Metal)
	p("orb", s * 1.34, 1.36, 0.51, 0.45, 0.42, 0.47, b.light, nil, M.Metal)
	if s == 1 then
		p("wedge", 0, 1.32, -0.78, 0.41, 1.83, 1.16, b.crest, A(-0.39, 0, 0), M.Metal)
		p("wedge", 0, 1.18, -0.95, 0.21, 1.67, 1.13, b.light, A(-0.33, 0, 0), M.Metal)
		p("orb", 0, -0.35, -0.9, 0.87, 0.64, 0.42, dark)
	end
	if detail then
		for j = -1, 1 do
			p("box", 0.27 * s, -0.36 + j * 0.133, -1.12, 0.23, 0.063, 0.069, alloy)
		end
	end
end
function heads.falcon(p, _, b, s, detail)
	for j = 0, 2 do
		p(
			"wedge",
			s * (0.91 + j * 0.082),
			0.33 - j * 0.34,
			0.065,
			0.73 - 0.08 * j,
			1.09,
			1.52 - j * 0.17,
			if j == 0 then b.shade else b.belly,
			A(0.33, 0.21 * s, (-2.62 + 0.11 * j) * s)
		)
		p(
			"wedge",
			s * 0.44,
			0.86 + j * 0.16,
			0.49 + j * 0.26,
			0.42,
			0.62,
			1.77,
			if j == 2 then b.light else b.crest,
			A(-0.46, -s * 0.44, s * 0.24)
		)
	end
	if s == 1 then
		p("wedge", 0, -0.19, -1.21, 0.84, 0.72, 1.04, b.crest, A(-0.43, 0, 0))
		p("wedge", 0, -0.48, -1.16, 0.65, 0.43, 0.82, "B55D3D", A(-0.09, 0, math.pi))
		p("orb", 0, -0.092, -1.13, 0.79, 0.52, 0.92, b.crest)
	end
	if detail then
		p("orb", 0.19 * s, 0.034, -1.48, 0.1, 0.11, 0.13, b.shade)
	end
end
local function face(p, rod, b, z, detail)
	p("orb", 0, 0.08, 0, 2.35, 1.96, 1.99, b.body)
	p("orb", 0, -0.41, 0.03, 2.03, 1.27, 1.71, b.belly)
	for _, s in { -1, 1 } do
		heads[b.shape](p, rod, b, s, detail)
		local f = A(0.03, -s * 0.39, s * 0.14)
		p("orb", s * 0.625, 0.127, -0.759, 0.644, 0.697, 0.325, dark, f)
		p("orb", s * 0.597, 0.13, -0.857, 0.445, 0.53, 0.249, b.eye, f)
		p("orb", s * 0.58, 0.12, -0.954, 0.272, 0.414, 0.146, dark, f)
		p("orb", s * 0.52, 0.224, -1.006, 0.128, 0.142, 0.082, "FFFFFF", nil, M.Neon)
		p(
			"orb",
			s * 0.604,
			0.455,
			-0.84,
			0.86,
			0.19,
			0.236,
			b.shade,
			A(0.09, -s * 0.35, s * (if z then 0.43 else 0.26))
		)
		if z then
			p("wedge", s * 0.97, 0.18, 0.17, 0.51, 1.18, 1.9, alloy, A(0.24, s * 0.11, -s * 0.35), M.Metal)
			p("box", s * 0.86, -0.44, -0.23, 0.21, 0.71, 0.98, b.shade, A(0.36, s * 0.23, -s * 0.35), M.Metal)
		end
	end
	if b.shape == "dragon" then
		p("wedge", 0, 0.97, 0.04, 0.33, 0.66, 1.41, b.crest, A(0.3, 0, 0))
	end
	if z then
		p("wedge", 0, 0.75, -0.37, 0.62, 0.69, 1.61, b.shade, A(0.32, 0, 0), M.Metal)
		p("box", 0, 0.676, -1, 0.35, 0.35, 0.22, b.light, A(0, 0, 0.785), M.Neon)
	end
end
local function tail(p, b, z)
	if b.shape == "newt" then
		p("orb", 0, 0.14, 1.11, 0.83, 0.91, 2.88, b.body, A(-0.28, 0, 0))
		p("orb", 0, 0.37, 1.44, 0.31, 1.44, 2.94, b.crest, A(-0.31, 0, 0), M.Glass)
		p("orb", 0, 0.76, 2.62, 0.41, 0.58, 1.06, b.light, A(-0.44, 0, 0))
	elseif b.shape == "beetle" then
		p("orb", 0, 0.59, 0.71, 1.76, 2.48, 1.49, b.shade, A(0.11, 0, 0), M.Metal)
		for s = -1, 1 do
			p("box", 0, 0.59 + s * 0.52, 1.37, 1.16, 0.16, 0.21, b.crest, A(s * 0.4, 0, 0), M.Metal)
		end
	elseif b.shape == "falcon" then
		for j = -1, 1 do
			p(
				"wedge",
				j * 0.42,
				-0.24,
				1.05,
				0.64,
				0.32,
				2.61 - math.abs(j) * 0.55,
				if j == 0 then b.shade else b.crest,
				A(0.22, j * 0.24, 0)
			)
		end
	elseif b.shape == "dragon" then
		p("orb", 0, 0.22, 0.86, 0.75, 0.71, 2.66, b.body, A(-0.24, 0, 0))
		p("wedge", 0, 0.8, 1.24, 0.32, 0.92, 1.58, b.shade, A(0.15, 0, 0))
		p("orb", 0, 0.9, 2.15, 0.66, 1.56, 0.77, b.crest, A(0.52, 0, 0.15))
		p("wedge", 0, 1.36, 2.38, 0.4, 1.5, 0.56, b.light, A(0.21, 0, -0.22), M.Neon)
	elseif b.shape == "wolf" then
		for _, s in { -1, 0, 1 } do
			p("orb", s * 0.34, 0.37, 0.91, 0.86, 1.19, 2.79, b.crest, A(-0.27, s * 0.27, 0))
			p("wedge", s * 0.68, 1.03, 1.84, 0.76, 1.35, 1.62, b.belly, A(0.43, s * 0.27, 0))
		end
	else
		for i = 1, 3 do
			p(
				"box",
				0,
				0.34 * i,
				0.83 * i,
				(if z then 0.56 else 0.34),
				0.28,
				1.48,
				if i == 2 then b.shade else b.crest,
				A(if i == 2 then 0.38 else -0.66, 0, 0)
			)
		end
		p("box", 0, 1.39, 2.98, 0.22, 0.53, 0.75, b.light, A(-0.61, 0, 0), M.Neon)
	end
end
local function wing(p, b, s, z)
	local size = if z then 1.5 else 0.92
	if b.shape == "newt" then
		for j = 0, 2 do
			p(
				"orb",
				s * (0.68 + j * 0.18) * size,
				0.48 - j * 0.29,
				(1.14 + j * 0.13) * size,
				0.46 * size,
				0.63,
				2.75 * size,
				if j == 1 then b.crest else b.body,
				A(-0.54 + j * 0.25, s * 0.52, 0),
				M.Glass
			)
		end
		p("orb", s * 0.54, 0.35, 0.62, 0.72, 0.72, 0.72, b.light, nil, M.Neon)
	elseif b.shape == "beetle" then
		local r = if z then 1.18 else 0.72
		p(
			"orb",
			s * 0.68 * r,
			0.12,
			0.71,
			2.27 * r,
			3.09 * r,
			1.48 * r,
			b.shade,
			A(0.38, s * 0.41, -s * 0.35),
			M.Metal
		)
		p(
			"orb",
			s * 0.85 * r,
			0.28,
			1.07,
			2.16 * r,
			2.94 * r,
			1.43 * r,
			b.body,
			A(0.38, s * 0.41, -s * 0.36),
			M.Metal
		)
		p(
			"orb",
			s * 1.51 * r,
			0.34,
			0.72,
			0.38 * r,
			2.63 * r,
			0.37 * r,
			b.crest,
			A(0.38, s * 0.41, -s * 0.36),
			M.Metal
		)
		for j = -1, 1 do
			p(
				"box",
				s * (0.77 + j * 0.19) * r,
				j * 0.56 * r,
				1.91 * r,
				0.41,
				0.41,
				0.14,
				b.light,
				A(0.24, s * 0.4, 0.82),
				M.Metal
			)
		end
	elseif b.shape == "falcon" then
		local span = if z then 1 else 0.49
		p(
			"orb",
			s * 1.56 * span,
			0.72 * span,
			0.48,
			4.18 * span,
			0.92 * span,
			1.03 * span,
			b.shade,
			A(0, -s * 0.21, s * 0.42),
			M.Metal
		)
		for j = 0, 5 do
			local col = if j == 0 then b.crest elseif j < 4 then b.belly else b.body
			p(
				"wedge",
				s * (3.68 - 0.46 * j) * span,
				(1.42 - 0.42 * j) * span,
				(1.42 - 0.13 * j) * span,
				1.29 * span,
				1.06 * span,
				(3.21 - j * 0.16) * span,
				col,
				A(0.48 - j * 0.15, 0.44 * s, s * (0.57 - j * 0.09)),
				M.SmoothPlastic
			)
		end
	elseif b.shape == "dragon" then
		for i = 0, 2 do
			p(
				"wedge",
				s * (1.03 - i * 0.19) * size,
				(0.58 - i * 0.31) * size,
				0.61 + i * 0.35,
				0.34,
				(2.78 - i * 0.4) * size,
				1.77,
				if i == 0 then b.crest else b.shade,
				A(0.2, 0, -s * (1.03 + i * 0.18))
			)
		end
		p("wedge", s * 1.7 * size, 0.9 * size, 0.83, 0.18, 1.12 * size, 1.08, b.light, A(0.12, 0, -s * 0.9))
	elseif b.shape == "wolf" then
		for i = 1, 3 do
			p(
				"wedge",
				s * i * 0.36,
				0.24,
				1.14 - i * 0.25,
				0.46,
				size * (1.42 + i * 0.28),
				1.07,
				if i % 2 == 1 then b.crest else b.light,
				A(0.63, 0, -s * (0.24 + i * 0.14)),
				M.Glass
			)
		end
	else
		for n = 1, 2 do
			p(
				"wedge",
				s * n * 0.6 * size,
				1.02 * size,
				n * 0.35,
				0.39,
				size * (2.5 - n * 0.37),
				1.29,
				if n == 1 then b.shade else b.crest,
				A(0.25, 0, -s * n * 0.45),
				M.Metal
			)
			p(
				"box",
				s * n * 0.63 * size,
				1.18 * size,
				n * 0.38,
				0.43,
				size * 1.49,
				0.19,
				b.light,
				A(0.27, 0, -s * n * 0.45),
				M.Neon
			)
		end
	end
end
function Creature.create(parent, id, frame, scale, role, detail, skin, quality)
	if Rig.supported(id) then
		return Rig.create(
			parent,
			{ beast = id },
			frame,
			if role == "Z" then 4 else 0,
			detail and quality ~= 1,
			{ skin = skin },
			role,
			scale,
			quality
		)
	end
	local b = Bestiary[id]
	if skin then
		b = table.clone(b)
		b.body = skin
	end
	local z = role == "Z"
	local driver = role == "Driver"
	local model = G.rig(parent, id .. "_" .. role, frame)
	local actor = { model = model, b = b, role = role, scale = scale, bones = {} }
	local function bone(name, x, y, depth, kind, s)
		local offset = C(V(x, y, depth) * scale)
		local node = G.rig(model, name, frame * offset)
		table.insert(actor.bones, { model = node, offset = offset, kind = kind, side = s or 1 })
		return sculpt(node, frame * offset, scale)
	end
	local p = sculpt(model, frame, scale)
	local chest = if z then 3.24 elseif driver then 0.38 else 1.3
	if z then
		p("orb", 0, 2.91, 0, 1.7, 2.47, 1.51, b.shade, nil, M.Metal)
		p("orb", 0, 3.65, 0, 2.63, 1.78, 1.83, b.body, nil, M.Metal)
		p("orb", 0, 2.34, 0.05, 1.59, 0.77, 1.31, alloy, nil, M.Metal)
		for _, d in { -1, 1 } do
			p("wedge", d * 0.52, 3.45, -0.68, 0.74, 1.68, 0.74, alloy, A(0.21, 0, -d * 0.53), M.Metal)
			p("wedge", d * 0.7, 2.45, 0.13, 0.68, 1.35, 1.33, b.body, A(0.25, 0, -d * 2.66), M.Metal)
		end
		p("box", 0, 3.51, -0.94, 0.71, 0.71, 0.29, b.light, A(0, 0, 0.78), M.Neon)
		p("orb", 0, 3.43, 0.82, 1.45, 1.46, 0.85, b.shade, nil, M.Metal)
		p("orb", 0, 3.43, 1.22, 0.92, 0.89, 0.37, b.light, nil, M.Neon)
	else
		p("orb", 0, chest, 0.14, 1.78, 1.86, 1.8, b.body)
		p("orb", 0, chest, -0.38, 1.38, 1.64, 0.99, b.belly)
		p("orb", 0, chest + 0.61, -0.04, 2.11, 0.54, 1.9, b.shade)
		p("box", 0, chest + 0.5, -0.99, 0.33, 0.33, 0.15, b.light, A(0, 0, 0.78), M.Metal)
	end
	local head, rod = bone("Mask", 0, chest + (if z then 1.69 else 1.33), -0.34, "head")
	face(head, rod, b, z, detail)
	for _, s in { -1, 1 } do
		local arm = bone("Hand", s * (if z then 1.39 else 0.84), chest + 0.28, -0.04, "arm", s)
		if z then
			arm("orb", s * 0.08, 0.14, 0, 1.49, 1.2, 1.68, b.body, nil, M.Metal)
			arm("wedge", s * 0.38, 0.43, 0.24, 0.54, 1.49, 1.31, b.crest, A(0.25, 0, -s * 0.48), M.Metal)
			arm("orb", 0, -0.71, 0, 0.72, 1.59, 0.85, b.shade)
			arm("orb", s * 0.08, -1.29, -0.25, 1.08, 1.49, 1.39, alloy, A(0.37, 0, 0), M.Metal)
			arm("orb", s * 0.12, -1.78, -0.53, 0.94, 0.98, 0.97, b.shade)
			arm("wedge", s * 0.52, -1.11, 0.13, 0.31, 1.27, 1.25, b.light, A(0.49, 0, -s * 0.53), M.Glass)
			if b.shape == "newt" then
				arm("orb", s * 0.24, -1.31, -0.41, 1.53, 1.49, 1.79, b.body, nil, M.Glass)
				for i = -1, 1 do
					arm("orb", s * 0.74, -1.2 + i * 0.33, 0.32, 0.3, 0.24, 1.7, b.crest, A(0.51 - i * 0.22, 0, 0))
				end
				arm("orb", s * 0.87, -1.31, -0.53, 0.34, 0.77, 0.8, b.light, nil, M.Neon)
			elseif b.shape == "beetle" then
				arm("box", s * 0.18, -1.44, -0.2, 1.62, 1.54, 1.98, b.shade, A(0.21, 0, 0), M.DiamondPlate)
				for j = 0, 2 do
					arm(
						"box",
						s * 0.17,
						-1.01 - j * 0.46,
						-0.52,
						1.69,
						0.31,
						1.61,
						b.crest,
						A(0.21, 0, 0),
						M.Metal
					)
				end
				arm("round", s * 1.04, -1.38, -0.25, 0.37, 0.99, 0.99, b.light, nil, M.Neon)
			elseif b.shape == "falcon" then
				arm("wedge", s * 0.51, -1.25, 0.34, 0.59, 1.11, 3.62, b.shade, A(0.29, 0, -s * 0.41), M.Metal)
				for j = -1, 1 do
					arm(
						"wedge",
						s * 0.23 + 0.28 * j,
						-2.24,
						-0.95,
						0.31,
						0.83,
						1.06,
						b.crest,
						A(-0.48, 0, math.pi)
					)
				end
			elseif b.shape == "dragon" then
				for j = -1, 1 do
					arm(
						"wedge",
						s * (0.11 + 0.23 * j),
						-2.21,
						-0.79,
						0.19,
						0.82,
						0.52,
						b.crest,
						A(2.53, 0, 0.09 * j),
						M.Metal
					)
				end
				arm("wedge", s * 0.41, -0.68, 0.39, 0.34, 1.81, 1.33, b.crest, A(0.42, 0, -0.6 * s))
			elseif b.shape == "wolf" then
				arm("orb", s * 0.54, -1.04, -0.48, 0.73, 2.36, 1.89, b.crest, A(0.56, 0.12 * s, 0), M.Metal)
				for i = -1, 1 do
					arm(
						"wedge",
						s * 0.88,
						-1 + i * 0.19,
						-0.39 + i * 0.61,
						0.29,
						2.32 - 0.3 * math.abs(i),
						0.88,
						b.belly,
						A(0.34, 0, -s * 0.32),
						M.Glass
					)
				end
			elseif b.shape == "lynx" then
				arm("round", s * 0.55, -1.28, -0.4, 0.94, 1.9, 1.9, b.shade, nil, M.Metal)
				arm("round", s * 1.02, -1.28, -0.4, 0.17, 1.52, 1.52, b.light, nil, M.Neon)
				arm("round", s * 1.14, -1.28, -0.4, 0.21, 1.04, 1.04, b.crest, nil, M.Metal)
			end
		else
			arm("orb", 0, -0.32, -0.17, 0.71, 1.14, 0.65, b.shade, A(0.52, 0, s * 0.21))
			arm("orb", s * 0.12, -0.62, -0.53, 0.74, 0.68, 0.78, b.body)
		end
		if not driver then
			local leg = bone("Paw", s * (if z then 0.57 else 0.46), if z then 2.32 else 0.9, 0.1, "leg", s)
			if z then
				leg("orb", 0, -0.58, -0.1, 0.83, 1.52, 0.98, b.shade)
				leg("orb", 0, -1.47, 0.09, 1.03, 1.45, 1.31, b.body, A(-0.18, 0, 0), M.Metal)
				leg("wedge", 0, -1.42, -0.49, 0.76, 1.24, 0.68, alloy, A(-0.11, 0, 0), M.Metal)
				leg("orb", 0, -2, -0.39, 1.13, 0.77, 1.87, b.shade)
				leg("box", 0, -2.23, -0.26, 0.89, 0.17, 2.26, b.light, nil, M.Neon)
				if b.shape == "newt" then
					leg("orb", s * 0.06, -2.28, 0, 1.46, 0.41, 5.55, b.crest, nil, M.Metal)
					leg("wedge", s * 0.06, -2.24, -2.38, 0.93, 0.51, 1.13, b.light, A(0.3, math.pi, 0), M.Glass)
				elseif b.shape == "beetle" then
					leg("round", s * 0.26, -1.63, 0, 1.38, 1.82, 1.82, dark, nil, M.Metal)
					leg("round", s * 0.94, -1.63, 0, 0.26, 1.43, 1.43, b.crest, nil, M.Metal)
					leg("round", s * 1.1, -1.63, 0, 0.19, 0.85, 0.85, b.light, nil, M.Neon)
				elseif b.shape == "falcon" then
					for j = -1, 1 do
						leg("wedge", j * 0.31, -2.13, -1.39, 0.29, 0.49, 1.65, b.crest, A(-0.51, 0, math.pi))
					end
				elseif b.shape == "wolf" then
					leg("box", s * 0.09, -2.33, 0.08, 0.36, 0.25, 3.6, b.light, nil, M.Neon)
					leg("wedge", s * 0.09, -2.05, -1.52, 0.41, 0.91, 1.03, b.crest, A(0, math.pi, 0))
				elseif b.shape == "lynx" then
					leg("wedge", s * 0.51, -1.12, 0.41, 0.29, 1.53, 1.69, b.crest, A(0.54, 0, -s * 0.28), M.Metal)
				elseif b.shape == "dragon" then
					for j = -1, 1 do
						leg("wedge", j * 0.29, -2.07, -1.19, 0.28, 0.36, 0.93, ivory)
					end
				end
			else
				leg("orb", 0, -0.16, 0, 0.89, 0.94, 1.06, b.body)
				leg("orb", 0, -0.57, -0.28, 0.91, 0.72, 1.36, b.shade)
				if detail then
					for n = -1, 1 do
						leg("orb", n * 0.22, -0.59, -0.9, 0.2, 0.21, 0.32, ivory)
					end
				end
			end
		end
		if z or b.shape == "dragon" or (not driver and detail) then
			local fin = bone("Mantle", s * (if z then 0.76 else 0.53), chest + 0.47, 0.49, "wing", s)
			wing(fin, b, s, z)
		end
	end
	if not driver then
		tail(bone("Plume", 0, chest - 0.49, 0.56, "tail"), b, z)
	end
	return actor
end
function Creature.pose(actor, cf, time, state, speed, close, awakening)
	if actor.byName then
		Motion.play(actor, cf, time, state, speed, close, nil, awakening)
		return
	end
	local z = actor.role == "Z"
	local seated = actor.role == "Driver"
	local run = if state == "Run" then 1 elseif state == "Walk" then 0.55 else 0
	local quick = actor.b.shape == "lynx"
	local water = actor.b.motion == "surf"
	local shell = actor.b.motion == "roll"
	local sky = actor.b.motion == "sail"
	local surf, roll, sail = z and water, z and shell, z and sky
	local beat = time
		* (if quick then 3.6 elseif water then 2.21 elseif shell then 2.02 elseif sky then 3.41 else 2.9)
	local stride = time * (if run > 0.6 then 13 else 8)
	local dy = math.sin(beat) * 0.046 + math.abs(math.sin(stride)) * 0.16 * run
	if state == "Rest" then
		dy -= 0.44
	elseif state == "Joy" then
		dy += math.abs(math.sin(time * 7)) * 0.83
	elseif state == "Surprise" then
		dy += 0.37
	elseif state == "Greet" then
		dy += 0.12
	end
	local soar = z and actor.b.motion == "soar" and speed > 25
	local glide = z and actor.b.motion == "skate" and speed > 18
	if z then
		dy += 0.38 + math.sin(beat) * 0.18
	end
	if sail and speed > 20 then
		dy += 0.46 + 0.24 * math.sin(beat * 1.4)
	end
	local t = if z then math.clamp(awakening or 0, 0, 1) else 0
	local curl = t * t
	local stretch = math.sin(t * math.pi)
	local base = cf
		* C(0, (dy - curl * 0.69) * actor.scale, 0)
		* A(-curl * 0.52, stretch * 0.16, 0)
		* A(
			if sail then -0.25 elseif roll then -0.16 else 0,
			if surf then 0.42 else 0,
			if surf then 0.21 * math.sin(beat) else 0
		)
		* A(if soar then -0.46 elseif z then -0.1 elseif state == "Rest" then -0.16 else 0, 0, 0)
	actor.model:PivotTo(base)
	if not close then
		return
	end
	for _, joint in actor.bones do
		local s = joint.side
		local phase = math.sin(stride) * s * run
		local rot
		if joint.kind == "head" then
			rot = A(
				if state == "Rest"
					then -0.42
					elseif state == "Surprise" then 0.19
					else 0.048 * math.sin(beat + 0.61),
				0.19 * math.sin(beat * 0.49),
				if state == "Greet" then 0.31 else 0.032 * math.cos(beat)
			)
		elseif joint.kind == "arm" and (surf or roll or sail) then
			rot = A(
				if roll then 1.1 else -0.45,
				0,
				s * (if sail then 1.29 elseif surf then 1.08 + 0.24 * math.sin(beat) else 0.16)
			)
		elseif joint.kind == "arm" then
			rot = A(
				if seated
					then 0.83
					elseif soar then -1.06
					elseif z and quick then -0.94 * phase + 0.58
					elseif glide then 0.64
					else -0.72 * phase,
				0,
				s
					* (
						if state == "Joy"
							then 2.43
							elseif state == "Greet" and s > 0 then 2.12 + 0.38 * math.sin(time * 12)
							elseif glide then 1.06
							else 0.18
					)
			)
		elseif joint.kind == "leg" and (surf or roll or sail) then
			rot = A(if roll then 0.16 elseif sail then -0.38 else -0.11 * s, if surf then -0.42 else 0, -s * 0.17)
		elseif joint.kind == "leg" then
			rot = A(
				if soar then -0.54 elseif glide then 0.23 * s else 0.87 * phase,
				0,
				if glide then -0.36 * s else 0
			)
		elseif joint.kind == "wing" and (water or shell or sky) then
			local stroke = if sky
				then 0.43 * math.sin(beat * 1.91)
				elseif shell then 0.075 * math.sin(beat)
				else 0.31 * math.sin(beat * 1.6)
			rot = A(if sky then 0.15 else 0, s * stroke, s * (if sky then 0.26 + stroke * 0.72 else -0.06))
		elseif joint.kind == "wing" then
			rot = A(0.1, math.sin(beat * 1.91) * s * (if soar then 0.54 else 0.15), s * math.cos(beat) * 0.12)
		else
			rot = A(0.13 * math.sin(beat), 0.38 * math.sin(beat * 1.18), 0)
		end
		if t > 0 then
			if joint.kind == "arm" then
				rot = rot:Lerp(
					A(0.9 * curl, -s * curl * 0.94, s * (1.84 * stretch + 0.49 * curl)),
					math.min(1, t * 3.2)
				)
			elseif joint.kind == "leg" then
				rot *= A(curl * 0.93, 0, -s * 0.31 * stretch)
			elseif joint.kind == "head" then
				rot *= A(-curl * 0.56 + stretch * 0.32, 0, 0)
			elseif joint.kind == "wing" then
				rot *= A(0, -s * 0.91 * curl, s * 0.54 * stretch)
			end
		end
		joint.model:PivotTo(base * joint.offset * rot)
	end
end
return Creature
