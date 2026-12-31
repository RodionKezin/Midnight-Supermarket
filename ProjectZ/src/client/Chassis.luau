-- +Y up, -Z forward. Axles, canopy, aero blades and sockets share local hardpoints.
local Z = game:GetService("ReplicatedStorage").Z
local G = require(Z.Shared.Geometry)
local Cars = require(Z.Config.Cars)
local Chassis = {}
local C, V, A = CFrame.new, Vector3.new, CFrame.Angles
local M = Enum.Material
local rubber, base, rim, porcelain = "1B2030", "202C42", "B8CED3", "FFF0CC"
local function wheel(parent, cf, r, d, paint, hub, detail)
	local w = G.rig(parent, "Axle", cf)
	G.round(w, cf, V(1.08, 2 * r, 2 * r), rubber, M.Rubber)
	G.round(w, cf * C(d * 0.51, 0, 0), V(0.13, r * 1.52, r * 1.52), rim, M.Metal)
	G.round(w, cf * C(d * 0.59, 0, 0), V(0.09, r * 1.23, r * 1.23), base, M.Metal)
	G.round(w, cf * C(d * 0.68, 0, 0), V(0.21, r * 0.51, r * 0.51), paint, M.Metal)
	if detail then
		for n = 1, 3 do
			G.box(
				w,
				cf * C(d * 0.65, 0, 0) * A(n * math.pi / 3, 0, 0),
				V(0.065, r * 1.22, r * 0.12),
				hub,
				M.Metal
			)
		end
		G.round(w, cf * C(d * 0.8, 0, 0), V(0.055, r * 0.24, r * 0.24), "FFE6AD", M.Neon)
	end
	return w
end
local function spear(m, f, col, trim)
	G.wedge(m, f * C(0, 1.19, -2.25), V(2.48, 1.1, 4.66), col, M.Metal)
	G.wedge(m, f * C(0, 1.33, -2.23), V(0.55, 1.18, 4.54), trim)
	G.box(m, f * C(0, 0.69, -3.99), V(5.64, 0.24, 1.22), base, M.Metal)
	for _, d in { -1, 1 } do
		G.wedge(m, f * C(d * 1.52, 1.09, -1.66) * A(0, d * 0.24, 0), V(0.97, 0.93, 4.36), col)
		G.box(m, f * C(d * 1.19, 1.22, -2.92) * A(0.23, d * 0.24, 0), V(0.41, 0.17, 1.6), porcelain, M.Neon)
		G.wedge(m, f * C(d * 2.38, 1.04, -3.98), V(0.45, 0.78, 1.48), col)
		G.wedge(m, f * C(d * 2.06, 1.48, 1.42) * A(0, d * 0.13, 0), V(1.24, 1.72, 3.86), col, M.Metal)
	end
end
local function rally(m, f, col, trim)
	G.box(m, f * C(0, 1.17, -2.17), V(4.31, 1.19, 3.02), col, M.Metal)
	G.box(m, f * C(0, 1.82, -2.26) * A(0.11, 0, 0), V(4.36, 0.35, 2.92), col, M.Metal)
	G.box(m, f * C(0, 0.78, -3.8), V(5.85, 0.44, 0.68), base, M.Metal)
	G.box(m, f * C(0, 1.36, -3.72), V(2.12, 0.6, 0.27), base, M.Metal)
	for n = -2, 2 do
		G.box(m, f * C(n * 0.39, 1.33, -3.87), V(0.08, 0.53, 0.12), rim, M.Metal)
	end
	for _, d in { -1, 1 } do
		G.round(m, f * C(d * 1.68, 1.43, -3.82) * A(0, 1.57, 0), V(0.37, 0.8, 0.8), trim, M.Metal)
		G.round(m, f * C(d * 1.68, 1.43, -4.02) * A(0, 1.57, 0), V(0.1, 0.6, 0.6), porcelain, M.Neon)
		G.box(m, f * C(d * 2.37, 2.02, -2.14), V(1.24, 0.43, 2.32), col, M.Metal)
		G.box(m, f * C(d * 2.07, 1.52, 1.28), V(1.22, 1.48, 4.2), col)
		G.wedge(m, f * C(d * 1.88, 2.51, 1) * A(0, 3.14159, 0), V(0.54, 1.35, 2.75), trim)
	end
