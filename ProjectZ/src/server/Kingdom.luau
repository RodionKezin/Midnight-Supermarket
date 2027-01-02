local Streetworks = require(script.Parent.Streetworks)
local Districts = require(script.Parent.Districts)
local Z = game:GetService("ReplicatedStorage").Z
local G = require(Z.Shared.Geometry)
local Arch = require(Z.Shared.Architecture)
local Atlas = require(Z.Config.Atlas)
local People = require(Z.Shared.People)
local Kingdom = {}
local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local M = Enum.Material
local ink, gold, cream = "243151", "EDAB40", "F6E4BC"
local function monument(parent, at, active)
	local color = if active then "FF9D46" else "52D4DC"
	G.post(parent, at * C(0, 0.6, 0), 10, 1.5, "3E4762", M.Slate, true)
	G.post(parent, at * C(0, 1.31, 0), 9, 0.38, gold, M.Metal, true)
	G.ring(parent, at * C(0, 7, 0), 5, 0.82, 1.28, 16, cream, M.Sandstone)
	G.ring(parent, at * C(0, 7, 0), 4.1, 0.27, 0.61, 14, color, M.Neon)
	G.box(parent, at * C(0, 7, 0) * A(0.68, 0.33, 0.78), V(3.81, 3.81, 3.81), color, M.Glass)
	for _, d in { -1, 1 } do
		G.wedge(
			parent,
			at * C(d * 4.18, 3.16, 0) * A(0, -d * math.pi / 2, d * -0.22),
			V(3, 6.5, 3.11),
			ink,
			M.Slate,
			true
		)
	end
end
local function station(parent, f)
	for _, s in { -1, 1 } do
		G.post(parent, f * C(s * 11, 5, 0), 1.31, 11, ink, M.Metal, true)
		G.box(parent, f * C(s * 11, 10, 0) * A(0, 0, s * 0.7), V(5, 0.54, 0.7), gold, M.Metal)
	end
	G.box(parent, f * C(0, 11.5, 0), V(28, 1.15, 11), cream, M.Metal)
	G.ring(parent, f * C(0, 12.47, -4.31), 3.73, 0.37, 0.71, 16, gold, M.Metal)
	G.round(parent, f * C(0, 12.47, -4.17) * A(0, 1.57, 0), V(0.59, 7.22, 7.22), ink)
	G.box(parent, f * C(0, 13.51, -4.62), V(0.24, 2.24, 0.24), cream)
	G.box(parent, f * C(0.71, 13.09, -4.62) * A(0, 0, 0.81), V(1.94, 0.26, 0.22), cream)
