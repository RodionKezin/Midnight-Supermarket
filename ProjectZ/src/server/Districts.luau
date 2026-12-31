-- Traversable landmarks. Coordinates local to each region's centre.
local Z = game:GetService("ReplicatedStorage").Z
local G = require(Z.Shared.Geometry)
local Atlas = require(Z.Config.Atlas)
local Arch = require(Z.Shared.Architecture)
local Districts = {}
local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local M = Enum.Material
local ink, gold, sand, green = "21364E", "EFAB45", "F2DEAE", "1D786F"
local function viaduct(m, f, n, stone)
	for i = 1, n do
		local cf = f * C(0, 0, (i - 1) * 11)
		G.box(m, cf * C(0, 12, 0), V(19.8, 1.8, 11.03), stone, M.Brick, true)
		for _, s in { -1, 1 } do
			G.box(m, cf * C(s * 8.44, 5.54, 0), V(3, 11.6, 11), stone, M.Brick, true)
			G.box(m, cf * C(s * 6.77, 4.73, 0), V(0.44, 0.4, 10.74), gold, M.Metal)
			G.wedge(
				m,
				cf * C(s * 5.62, 10.01, 0) * A(0, s * math.pi * 0.5, math.pi),
				V(11, 3, 3.3),
				sand,
				M.Sandstone,
				true
			)
			G.box(m, cf * C(s * 6.19, 6, 0), V(0.42, 1.43, 0.83), "FFE5A3", M.Neon)
		end
	end
end
local function bridge(m, f, size)
	for i = -1, 1 do
		local rise = if i == 0 then 1.96 else 1.1
		local cf = f * C(0, rise, i * size) * A(i * 0.14, 0, 0)
		G.box(m, cf, V(14, 0.74, size + 0.36), ink, M.DiamondPlate, true)
		for _, s in { -1, 1 } do
			G.box(m, cf * C(6.6 * s, 0.42, 0), V(0.46, 0.34, size + 0.23), gold)
			G.box(m, cf * C(6.6 * s, 2.67, 0), V(0.39, 0.37, size + 0.22), gold, M.Metal, true)
			for _, j in { -1, 1 } do
				G.post(m, cf * C(6.6 * s, 1.24, j * size * 0.43), 0.52, 3, ink, M.Metal, true)
			end
		end
		for n = -1, 1 do
			G.box(m, cf * C(0, 0.39, n * size * 0.33), V(9.4, 0.05, 0.23), sand)
		end
	end
end
local function archway(m, f, caption)
	for _, s in { -1, 1 } do
		G.post(m, f * C(10.6 * s, 7.5, 0), 2.18, 15, sand, M.Sandstone, true)
		G.post(m, f * C(10.6 * s, 15.13, 0), 3.2, 1.37, gold, M.Metal)
		G.wedge(m, f * C(9.54 * s, 17, 0) * A(0, 0, -s * 0.62), V(2.64, 5.6, 3.05), green, M.Metal)
	end
	local b = G.box(m, f * C(0, 13.11, 0), V(23.74, 3.14, 1.98), ink, M.Metal)
	G.sign(b, b, caption, sand)
	G.sign(b, b, caption, sand, nil, Enum.NormalId.Back)
end
local function shop(m, cf, color, text)
	G.box(m, cf * C(0, 1.81, 0), V(11, 3.62, 4.33), ink, M.WoodPlanks, true)
	for _, s in { -1, 1 } do
		G.post(m, cf * C(5 * s, 4.12, 0), 0.56, 8.3, gold, M.Metal)
		G.round(m, cf * C(4.4 * s, 1.57, -2.16) * A(0, 1.57, 0), V(1, 3.01, 3.01), ink, M.Rubber)
	end
	for i = -3, 3 do
		local t = if i % 2 == 0 then sand else color
		G.wedge(m, cf * C(i * 1.78, 8, 0), V(1.79, 1.86, 7.6), t, M.Fabric)
		G.orb(m, cf * C(i * 1.78, 7.04, -3.71), V(1.74, 1.72, 0.42), t, M.Fabric)
	end
	local b = G.box(m, cf * C(0, 4, -2.4), V(8.16, 1.73, 0.29), color)
	G.sign(b, b, text, sand)
end
local function capital(m, f)
	-- The palace terrace is reached around the west side of the academy.
	Arch.palace(m, f * C(-9, 1, -141), 0.93, 1, true)
	G.post(m, f * C(-9, 0.13, -141), 106, 0.76, "C0AF92", M.Cobblestone, true)
	G.beam(m, f * V(-47, 0.09, -52), f * V(-47, 0.09, -111), 18, 0.25, sand, M.Pavement, true)
	viaduct(m, f * C(-47, 0, -89), 3, "B88B65")
	archway(m, f * C(-47, 0, -96), "ДВОРЕЦ   /   ЗАРЯ")
	Arch.crown(m, f * C(-9, 83, -141), 0.87)
	for i = 0, 4 do
		local at = f * A(0, 0.39 + i * 0.27, 0) * C(0, 0.1, 143)
		Arch.house(m, at, if i % 2 == 1 then 1.36 else 1.19, if i % 2 == 1 then "9E4F4A" else green, true, true)
	end
	shop(m, f * C(53, 0, -19) * A(0, 0.91, 0), "994737", "ЗНАКИ")
	shop(m, f * C(67, 0, 42) * A(0, 0.43, 0), green, "ЭМАЛЬ")
	shop(m, f * C(-48, 0, 26) * A(0, -1.27, 0), "8B4571", "КЛУБ")
	for _, s in { -1, 1 } do
		local t = f * C(s * 42, 0, 4)
		G.post(m, t * C(0, 0.12, 0), 10, 0.27, "B2835D", M.Brick, true)
		Arch.cypress(m, t * C(0, 0.19, 0), 2.12, 1)
		for i = 1, 5 do
			local lf = t * A(0, i * math.pi * 0.4, 0) * C(0, 1.15, 3.37)
			G.orb(m, lf, V(3.34, 2, 3.23), if s == 1 then "509540" else "739942", M.Grass)
			G.orb(m, lf * C(0, 1, 0), V(1.52, 0.94, 1.48), "E58266")
		end
	end
	-- Training chicane leading up to the academy's west grandstand.
	for i, point in Atlas.gates do
		local gate = f * C(point - V(0, 4.12, 0)) * A(0, math.pi / 2, 0)
		G.ring(m, gate * C(0, 4.12, 0), 5.41, 0.52, 0.48, 12, if i == 5 then gold else green, M.Metal)
		G.box(m, gate * C(0, 0.03, 0), V(8.2, 0.12, 0.99), sand)
	end
	G.post(m, f * C(0, -45, 0), 760, 1.2, "407E93", M.Glass)