end
local function jet(m, f, col, trim)
	G.orb(m, f * C(0, 1.29, -1.42), V(3.35, 1.42, 5.3), col, M.Metal)
	G.orb(m, f * C(0, 1.45, -1.6), V(1.2, 1.5, 4.74), base, M.Glass)
	for _, d in { -1, 1 } do
		G.wedge(m, f * C(d * 1.49, 1.25, -2.12) * A(0, d * -0.19, d * 0.26), V(1.14, 1.4, 4.9), col)
		G.wedge(m, f * C(d * 1.99, 1.04, -2.56) * A(0, d * -0.22, d * 0.31), V(0.41, 0.4, 4.6), trim, M.Metal)
		G.round(m, f * C(d * 2, 1.44, 1.55) * A(0, 1.57, 0), V(4.76, 1.39, 1.39), col, M.Metal)
		G.orb(m, f * C(d * 2, 1.38, -0.8), V(1.4, 1.4, 2.65), rim, M.Metal)
		G.wedge(m, f * C(d * 2.26, 1.92, 2.52) * A(0.2, 0, -d * 0.48), V(0.32, 2.24, 3.71), col)
		G.orb(m, f * C(d * 1.41, 1.29, -3.44), V(0.38, 0.24, 1.45), "A2EDFF", M.Neon)
	end
end
local function surf(m, f, col, trim)
	G.orb(m, f * C(0, 1.04, -2.12), V(5.08, 1.25, 5.27), col, M.Metal)
	G.orb(m, f * C(0, 1.27, -2.17), V(2.88, 1.03, 4.56), porcelain)
	G.box(m, f * C(0, 0.82, -4.27), V(3.34, 0.36, 0.58), trim, M.Metal)
	for _, s in { -1, 1 } do
		local ponto = f * C(s * 2.04, 1.28, -2.81) * A(0.1, -0.12 * s, 0)
		G.orb(m, ponto, V(1.48, 1.12, 4.69), col, M.Metal)
		G.orb(m, ponto * C(0, 0.14, -1.1), V(1.25, 0.86, 2.43), trim)
		G.orb(m, ponto * C(0, 0.19, -1.49), V(0.95, 0.55, 1.9), "CCFFEE", M.Neon)
		G.wedge(m, f * C(s * 1.91, 2.08, 2.37) * A(-0.04, s * 0.14, -s * 0.45), V(0.68, 2.4, 2.49), trim, M.Metal)
		G.box(m, f * C(s * 2.09, 1.26, 0), V(0.55, 0.45, 3.89), "FC7B89")
	end
end
local function crawler(m, f, col, trim)
	G.box(m, f * C(0, 1.16, -2.46), V(4.45, 1.46, 3.63), col, M.Metal)
	G.box(m, f * C(0, 1.11, -4.28), V(4.24, 1.27, 0.47), base, M.DiamondPlate)
	G.box(m, f * C(0, 1.92, -2.7), V(2.55, 0.65, 1.84), trim, M.Metal)
	for j = -1, 1 do
		G.box(m, f * C(0, 1.1 + 0.25 * j, -4.58), V(2.1, 0.11, 0.25), rim, M.Metal)
	end
	for _, s in { -1, 1 } do
		G.box(m, f * C(s * 1.78, 1.04, -4.66) * A(0, 0.25 * s, 0), V(0.79, 1.25, 0.51), trim, M.Metal)
		G.box(m, f * C(s * 1.59, 1.4, -4.96), V(0.69, 0.39, 0.19), "FFB256", M.Neon)
		for _, j in { -1, 1 } do
			G.box(m, f * C(2.46 * s, 2.17, j * 2.32), V(1.48, 0.45, 2.46), col, M.Metal)
		end
		G.post(m, f * C(s * 1.6, 2.18, 1.97), 0.61, 2.39, base, M.Metal)
		G.post(m, f * C(s * 1.6, 3.36, 1.97), 0.76, 0.22, rim, M.Metal)
	end
