-- Per-course silhouettes; moving props share the race clock and are never physics bodies.
local Z = game:GetService("ReplicatedStorage").Z
local G = require(Z.Shared.Geometry)
local Track = require(Z.Shared.Track)
local Arch = require(Z.Shared.Architecture)
local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local M = Enum.Material
local gold, cream, ink, ember, slate = "FABB49", "F1D397", "222E4D", "F57532", "5B465B"
local Landmarks = {}

local function animate(scene, m, name, at, motion)
	local rig = G.rig(m, name, at)
	table.insert(scene.props, { model = rig, origin = at, motion = motion })
	return rig
end
local function mill(scene, m, f, n)
	G.post(m, f * C(0, -15, 0), 24, 153, "C29063", M.Brick)
	G.post(m, f * C(0, 57, 0), 28, 2.5, cream, M.Sandstone)
	G.post(m, f * C(0, 62, 0), 26, 9, "286B82", M.Metal)
	G.orb(m, f * C(0, 69, 0), V(29, 23, 29), "256074", M.Metal)
	local hub = f * C(0, 60, 16.2)
	local rotor = animate(scene, m, "Sails", hub, function(t)
		return A(0, 0, t * 0.49 + n)
	end)
	G.orb(rotor, hub, V(6, 6, 9), gold, M.Metal)
	for i = 1, 4 do
		local arm = hub * A(0, 0, i * math.pi * 0.5)
		G.box(rotor, arm * C(0, 18, 0), V(0.88, 36, 1.27), ink, M.Wood)
		G.box(rotor, arm * C(3.84, 22, 0) * A(0, 0.16, 0), V(7.1, 25, 0.36), "FFEDBE", M.Fabric)
		G.box(rotor, arm * C(3.84, 31, 0.25) * A(0, 0.16, 0), V(7.1, 2, 0.41), "CB5343")
		G.box(rotor, arm * C(3.84, 27, 0.25) * A(0, 0.16, 0), V(7.1, 1, 0.41), "CB5343")
	end
end
local function airship(scene, m, f, color, n)
	local hull = animate(scene, m, "Zeppelin", f, function(t)
		return C(math.sin(t * 0.13 + n) * 97, math.cos(t * 0.44 + n) * 6, 0)
			* A(0.07 * math.sin(t * 0.63), 0, 0.06 * math.sin(t * 0.73 + n))
	end)
	G.orb(hull, f, V(79, 34, 34), color, M.Fabric)
	G.orb(hull, f * C(0, 3.7, 0), V(76, 28, 32), cream, M.Fabric)
	G.orb(hull, f * C(0, 0, 0), V(39, 35, 35), gold, M.Metal)
	G.box(hull, f * C(0, -22, 0), V(36, 6, 12), ink, M.Wood)
	for _, s in { -1, 1 } do
		G.box(hull, f * C(0, -21, s * 6), V(28, 2.39, 0.39), "FFC859", M.Neon)
		G.wedge(hull, f * C(33, 7, 4 * s) * A(0, -1.57, -0.33 * s), V(4, 16, 23), color, M.Fabric)
		G.wedge(hull, f * C(32, 0, 13 * s) * A(0, -1.57, -1.12 * s), V(4, 17, 19), color, M.Fabric)
		for _, j in { -1, 1 } do
			G.rod(hull, f * V(j * 13, -21, s * 5), f * V(j * 17, -8, s * 14), 0.7, cream)
		end
	end
