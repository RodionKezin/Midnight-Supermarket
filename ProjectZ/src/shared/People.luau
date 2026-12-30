local G = require(script.Parent.Geometry)
local People = {}
local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local M = Enum.Material
local ink, cream, gold = "1C263F", "FFF2C9", "FFB63D"
function People.build(parent, who, cf)
	local m = G.rig(parent, who.name, cf)
	local f = cf
	local c, t, h = who.coat, who.trim, who.hair
	local skin = who.skin
	G.orb(m, f * C(0, 2.31, 0), V(1.66, 2.15, 1.1), c)
	G.box(m, f * C(0, 2.07, 0), V(1.54, 0.38, 1), ink, M.Leather)
	G.box(m, f * C(0, 2.1, -0.55) * A(0, 0, 0.78), V(0.33, 0.33, 0.16), gold, M.Metal)
	G.orb(m, f * C(0, 3.04, 0), V(1.98, 0.54, 1.39), t, M.Fabric)
	G.wedge(m, f * C(0, 2, 0.57) * A(-0.23, 0, 0), V(1.86, 2.36, 0.52), who.coat, M.Fabric)
	for _, s in { -1, 1 } do
		G.orb(m, f * C(s * 0.48, 1.04, 0), V(0.73, 1.92, 0.83), ink)
		G.box(m, f * C(s * 0.48, 0.43, 0), V(0.76, 0.68, 0.87), h, M.Leather)
		G.orb(m, f * C(s * 0.48, 0.24, -0.19), V(0.8, 0.56, 1.28), h)
		G.box(m, f * C(s * 0.48, 0.79, 0), V(0.78, 0.15, 0.89), t)
		G.orb(m, f * C(s * 0.93, 2.57, 0) * A(0.21, 0, s * 0.35), V(0.71, 1.46, 0.76), c)
		G.orb(m, f * C(s * 1.12, 2.04, -0.18), V(0.66, 0.56, 0.75), t)
		G.orb(m, f * C(s * 1.13, 1.79, -0.31), V(0.53, 0.64, 0.62), skin)
		G.orb(m, f * C(s * 0.83, 2.95, -0.05), V(0.91, 0.54, 0.99), c, M.Metal)
	end
	local head = G.rig(m, "Expression", f * C(0, 4.02, 0))
	local face = f * C(0, 4.02, 0)
	G.orb(head, face, V(1.98, 2, 1.72), skin)
	G.orb(head, face * C(0, 0.43, 0.16), V(2.16, 1.69, 1.95), h)
	G.orb(head, face * C(0, -0.43, -0.77), V(0.42, 0.082, 0.061), ink)
	for _, s in { -1, 1 } do
		G.orb(head, face * C(s * 0.38, -0.025, -0.782), V(0.264, 0.428, 0.166), ink)
		G.orb(head, face * C(s * 0.35, 0.064, -0.86), V(0.081, 0.1, 0.044), cream)
		G.orb(head, face * C(s * 0.39, 0.234, -0.809) * A(0, 0, s * 0.19), V(0.47, 0.088, 0.13), h)
		G.orb(head, face * C(s * 0.94, -0.08, 0.08), V(0.42, 0.56, 0.53), skin)
		G.wedge(head, face * C(s * 0.76, 0.39, -0.38) * A(0.46, 0, s * 2.97), V(0.45, 1.22, 0.92), h)
	end
	G.orb(head, face * C(-0.13, 0.67, -0.57) * A(0.25, 0.14, 0.26), V(1.58, 0.68, 0.62), h)
	local hat = who.hat
	if hat == "plume" or hat == "crown" then
		G.post(head, face * C(0, 0.92, 0), 2.27, 0.32, t, M.Metal)
		for j = -1, 1 do
			G.wedge(
				head,
				face * C(j * 0.58, 1.18, -0.48) * A(0.23, 0, -j * 0.47),
				V(0.44, if hat == "crown" then 0.97 else 1.63, 0.56),
				if hat == "crown" then gold else c,
				M.Metal
			)
		end
	elseif hat == "goggles" or hat == "lens" then
		local height = if hat == "lens" then 0 else 0.77
		for _, d in { -1, 1 } do
			local frame = face * C(d * 0.43, height, -0.91) * A(0, math.pi / 2, 0)
			G.round(head, frame, V(0.18, 0.75, 0.75), t, M.Metal)
			G.round(head, frame * C(0.11, 0, 0), V(0.11, 0.57, 0.57), "377096", M.Glass)
			G.orb(head, frame * C(0.16, 0.12, 0.095), V(0.1, 0.094, 0.21), cream)
		end
	elseif hat == "mask" then
		G.orb(head, face * C(0, -0.25, -0.5), V(2.04, 1.12, 0.94), ink, M.Metal)
		G.box(head, face * C(0, -0.06, -0.97), V(1.53, 0.1, 0.12), t, M.Neon)
	elseif hat == "visor" then
		G.post(head, face * C(0, 0.67, 0), 2.22, 0.34, c)
		G.orb(head, face * C(0.09, 0.52, -0.82) * A(0.1, 0, 0.1), V(2.1, 0.21, 1.63), c)
	elseif hat == "halo" then
		G.ring(head, face * C(0, 0.17, 0.99), 1.61, 0.18, 0.15, 15, t, M.Neon)
	elseif hat == "scarf" then
		G.wedge(m, f * C(1, 2.84, 0.58) * A(0, 0.91, 0), V(1, 0.62, 2.62), t, M.Fabric)
	end
	return m
end
return People
