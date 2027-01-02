-- Solid construction lives with the authority. Distant silhouettes and moving gondolas are client-side.
local Z = game:GetService("ReplicatedStorage").Z
local Atlas = require(Z.Config.Atlas)
local Arch = require(Z.Shared.Architecture)
local G = require(Z.Shared.Geometry)
local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local M = Enum.Material
local cream, iron, blue, brass = "FFE9BB", "22374A", "276676", "EEAE4A"
local slate, rock, rust = "514156", "433746", "AB5641"
local Streetworks = {}

local function lamp(m, f, hot)
	local trim = if hot then rust else blue
	G.post(m, f * C(0, 0.62, 0), 1.65, 1.24, trim, M.Metal)
	G.post(m, f * C(0, 4.6, 0), 0.46, 8.7, iron, M.Metal, true)
	G.post(m, f * C(0, 7.78, 0), 1.92, 0.38, brass, M.Metal)
	G.orb(m, f * C(0, 8.76, 0), V(1.44, 2.35, 1.44), if hot then "FF9F4A" else "FFEA99", M.Neon)
	G.post(m, f * C(0, 9.75, 0), 1.61, 0.41, trim, M.Metal)
	G.post(m, f * C(0, 10.16, 0), 0.51, 0.79, brass, M.Metal)
end
local function avenue(m, region, id)
	local delta = Atlas.sites[id].at - region.center
	local d = V(delta.X, 0, delta.Z)
	local hot = region == Atlas.regions.Frontier
	local start = if hot then 62 else 34
	local length = d.Magnitude - start - 12
	if length < 6 then
		return
	end
	local level = CFrame.lookAt(region.center, region.center + d) * C(0, 0, -start)
	local color = if hot then "B97651" else "AE7857"
	for _, side in { -1, 1 } do
		G.box(m, level * C(7.25 * side, 0.14, -length / 2), V(0.72, 0.29, length), color, M.Cobblestone)
		G.box(m, level * C(6.55 * side, 0.17, -length / 2), V(0.16, 0.06, length), cream, M.Pavement)
		if length > 16 and not (id == "Stadium" and side == 1) then
			lamp(m, level * C(9.45 * side, 0, -length * 0.64), hot)
		end
	end
	for i = 1, math.floor(length / 9) do
		G.box(m, level * C(0, 0.168, -i * 9), V(0.35, 0.05, 3.7), if hot then brass else cream, M.Pavement)
	end
end
local function parterre(m, f, color)
	G.post(m, f * C(0, 0.52, 0), 12, 1.05, "AF7955", M.Brick, true)
	G.post(m, f * C(0, 1.09, 0), 12.36, 0.31, cream, M.Sandstone)
	G.post(m, f * C(0, 1.21, 0), 11.54, 0.27, "60814D", M.Grass)
	Arch.cypress(m, f * C(0, 0.9, 0), 1.25, color)
	for i = 1, 6 do
		local a = f * A(0, i * math.pi / 3, 0) * C(0, 1.56, 3.85)
		G.orb(m, a, V(4.12, 2.2, 3.34), if i % 2 == 0 then "3A8969" else "65A265", M.Grass)
		G.orb(m, a * C(0.28, 1, 0.1), V(1.04, 0.82, 0.95), if i % 2 == 0 then "FAA065" else "FFD89C")
	end
