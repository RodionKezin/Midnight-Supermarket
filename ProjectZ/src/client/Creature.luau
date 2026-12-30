-- Local bone pivots are shared by the garage turntable, trail companions and race bodies.
local Z = game:GetService("ReplicatedStorage").Z
local Bestiary = require(Z.Config.Bestiary).byId
local G = require(Z.Shared.Geometry)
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
	if b.shape == "dragon" then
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
	if b.shape == "dragon" then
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
function Creature.create(parent, id, frame, scale, role, detail, skin)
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
			if b.shape == "dragon" then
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
				if b.shape == "wolf" then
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
function Creature.pose(actor, cf, time, state, speed, close)
	local z = actor.role == "Z"
	local seated = actor.role == "Driver"
	local run = if state == "Run" then 1 elseif state == "Walk" then 0.55 else 0
	local quick = actor.b.shape == "lynx"
	local beat = time * (if quick then 3.6 else 2.9)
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
	local base = cf
		* C(0, dy * actor.scale, 0)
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
		elseif joint.kind == "leg" then
			rot = A(
				if soar then -0.54 elseif glide then 0.23 * s else 0.87 * phase,
				0,
				if glide then -0.36 * s else 0
			)
		elseif joint.kind == "wing" then
			rot = A(0.1, math.sin(beat * 1.91) * s * (if soar then 0.54 else 0.15), s * math.cos(beat) * 0.12)
		else
			rot = A(0.13 * math.sin(beat), 0.38 * math.sin(beat * 1.18), 0)
		end
		joint.model:PivotTo(base * joint.offset * rot)
	end
end
return Creature