end
local function canal(scene, m, q)
	local origin = scene.origin
	for i, sign in { -1, 1 } do
		local f = C(origin) * C(sign * 254, 19, sign * 9)
		G.post(m, f * C(0, -20, 0), 139, 44, "865E56", M.Brick)
		G.post(m, f, 144, 6, cream, M.Sandstone)
		G.post(m, f * C(0, 3, 0), 135, 2, "55CBCA", M.Glass)
		mill(scene, m, f * A(0, -sign * 1.56, 0), i)
		if q > 1 then
			for j = 0, 4 do
				local edge = f * A(0, 1.256637 * j, 0) * C(0, 3.2, 52)
				Arch.cypress(m, edge, 2.61, j % 3 + 1)
				G.post(m, edge, 10, 2, "CDA06D", M.Sandstone)
			end
		end
	end
	local t = scene.track
	for i = 1, 22 do
		local d = t.length * (0.148 + i * 0.0107)
		local p = Track.at(t, d)
		for _, side in { -1, 1 } do
			local cf = Track.frame(t, d, side * (t.width + 9), 0)
			local loc = C(origin + cf.Position) * A(0, math.atan2(-p.dx, -p.dz), 0)
			G.box(m, loc * C(0, -2, 0), V(15, 2.53, 33), "C5A478", M.Brick)
			G.box(m, loc * C(0, -0.7, 0), V(12, 1.03, 33), "69D6DE", M.Glass)
			G.box(m, loc * C(6.41 * side, 0.36, 0), V(2.2, 3.46, 33), cream, M.Sandstone)
			if i % 5 == 0 and not Track.occupied(t, cf.Position, t.width + 7, true) then
				G.post(m, loc * C(0, -76, 0), 9, 149, "B79277", M.Brick)
				G.post(m, loc * C(0, 7, 0), 2.94, 15, cream, M.Sandstone)
				G.orb(m, loc * C(0, 15, 0), V(4, 4, 4), gold, M.Neon)
				G.box(m, loc * C(side * 7, -67, 0), V(4.21, 128, 8), "5DBECF", M.Glass).Transparency = 0.24
			end
		end
	end
	for _, pair in { { 0.072, -1 }, { 0.458, 1 }, { 0.808, 1 }, { 0.91, -1 } } do
		local post = Track.position(t, t.length * pair[1], pair[2] * 86, -19)
		if not Track.occupied(t, post, 64, false) then
			mill(scene, m, C(origin + post) * A(0, pair[1] * math.pi * 2, 0), pair[1] * 7)
		end
	end
end

local function volcano(scene, m, q)
	local at = C(scene.origin)
	local count = if q == 1 then 13 else 19
	local function p(i, level)
		local a = i % count * math.pi * 2 / count
		local radius = ({ 197, 132, 80, 57 })[level] * (1 + math.sin(i % count * 9.2) * 0.071)
		local y = ({ -29, 69, 151, 192 })[level] + math.cos(i % count * 3.62) * (if level == 4 then 4 else 14)
		return at * V(math.cos(a) * radius, y, math.sin(a) * radius)
	end
	for i = 1, count do
		for j = 1, 3 do
			local a, b, c, d = p(i, j), p(i, j + 1), p(i + 1, j), p(i + 1, j + 1)
			local col = if i % 3 == 0 then "68384B" else "563246"
			G.triangle(m, a, b, c, 1.7, col, M.Rock)
			G.triangle(m, b, c, d, 1.7, if i % 2 == 0 then "A1564C" else "79414A", M.Basalt)
			if i % 3 == 0 or j == 3 then
				G.rod(m, a, b, if i % 3 == 0 then 6 else 2.4, ember, M.Neon)
			end
		end
	end
	G.post(m, at * C(0, 187, 0), 117, 9, "FF8C3C", M.Neon)
	for j = 1, 10 do
		local f = at * A(0, j * 2.39996, 0) * C(0, 194, 9 + j * 2)
		local bomb = animate(scene, m, "Ejecta", f, function(t)
			local k = (t * (0.34 + j * 0.003) + j * 0.13) % 1
			return C(0, 4 * k * (1 - k) * (47 + j * 3) - k ^ 4 * 78, k * 60) * A(t * 2, 0, t * 3)
		end)
		G.box(bomb, f, V(5.62, 7.33, 6.7), if j % 2 == 0 then "FFB031" else "EF5542", M.Neon)
	end
end

local function foundry(scene, m, q)
	volcano(scene, m, q)
	local t = scene.track
	for j = 1, 12 do
		local d = (j - 0.45) / 12 * t.length
		if math.abs(Track.split(t, d)) > 0 or Track.surface(t, d) == "tunnel" then
			continue
		end
		local pos = Track.position(t, d, if j % 2 == 0 then 68 else -69, -8)
		if Track.occupied(t, pos, t.width + 28, false) then
			continue
		end
		local kiln = C(scene.origin + pos) * A(0, j * 2.47, 0)
		local high = 24 + j % 4 * 9
		G.post(m, kiln * C(0, -74, 0), 37, 157, slate, M.Basalt)
		G.post(m, kiln * C(0, high * 0.5, 0), 29, high, ink, M.Metal)
		for i = 0, 3 do
			G.post(m, kiln * C(0, high - i * 5, 0), 30, 1.31, if i == 1 then ember else "BD7350", M.Metal)
		end
		for i = -1, 1 do
			local pipe = kiln * C(i * 6, high, 0)
			G.post(m, pipe * C(0, 6, 0), 5, 16, "AC533E", M.Metal)
			G.post(m, pipe * C(0, 14, 0), 7, 3, ink, M.Metal)
			G.post(m, pipe * C(0, 15, 0), 5, 2.54, "FFA22D", M.Neon)
		end
		if q >= 2 then
			local belt = kiln * C(0, high * 0.64, 15)
			G.box(m, belt, V(17, 7, 1.91), "FF8F38", M.Neon)
			for i = -1, 1 do
				G.box(m, belt * C(i * 4, 0, 1.1), V(0.87, 7.8, 0.37), slate, M.Metal)
			end
		end
	end