end
local function promenade(m, f)
	-- A continuous foot passage under the elevated station approach.
	local portal = G.group(m, "Arcade")
	G.box(portal, f * C(0, 13, 0), V(26, 1.92, 46), blue, M.Slate, true)
	G.box(portal, f * C(0, 14, 0), V(26.3, 0.32, 46.12), brass, M.Metal, true)
	for _, side in { -1, 1 } do
		G.box(portal, f * C(12 * side, 15, 0), V(1.05, 2.3, 46.5), cream, M.Sandstone, true)
		for j = -2, 2 do
			local post = f * C(side * 10.35, 0, j * 10.85)
			G.post(portal, post * C(0, 5.91, 0), 3.05, 11.9, "E8C193", M.Brick, true)
			G.post(portal, post * C(0, 1, 0), 3.85, 2.11, blue, M.Slate, true)
			G.post(portal, post * C(0, 10.51, 0), 3.79, 1.17, brass, M.Metal)
			G.wedge(
				portal,
				post * C(-side * 2.57, 10.63, 0) * A(math.pi, side * 1.57, 0),
				V(2.61, 3.27, 4.78),
				cream,
				M.Sandstone
			)
		end
	end
	for j = -2, 2 do
		local at = f * C(0, 11.62, j * 10.85)
		G.post(portal, at, 3.38, 0.72, iron, M.Metal)
		G.post(portal, at * C(0, -0.44, 0), 2.57, 0.29, "FFDD93", M.Neon)
	end
end
local function capital(m, f)
	local ward = G.group(m, "Bell quarter")
	for i, point in
		{ { -92, -107 }, { -121, -84 }, { -103, 113 }, { -124, 92 }, { 65, -112 }, { 101, -110 }, { 23, 141 } }
	do
		local origin = (f * C(point[1], 0, point[2])).Position
		local cf = CFrame.lookAt(origin, f.Position)
		Arch.house(
			ward,
			cf,
			if i % 2 == 0 then 0.84 else 1.06,
			if i % 3 == 0 then blue elseif i % 2 == 1 then "A84F43" else "4968A3",
			true,
			false
		)
		G.post(ward, cf * C(5, 14, 1), 2.32, 10.32, "AA755D", M.Brick)
	end
	Arch.bell(ward, f * C(40, 0.42, -79), 0.93, "B4544A", true, true)
	Arch.bell(ward, f * C(-88, 0.42, 65), 0.78, "418EA0", true, true)
	local direction = Atlas.sites.Station.at - f.Position
	local axis = CFrame.lookAt(f.Position, f.Position + V(direction.X, 0, direction.Z))
	promenade(ward, axis * C(0, 0, -84))
	for i, pt in
		{ { -16, 54 }, { 23, 80 }, { -25, -71 }, { -70, 43 }, { 85, 55 }, { 54, -50 }, { -17, 91 }, { -90, -34 } }
	do
		parterre(ward, f * C(pt[1], 0, pt[2]), i % 4 + 1)
	end
	for i, pt in { { 39, 36 }, { -27, 36 }, { -22, 75 }, { 30, -34 } } do
		local cf = f * C(pt[1], 0, pt[2]) * A(0, i * 0.74, 0)
		for _, s in { -1, 1 } do
			G.box(ward, cf * C(3.6 * s, 1, 0), V(0.55, 2.1, 2.8), iron, M.Metal, true)
		end
		G.box(ward, cf * C(0, 2, 0), V(9, 0.51, 3.25), "AF6843", M.WoodPlanks, true)
		G.box(ward, cf * C(0, 3.4, 1.4) * A(0.08, 0, 0), V(9, 2.52, 0.41), "AA6542", M.WoodPlanks, true)
	end
end

local function lava(m, from, to, w)
	G.beam(m, from, to, w + 1.5, 0.16, "742E32", M.CrackedLava)
	G.beam(m, from + V(0, 0.07, 0), to + V(0, 0.07, 0), w, 0.1, "D95127", M.CrackedLava)
	G.beam(m, from + V(0, 0.14, 0), to + V(0, 0.14, 0), w * 0.49, 0.065, "FF9137", M.Neon)