end
local function frontier(m, f)
	local plume = f * C(-7, -12, -204)
	for i = 0, 7 do
		local d = 184 - i * 17
		G.post(m, plume * C(0, 13 * i, 0), d, 17.31, if i % 2 == 0 then "603748" else "784648", M.Basalt)
		G.post(m, plume * C(0, 13 * i + 8.71, 0), d - 1.1, 0.55, "9D5544", M.Rock)
	end
	G.post(m, plume * C(0, 101.17, 0), 57, 5.57, "FE8136", M.Neon)
	for i = 1, 12 do
		local at = plume * A(0, i * 0.523599, 0)
		G.rod(m, at * V(0, 102, 23), at * V(0, 10, 92), 3 + i % 4, "EA602F", M.Neon)
		G.wedge(m, at * C(0, 51, 54) * A(0.23, 0.13, 0), V(27, 84, 35), "5C3843", M.Rock)
	end
	for _, id in { "Landing", "Crater", "Forge", "Pit", "Spring", "Shrine" } do
		local delta = Atlas.sites[id].at - f.Position
		local p = V(delta.X, 0, delta.Z).Unit
		local center = f.Position + p * 45.3
		local a = CFrame.lookAt(center, center + p)
		G.post(m, a * C(0, 0.13, 0), 24, 0.32, "E55022", M.CrackedLava)
		G.post(m, a * C(0, 0.29, 0), 18, 0.13, "FF812F", M.Neon)
		bridge(m, a, 11.4)
		for _, s in { -1, 1 } do
			G.wedge(
				m,
				a * C(s * 14, 1, 2) * A(0.12, 0.16, -s * 0.23),
				V(3.86, 8.3, 5.7),
				"443347",
				M.Basalt,
				true
			)
		end
	end
	local cave = f * C(-85, 0, 97) * A(0, -0.73, 0)
	viaduct(m, cave, 4, "524254")
	G.orb(m, cave * C(0, 18, 16), V(40, 17, 61), "584451", M.Basalt)
	for j = 0, 6 do
		local s = if j % 2 == 0 then 1 else -1
		G.wedge(m, cave * C(s * 11, 6, j * 6) * A(0, 0, -s * 0.25), V(12, 14 + j, 12), "655066", M.Slate)
	end
	for j = 1, 4 do
		local pool = f * C(15 + j * 12, 0, 121 + math.sin(7 * j) * 18)
		G.post(m, pool * C(0, 0.6, 0), 11, 1.2, "5C4B57", M.Slate, true)
		G.post(m, pool * C(0, 1.24, 0), 9, 0.2, "80D3D2", M.Glass)
		local plumes = G.orb(m, pool * C(0, 1.4, 0), V(0.2, 0.2, 0.2), "B3E4DB")
		plumes.Transparency = 1
		local vapour = Instance.new("ParticleEmitter")
		vapour.Texture = "rbxasset://textures/particles/smoke_main.dds"
		vapour.Lifetime = NumberRange.new(1.2, 2.3)
		vapour.Speed = NumberRange.new(2.13, 4.25)
		vapour.Size = NumberSequence.new(2.4, 5.3)
		vapour.Transparency = NumberSequence.new(0.63, 1)
		vapour.Rate = 3
		vapour.Parent = plumes
	end
	G.post(m, f * C(0, -43, 0), 870, 1.2, "8F463B", M.CrackedLava)
end
function Districts.build(m, region)
	local parent = G.group(m, "Landmarks")
	local f = C(Atlas.regions[region].center)
	for _, rune in Atlas.runes do
		if rune.region ~= region then
			continue
		end
		local stone = G.group(parent, rune.id)
		local runeAt = f * C(rune.point)
		G.post(stone, runeAt * C(0, -3.3, 0), 6, 0.85, ink, M.Slate, true)
		G.post(stone, runeAt * C(0, -2.85, 0), 4.7, 0.1, gold, M.Neon)
		G.ring(stone, runeAt * A(0, 0.51, 0), 2.12, 0.23, 0.52, 9, gold, M.Metal)
		G.box(stone, runeAt * A(0.61, 0.51, 0.79), V(1.83, 1.83, 1.83), "64E9E2", M.Neon)
	end
	if region == "Capital" then
		capital(parent, f)
	else
		frontier(parent, f)
	end
end
return Districts