end
local function site(parent, id)
	local loc = Atlas.sites[id]
	local f = loc.cf
	local kind = loc.kind
	local node = G.group(parent, id)
	local hot = loc.region == "Frontier"
	local color = if hot then "F69342" else "347C88"
	G.post(node, f * C(0, -0.54, 1.5), 32, 0.65, if hot then "6E5450" else "D6B998", M.Cobblestone, true)
	G.post(node, f * C(0, -0.27, 0), 6.1, 0.22, gold, M.Metal, true)
	G.post(node, f * C(0, -0.12, 0), 5.72, 0.16, ink, M.Slate, true)
	local b = f * C(0, -0.35, 17)
	if kind == "school" then
		Arch.house(node, b, 1.83, color, true, true)
		for _, s in { -1, 1 } do
			Arch.bell(node, b * C(s * 22, 0, 2), 1.02, "295885", true, true)
		end
		G.ring(node, b * C(0, 21, -14), 4.23, 0.63, 1.57, 16, gold, M.Metal)
	elseif kind == "shop" or kind == "garage" then
		Arch.house(node, b, 1.34, if kind == "shop" then "AF4D3B" else "314B6B", true, true)
		for d = -1, 1 do
			G.box(node, b * C(0, 5 + d * 1.52, -10.65), V(7, 0.41, 0.71), gold, M.Metal)
		end
	elseif kind == "square" or kind == "pool" then
		for i = 1, 3 do
			G.post(
				node,
				b * C(0, i * 0.78, 0),
				26 - i * 6,
				1.87,
				if i % 2 == 1 then cream else color,
				M.Sandstone,
				true
			)
			G.post(
				node,
				b * C(0, i * 0.78 + 0.96, 0),
				25 - i * 6,
				0.21,
				if hot then "68B1B8" else "68D2CF",
				M.Glass
			)
		end
		G.orb(node, b * C(0, 5.12, 0), V(3.71, 5.11, 3.71), gold, M.Metal)
	elseif kind == "library" then
		Arch.bell(node, b, 1.34, "494E83", true, true)
		G.ring(node, b * C(0, 40, 0) * A(1.27, 0.56, 0), 14.44, 0.69, 1.07, 18, gold, M.Metal)
	elseif kind == "station" then
		station(node, b)
	elseif kind == "park" then
		for i = 0, 6 do
			Arch.cypress(node, b * C(12 * math.cos(i), 0, 12 * math.sin(i)), 1.41 + (i % 3) * 0.58, i % 4 + 1)
		end
		G.ring(node, b * C(0, 3.34, 0) * A(0.37, 0, 0), 3.23, 0.75, 1.9, 12, gold, M.Metal)
	elseif kind == "arena" then
		for j = -2, 2 do
			Arch.stand(node, b * C(j * 34, 0, -j ^ 2 * 4.5) * A(0, j * 0.27, 0), 0.83, 2, true)
		end
	elseif kind == "ruins" then
		monument(node, b, hot)
	elseif kind == "forge" then
		G.post(node, b * C(0, 2, 0), 19, 4, "343552", M.Metal, true)
		G.post(node, b * C(0, 4.06, 0), 17, 0.24, "FF9A4A", M.Neon)
		for i = 0, 7 do
			G.wedge(node, b * A(0, i * 0.785, 0) * C(0, 5.1, 9), V(3.14, 7, 3), ink, M.Basalt, true)
		end
		G.box(node, b * C(0, 7.4, 0) * A(0, 0.54, 0.31), V(8, 3.43, 3.66), "553439", M.Metal)
		G.post(node, b * C(-3, 15.15, 0) * A(0, 0, 0.38), 1.66, 16, gold, M.Metal)
	elseif kind == "mine" then
		for i = -2, 2 do
			G.wedge(node, b * C(i * 2, 5, i) * A(0.17, 0, i * -0.21), V(3.1, 13 - i, 2.8), "B473BD", M.Glass)
		end
	end
	local board = G.box(node, f * C(0, 7.18, 2.11), V(17.12, 2.31, 0.64), ink, M.Metal)
	G.sign(board, board, loc.name, cream)
	G.box(node, f * C(0, 5.99, 2.11), V(17.19, 0.19, 0.73), gold)
	for _, s in { -1, 1 } do
		G.post(node, f * C(8 * s, 3.43, 2.11), 0.34, 7.9, gold, M.Metal)
	end
	if loc.npc then
		People.build(node, Atlas.people[loc.npc], f)
	else
		G.post(node, f * C(0, 1.24, 0), 1.87, 2.57, ink, M.Metal)
		G.box(node, f * C(0, 3.24, 0) * A(0.52, 0.48, 0.78), V(1.83, 1.83, 1.83), color, M.Glass)
	end
end
function Kingdom.build(parent)
	local root = G.group(parent, "Kingdom")
	for name, region in Atlas.regions do
		local district = G.group(root, name)
		Districts.build(district, name)
		Streetworks.build(district, name)
		local f = C(region.center)
		local hot = name == "Frontier"
		G.post(
			district,
			f * C(0, -3, 0),
			364,
			6,
			if hot then "77493B" else "78A76B",
			if hot then M.Basalt else M.Grass,
			true
		)
		G.post(district, f * C(0, -33, 0), 356, 55, if hot then "533948" else "6E6273", M.Rock, true)
		G.post(district, f * C(0, -0.19, 0), 68, 0.79, if hot then "675056" else "CFBA99", M.Cobblestone, true)
		for _, id in Atlas.order do
			local loc = Atlas.sites[id]
			if loc.region ~= name then
				continue
			end
			local start = region.center + V(0, 0.064, 0)
			local goal = loc.at - V(0, 0.436, 0)
			G.beam(district, start, goal, 14, 0.16, if hot then "594653" else "DDC9A9", M.Pavement, true)
			site(district, id)
		end
		for i = 1, 32 do
			local at = f * A(0, i * math.pi / 16, 0) * C(0, 0, -165)
			if hot then
				-- Leave the northern ridge open towards the crater.
				if math.cos(i * math.pi / 16) < 0.76 then
					Arch.spire(
						district,
						at,
						1.24 + (i * 7 % 6) * 0.36,
						if i % 2 == 0 then "50354B" else "76444B",
						if i % 4 == 0 then "CA6938" else nil
					)
				end
			else
				Arch.cypress(district, at, 2 + i % 4, i % 3 + 1)
			end
		end
	end
	return root
end
return Kingdom