end
local function aero(m, f, col, trim)
	G.wedge(m, f * C(0, 1.18, -2.51), V(2.04, 1.65, 5.87), col, M.Metal)
	G.wedge(m, f * C(0, 1.43, -2.28), V(0.73, 1.32, 4.93), porcelain)
	for _, s in { -1, 1 } do
		for j = 0, 2 do
			local wing = f
				* C((1.55 + j * 0.73) * s, 0.97 + j * 0.11, -3.92 + j * 0.36)
				* A(0.09, -s * 0.42, -s * 0.075)
			G.wedge(m, wing, V(1.06, 0.59, 2.03), if j == 1 then col else trim, M.Metal)
			G.box(m, wing * C(0, -0.19, -0.97), V(0.81, 0.16, 0.27), "FFDA65", M.Neon)
		end
		G.wedge(m, f * C(s * 2.14, 1.65, 0.42) * A(0.21, 0.36 * s, -s * 0.48), V(0.95, 1.57, 3.99), col, M.Metal)
		G.wedge(m, f * C(s * 2.16, 2.74, 2.74) * A(0.38, 0.03, -s * 0.33), V(0.39, 2.63, 2.74), porcelain)
	end
end
local shapes = { spear = spear, rally = rally, jet = jet, surf = surf, crawler = crawler, aero = aero }