end
local function crystal(m, base, w, h, shade, shine)
	G.box(m, base * C(0, h * 0.5, 0), V(w, h, w), shade, M.Glass)
	local apex = base * V(0, h + w * 1.26, 0)
	for i = 0, 3 do
		local edge = base * A(0, math.pi * 0.5 * i, 0)
		G.triangle(
			m,
			edge * V(-w / 2, h, w / 2),
			edge * V(w / 2, h, w / 2),
			apex,
			0.43,
			if i % 2 == 0 then shine else shade,
			M.Glass
		)
	end
	G.box(m, base * C(w * 0.48, h * 0.5, w * 0.48), V(0.078 * w, h, 0.078 * w), shine, M.Neon)
end
local function cavern(scene, m, q)
	local center = C(scene.origin)
	for i = 1, 9 do
		local f = center * A(0, i * 2.39996, 0) * C(0, -20, i * 6) * A(0.16 + i * 0.027, 0, 0.04 * i)
		crystal(m, f, 14 + i * 1.41, 64 + math.sin(i * 9) * 23, "7356AE", "E495FF")
	end
	local t = scene.track
	for k = 1, math.floor(t.length / (if q == 1 then 92 else 64)) do
		local s = k * (if q == 1 then 92 else 64)
		local sign = if k % 2 == 0 then 1 else -1
		if math.abs(Track.split(t, s)) > 0.03 then
			continue
		end
		local pos = Track.position(t, s, (t.width + 36) * sign, -52)
		if not Track.occupied(t, pos, t.width + 22, false) then
			local stone = C(scene.origin + pos) * A(0, k * 1.89, 0)
			G.box(
				m,
				stone * C(0, 18, 0) * A(0, 0, 0.09),
				V(34, 104, 29),
				if k % 3 == 1 then "2B3858" else "473E63",
				M.Basalt
			)
			local blue = k % 3 ~= 0
			crystal(
				m,
				stone * C(0, 53, 0) * A(0.17, 0, 0.27),
				10,
				25 + 7 * (k % 5),
				if blue then "42638E" else "8E5BA1",
				if blue then "70DFEC" else "F19CEE"
			)
		end
		if Track.surface(t, s) == "tunnel" then
			local roof = center * Track.frame(t, s, 0, 39)
			G.wedge(m, roof * A(0, 0, math.pi), V(79, 44, 93), "423455", M.Basalt)
			for _, d in { -1, 1 } do
				G.box(m, roof * C(d * 28, -33, 0) * A(0, 0, -d * 0.25), V(3.23, 22, 14), "64657C", M.Slate)
			end
		end
	end
	local winch = center * C(14, 114, 0)
	local chain = animate(scene, m, "SuspendedCore", winch, function(tm)
		return C(0, 6 * math.sin(tm * 0.83), 0) * A(0, tm * 0.32, 0)
	end)
	G.ring(chain, winch, 29, 2.3, 4, 18, "79ECFF", M.Neon)
	G.ring(chain, winch * A(0, math.pi * 0.5, 0), 24, 3.5, 4, 17, slate, M.Metal)
	G.box(chain, winch * A(0.67, 0.61, 0.79), V(19, 19, 19), "BB8EDD", M.Neon)
end
function Landmarks.build(scene, root, q)
	scene.props = {}
	local id = scene.track.config.style
	if id == "Prism" then
		cavern(scene, root, q)
	elseif id == "Crater" then
		foundry(scene, root, q)
	else
		if id == "Canopy" then
			canal(scene, root, q)
		end
		airship(scene, root, C(scene.origin) * C(162, 217, 257), "CC493C", 0.47)
		if q >= 2 then
			airship(scene, root, C(scene.origin) * C(-221, 174, -232), "3EA7B9", 1.9)
		end
	end
end
function Landmarks.step(scene, time)
	if scene.prevPropTime and math.abs(scene.prevPropTime - time) < 0.064 then
		return
	end
	scene.prevPropTime = time
	for _, v in scene.props do
		v.model:PivotTo(v.origin * v.motion(time))
	end
end
return Landmarks