end
local function furnace(m, cf, s)
	local function drum(y, d, h, tint, mat, solid)
		return G.post(m, cf * C(0, y * s, 0), d * s, h * s, tint, mat, solid)
	end
	drum(2.7, 17, 5.4, slate, M.Basalt, true)
	drum(9.3, 13.4, 9, rust, M.Brick, true)
	drum(14, 14.5, 1.15, iron, M.Metal)
	drum(22, 7.3, 16, "854138", M.Brick, true)
	for _, y in { 17, 24, 29 } do
		drum(y, 8.21, 1.4, iron, M.Metal)
	end
	drum(30.12, 7.53, 0.52, "FF9C4D", M.Neon)
	drum(30.44, 5.98, 0.37, rock, M.Basalt)
	for i = 1, 8 do
		local sector = cf * A(0, i * 0.7854, 0)
		G.box(m, sector * C(0, 8.7 * s, -6.66 * s), V(1.22, 5.66, 0.64) * s, iron, M.Metal)
		G.box(m, sector * C(0, 8.7 * s, -7 * s), V(0.65, 4.01, 0.19) * s, "FF9248", M.Neon)
	end
end
local function outcrop(m, at, index)
	G.orb(m, at * C(0, 1.1, 0), V(16, 3.44, 15), slate, M.Rock, true)
	for i = 1, 4 do
		local h = 6 + ((index * 13 + i * 4) % 15)
		local frame = at * A(0, i * 1.57, 0) * C(0, h / 2, 3.4) * A(0.24, 0, 0.14)
		G.wedge(m, frame, V(6, h, 7), if i % 2 == 1 then slate else rock, M.Basalt, true)
		if i <= 2 then
			G.wedge(
				m,
				frame * C(1, 0.16 * h, 1.3) * A(0.46, 0, 0),
				V(1.7, h, 2.76),
				if i == 1 then "C983F2" else "F58D50",
				M.Glass
			)
		end
	end
end
local function frontier(m, f)
	local streams = G.group(m, "Channels")
	for i = 1, 32 do
		local t = math.pi * i / 16
		local p = f * A(0, t, 0) * C(0, 0.17, 45.5)
		local q = f * A(0, t + math.pi / 16, 0) * C(0, 0.17, 45.5)
		lava(streams, p.Position, q.Position, 6.4 + math.sin(t * 5) * 1.37)
	end
	local branch = { { -7, -138 }, { -16, -110 }, { 1, -96 }, { -7, -68 }, { 0, -44 } }
	for i = 1, #branch - 1 do
		local p, q = branch[i], branch[i + 1]
		lava(streams, f * V(p[1], 0.17, p[2]), f * V(q[1], 0.17, q[2]), 10.5)
	end
	local works = G.group(m, "Smelting yard")
	for i, point in { { -64, -106 }, { -96, -83 }, { -107, -56 }, { -36, -104 } } do
		local cf = f * C(point[1], 0, point[2])
		furnace(works, cf, if i == 1 then 1.61 else 0.81 + 0.09 * i)
		local pipe = f * V(-65, 9, -75)
		local at = cf * V(0, 9, 0)
		G.rod(works, at, pipe, 2.21, iron, M.Metal)
		for j = 1, 4 do
			local a = at:Lerp(pipe, j * 0.18)
			G.rod(works, a, a + (pipe - at).Unit * 0.68, 2.6, brass, M.Metal)
		end
	end
	for i, pt in
		{
			{ -66, 27 },
			{ -83, -32 },
			{ -39, -12 },
			{ -23, -82 },
			{ -32, 80 },
			{ 18, -57 },
			{ 61, 39 },
			{ 65, -52 },
			{ 106, 85 },
			{ 62, 101 },
			{ -99, 45 },
			{ 107, -103 },
		}
	do
		outcrop(works, f * C(pt[1], 0, pt[2]), i)
	end
end
function Streetworks.build(parent, regionId)
	local m = G.group(parent, "Streets")
	local region = Atlas.regions[regionId]
	for _, id in Atlas.order do
		if Atlas.sites[id].region == regionId then
			avenue(m, region, id)
		end
	end
	if regionId == "Capital" then
		capital(m, C(region.center))
	else
		frontier(m, C(region.center))
	end
end
return Streetworks