function Chassis.create(parent, entry, frame, options)
	local spec = Cars[entry.car]
	local form = options.form or 1
	local mega = form == 2
	local col = options.paint or spec.paint
	local accent = options.accent or "FFC94C"
	local ink = options.trim or porcelain
	local model = G.rig(parent, spec.name, frame)
	local car = { model = model, axles = {}, flames = {}, blades = {}, form = form }
	local f = frame
	G.box(model, f * C(0, 0.69, 0.07), V(3.98, 0.52, 7.41), base, M.Metal)
	G.box(model, f * C(0, 1.1, 0.98), V(3.62, 0.91, 4.94), col, M.Metal)
	shapes[spec.body](model, f, col, ink)
	G.orb(model, f * C(0, 1.65, 0.24), V(3.32, 0.86, 3.12), rim, M.Metal)
	G.orb(model, f * C(0, 1.83, 0.24), V(2.87, 0.88, 2.75), "142438")
	G.wedge(model, f * C(0, 2, -0.89) * A(0.24, 0, 0), V(2.69, 0.77, 1.13), "4A879E", M.Glass).Transparency = 0.17
	G.box(model, f * C(0, 2.09, 1.66) * A(-0.22, 0, 0), V(1.9, 1.79, 0.61), base)
	G.box(model, f * C(0, 1.16, 3.58), V(4.51, 0.78, 0.57), base, M.Metal)
	local wide = if mega then 0.6 else 0
	for _, d in { -1, 1 } do
		for _, axle in { -1, 1 } do
			local radius = (if axle > 0 then 1.12 else 0.96) + (if mega then 0.22 else 0)
			local offset = C(d * (2.56 + wide), radius, (if axle > 0 then 2.46 else -2.35))
			local w = wheel(model, f * offset, radius, d, col, options.hub or ink, options.detail)
			table.insert(car.axles, { model = w, cf = offset, r = radius, front = axle < 0 })
		end
		G.box(model, f * C(d * 2.28, 0.71, 0), V(1.21, 0.39, 2.38), base, M.Metal)
		G.box(model, f * C(d * 2.39, 0.94, 0) * A(0, 0, d * 0.3), V(0.98, 0.18, 2.35), ink)
		G.box(model, f * C(d * 1.61, 2, 2.97) * A(-0.36, 0, 0), V(0.17, 1.89, 0.55), rim, M.Metal)
		G.box(model, f * C(d * 1.63, 1.26, 3.94), V(1.02, 0.21, 0.08), "FF5543", M.Neon)
		G.round(model, f * C(d * 0.95, 0.96, 3.75) * A(0, math.pi / 2, 0), V(1.05, 0.65, 0.65), rim, M.Metal)
		G.round(model, f * C(d * 0.95, 0.96, 4.29) * A(0, math.pi / 2, 0), V(0.07, 0.44, 0.44), base)
		local flame = G.orb(model, f * C(d * 0.95, 0.96, 4.66), V(0.46, 0.46, 1.8), accent, M.Neon)
		flame.Transparency = 1
		table.insert(car.flames, flame)
		if options.detail then
			for n = 1, 3 do
				G.box(model, f * C(d * 1.07, 1.97, 1.56 + n * 0.39) * A(0.22, 0, 0), V(0.82, 0.15, 0.22), base)
			end
			local plaque = G.box(model, f * C(d * 2.79, 1.39, 0) * A(0, -d * 1.57, 0), V(1.34, 0.73, 0.12), ink)
			G.sign(plaque, plaque, options.decal or "Z", "152B47")
		end
		if mega then
			local arm = f * C(d * 2.54, 1.55, 0.5)
			G.box(model, arm, V(1.55, 0.62, 3.68), accent, M.Metal)
			G.wedge(model, arm * C(0, 0.71, 0) * A(0, -0.23 * d, -0.23 * d), V(1.32, 1.47, 5.97), col, M.Metal)
			G.wedge(model, arm * C(d * 0.47, 1.43, 1.17) * A(0.16, 0, -d * 0.82), V(0.36, 2.65, 4.08), ink)
			G.round(model, arm * C(d * 0.94, 0.14, -0.3), V(0.51, 1.65, 1.65), base, M.Metal)
			G.round(model, arm * C(d * 1.22, 0.14, -0.3), V(0.24, 1.17, 1.17), accent, M.Neon)
			G.box(model, arm * C(d * 0.7, 1.26, 0.65) * A(0.47, 0, -d * 0.32), V(0.17, 0.16, 4.7), accent, M.Neon)
		end
	end
	local wing = if mega then 7.2 else 5.7
	G.box(model, f * C(0, 2.87, 3.24) * A(0.16, 0, 0), V(wing, 0.28, 1.21), col, M.Metal)
	for _, d in { -1, 1 } do
		G.wedge(model, f * C(d * (wing * 0.5 - 0.07), 2.89, 3.26) * A(0, 0, -d * 0.18), V(0.16, 0.9, 1.69), ink)
	end
	if mega then
		G.wedge(model, f * C(0, 1.65, -2.87), V(1.71, 1, 4.72), base, M.Metal)
		G.orb(model, f * C(0, 2.08, -2.37), V(1, 1.1, 1.85), accent, M.Neon)
		G.box(model, f * C(0, 3.24, 3.62), V(7.8, 0.12, 0.38), accent, M.Neon)
	end
	return car
end
function Chassis.pose(rig, cf, c, time, close, fold)
	rig.model:PivotTo(cf)
	if close then
		for _, w in rig.axles do
			local yaw = if w.front then -c.wheel * 0.36 else 0
			local offset = w.cf
			if rig.form == 2 and (fold or 0) > 0 then
				local side = math.sign(w.cf.Position.X)
				local t = if w.front then fold else fold * fold
				offset *= C(-side * 0.62 * t, 0.38 * t, 0) * A(0, 0, side * 0.81 * math.sin(t * math.pi))
			end
			w.model:PivotTo(cf * offset * A(0, yaw, 0) * A(-c.s / w.r, 0, 0))
		end
	end
	for _, flame in rig.flames do
		flame.Transparency = if c.boost > 0 then 0.2 + math.sin(time * 36) * 0.14 else 1
	end
end
return Chassis
