local Finish = require(game:GetService("ReplicatedStorage").Z.Config.Finish)
local Z = game:GetService("ReplicatedStorage").Z
local G = require(Z.Shared.Geometry)
local Bestiary = require(Z.Config.Bestiary).byId
local Cars = require(Z.Config.Cars)
local Creature = require(script.Parent.Creature)
local Chassis = require(script.Parent.Chassis)
local Rig = require(script.Parent.Art.Rig)
local Motion = require(script.Parent.Art.Motion)
local Morph = {}
local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local M = Enum.Material
local steel = "E0D9C5"
local function nacelle(m, f, b, d, scale)
	local axis = f * A(0, math.pi / 2, 0)
	G.round(m, axis, V(4.42, 1.93, 1.93) * scale, b.shade, M.Metal)
	for _, n in { -1, 1 } do
		G.round(m, axis * C(n * 1.6 * scale, 0, 0), V(0.33, 2.19, 2.19) * scale, steel, M.Metal)
	end
	G.round(m, axis * C(-2.22 * scale, 0, 0), V(0.18, 1.64, 1.64) * scale, b.light, M.Neon)
	G.wedge(m, f * C(d * 0.38, 1, -0.2) * A(0, 0, -d * 0.18), V(0.74, 0.95, 4.11) * scale, b.body, M.Metal)
end
local giga = {}
function giga.Wyvern(m, f, b, d)
	G.wedge(m, f * C(2.71 * d, 1.68, 0.48) * A(0, 1.57 * d, 0.16 * d), V(3.43, 1, 5.24), b.crest, M.Metal)
	G.wedge(m, f * C(3.26 * d, 1.88, 1.5) * A(0.26, d * 1.29, d * 0.21), V(2.63, 0.42, 5.37), b.shade)
	G.wedge(m, f * C(4.71 * d, 2.5, 2.31) * A(0.2, 0, -d * 0.45), V(0.51, 2.81, 3.45), b.light, M.Metal)
	nacelle(m, f * C(d * 2.72, 1.16, 1.6), b, d, 0.87)
	for j = 0, 2 do
		G.wedge(
			m,
			f * C(d * (1.9 - j * 0.39), 1.4, -j * 1.03 - 1.3) * A(0.11, -d * 0.28, 0),
			V(1.12, 0.89, 4.33),
			b.body,
			M.Metal
		)
	end
end
function giga.Aegis(m, f, b, d)
	G.box(m, f * C(d * 2.24, 0.38, 0), V(1.24, 0.56, 8.22), b.shade, M.Metal)
	G.box(m, f * C(d * 2.24, 0.11, -0.12), V(0.61, 0.22, 8.78), b.light, M.Neon)
	G.wedge(m, f * C(d * 2.24, 0.94, -4.05) * A(0, math.pi, 0), V(1.24, 1.72, 2.66), steel, M.Metal)
	G.wedge(m, f * C(d * 2.42, 1.59, -1.32) * A(0.13, d * 0.16, -d * 0.28), V(2.18, 2.41, 4.85), b.body, M.Metal)
	for n = 1, 3 do
		G.wedge(
			m,
			f * C((2.8 + 0.31 * n) * d, 1.6 + n * 0.16, 0.4 + n * 0.8) * A(0.31, 0.2 * d, -d * 0.46),
			V(0.54, 1.92 + n * 0.51, 2.6),
			if n == 2 then b.light else b.belly,
			M.Glass
		)
	end
	nacelle(m, f * C(d * 1.94, 1.5, 2.84), b, d, 0.75)
end
function giga.Arc(m, f, b, d)
	for _, z in { -1, 1 } do
		local t = f * C(d * 2.86, 1.37, z * 2.67) * A(0, d * 0.32, -d * 0.54)
		G.round(m, t, V(1.27, 2.88, 2.88), b.shade, M.Metal)
		G.round(m, t * C(d * 0.68, 0, 0), V(0.22, 2.51, 2.51), b.light, M.Neon)
		G.round(m, t * C(d * 0.79, 0, 0), V(0.27, 1.92, 1.92), b.crest, M.Metal)
		G.round(m, t * C(d * 0.96, 0, 0), V(0.13, 0.97, 0.97), b.shade, M.Metal)
		G.rod(m, t.Position, (f * C(d, 1.84, z * 1.35)).Position, 0.58, steel, M.Metal)
	end
	G.wedge(m, f * C(1.99 * d, 1.44, -1.26) * A(0, -d * 0.18, -d * 0.45), V(1.26, 1.27, 6.3), b.crest, M.Metal)
	G.wedge(m, f * C(1.69 * d, 2.37, 1.64) * A(0.11, 0, -d * 0.32), V(0.62, 2.83, 4), b.shade, M.Metal)
	G.wedge(m, f * C(1.91 * d, 2.56, 1.64) * A(0.11, 0, -d * 0.32), V(0.49, 2.79, 3.8), b.body)
end
function giga.Tide(m, f, b, s)
	local bridge = f * C(s * 2.87, 1.2, 0) * A(-0.05, -s * 0.145, s * 0.07)
	G.rod(m, f * V(s * 0.68, 1.21, -1.43), bridge * V(0, 0.37, -1.1), 0.72, steel, M.Metal)
	G.orb(m, bridge, V(1.71, 1.64, 10.34), b.body, M.Metal)
	G.orb(m, bridge * C(0, -0.52, 0), V(1.53, 0.87, 9.45), b.shade, M.Metal)
	G.orb(m, bridge * C(0, 0.19, -2.75), V(1.59, 1.01, 4.88), b.crest, M.Metal)
	G.orb(m, bridge * C(0, 0.34, -3.53), V(1.11, 0.91, 3.24), b.light, M.Neon)
	for j = 0, 2 do
		G.orb(
			m,
			bridge * C(0.45 * j * s, 1.24 + j * 0.34, 1.26 + j * 0.67) * A(-0.66, s * 0.17, -s * 0.28),
			V(0.51, 1.02, 3.97),
			if j == 1 then b.body else b.crest,
			M.Glass
		)
	end
	G.wedge(m, f * C(s * 1.86, 1.58, 0.71) * A(0.07, -s * 0.37, s * 0.07), V(2.73, 0.53, 6.32), b.belly, M.Metal)
	nacelle(m, bridge * C(0, 0, 3.81), b, s, 0.68)
end
function giga.Anvil(m, f, b, s)
	local tread = f * C(s * 2.61, 1.24, 0)
	G.box(m, tread, V(2.51, 2.1, 7.71), b.shade, M.DiamondPlate)
	for i = -1, 1 do
		local t = tread * C(0, 0, i * 2.63)
		G.round(m, t, V(2.66, 2.52, 2.52), "21243A", M.Rubber)
		G.round(m, t * C(s * 1.33, 0, 0), V(0.28, 2.02, 2.02), b.crest, M.Metal)
		G.round(m, t * C(s * 1.54, 0, 0), V(0.24, 1.39, 1.39), b.shade, M.Metal)
		G.round(m, t * C(s * 1.69, 0, 0), V(0.21, 0.62, 0.62), b.light, M.Neon)
	end
	G.wedge(m, tread * C(0, 1.51, 0), V(2.82, 0.96, 7.99), b.body, M.Metal)
	G.box(m, tread * C(0, 1.13, -0.08), V(2.83, 0.28, 8.02), b.crest, M.Metal)
	G.wedge(m, tread * C(-s * 0.75, 0, -3.66) * A(0.13, s * 0.23, 0.14 * s), V(2.04, 1.88, 3.65), steel, M.Metal)
	G.box(m, tread * C(s * 0.59, 0.25, -3.98), V(1.02, 0.68, 0.49), b.light, M.Neon)
	G.box(m, tread * C(-s * 0.11, 1.27, 1.92) * A(0.28, 0, -s * 0.63), V(1.52, 3.81, 2.94), b.shade, M.Metal)
end
function giga.Gale(m, f, b, s)
	G.wedge(m, f * C(s * 2.77, 1.54, 0.23) * A(0.1, s * 0.46, -s * 0.07), V(4.14, 0.83, 4.93), b.body, M.Metal)
	G.wedge(m, f * C(s * 2.98, 1.49, -0.07) * A(0.1, s * 0.46, -s * 0.07), V(4.18, 0.53, 5.26), b.crest, M.Metal)
	local blade = f * C(s * 2.51, 1.62, 0.26)
	G.ring(m, blade * A(1.57, 0, 0), 1.96, 0.32, 0.52, 12, b.shade, M.Metal)
	G.ring(m, blade * C(0, 0.2, 0) * A(1.57, 0, 0), 1.75, 0.11, 0.12, 12, b.light, M.Neon)
	for j = 0, 3 do
		G.box(m, blade * C(0, 0.34, 0) * A(0.13, j * math.pi / 4, 0.19), V(3.43, 0.1, 0.36), steel, M.Metal)
	end
	G.orb(m, blade * C(0, 0.46, 0), V(0.92, 0.83, 0.92), b.crest, M.Metal)
	for j = 0, 2 do
		G.wedge(
			m,
			f * C(s * (4.93 - j * 0.44), 1.62, 1.43 + j * 0.86) * A(0.45, s * 0.23, -s * 0.49),
			V(1.11, 1.28, 3.41),
			if j == 1 then b.crest else b.belly,
			M.Metal
		)
	end
	nacelle(m, f * C(s * 1.44, 1.44, 2.74), b, s, 0.63)
end
local function hinge(parts, parent, f, d)
	local pivot = C(d * 1.32, 1.61, 0)
	local wing = G.rig(parent, if d < 0 then "Port" else "Starboard", f * pivot)
	table.insert(parts, { model = wing, pivot = pivot, side = d })
	return wing
end
local function buildGiga(parent, f, b, paint, parts)
	local m = G.rig(parent, b.family, f)
	G.orb(m, f * C(0, 1.31, 0), V(3.12, 2.06, 7.49), paint, M.Metal)
	G.wedge(m, f * C(0, 1.34, -2.58), V(1.89, 1.21, 5.05), b.shade, M.Metal)
	G.orb(m, f * C(0, 1.65, -3.01), V(1.04, 0.66, 2.7), b.light, M.Neon)
	G.orb(m, f * C(0, 2.13, 0.06), V(2.67, 1.23, 3.87), b.shade, M.Glass)
	G.ring(m, f * C(0, 1.46, 3.32), 1.26, 0.32, 0.53, 10, steel, M.Metal)
	G.orb(m, f * C(0, 1.46, 3.48), V(2, 2, 0.63), b.light, M.Neon)
	for _, d in { -1, 1 } do
		giga[b.family](hinge(parts, m, f, d), f, b, d)
	end
	return m
end
local function megaCrest(parent, f, b, parts)
	for _, dir in { -1, 1 } do
		local m = hinge(parts, parent, f, dir)
		if b.shape == "newt" then
			for j = -1, 1 do
				G.orb(
					m,
					f * C(dir * (2.52 + 0.33 * j), 2.31, -0.68 + j * 0.53) * A(-0.63, 0.12, -dir * 0.46),
					V(0.38, 1.01, 3.9),
					if j == 0 then b.light else b.crest,
					M.Glass
				)
			end
		elseif b.shape == "beetle" then
			local t = f * C(dir * 2.86, 2.26, -0.78) * A(0.59, dir * 0.22, -dir * 0.34)
			G.box(m, t, V(1.23, 1.63, 3.44), b.shade, M.Metal)
			G.wedge(m, t * C(0, 1.02, -0.26), V(0.81, 1.21, 3.57), b.crest, M.Metal)
			G.box(m, t * C(0, 0.13, -1.7), V(1, 0.51, 0.4), b.light, M.Neon)
		elseif b.shape == "falcon" then
			for j = 1, 3 do
				G.wedge(
					m,
					f
						* C(dir * (2.12 + j * 0.54), 2.04 + j * 0.16, -0.5 + j * 0.4)
						* A(0.24, -dir * 0.31, -dir * 0.23),
					V(0.96, 0.67, 3.62),
					if j == 1 then b.crest else b.belly,
					M.Metal
				)
			end
		elseif b.shape == "wolf" then
			for j = 1, 3 do
				G.wedge(
					m,
					f * C(dir * (2.2 + j * 0.31), 2.17, j * 0.68 - 2) * A(0.44, 0, -dir * 0.63),
					V(0.52, 1 + j * 0.43, 1.7),
					b.crest,
					M.Glass
				)
			end
		elseif b.shape == "dragon" then
			G.wedge(
				m,
				f * C(dir * 2.86, 2.57, -0.77) * A(0.26, 0, -dir * 1.01),
				V(0.51, 2.63, 3.12),
				b.crest,
				M.Metal
			)
			G.wedge(m, f * C(dir * 2.81, 2.45, -0.37) * A(0.16, 0, -dir * 1.1), V(0.34, 2.53, 3.27), b.shade)
		else
			G.box(
				m,
				f * C(2.36 * dir, 2.69, -0.11) * A(0.53, 0, dir * 0.42),
				V(0.51, 2.25, 0.55),
				b.shade,
				M.Metal
			)
			G.wedge(
				m,
				f * C(2.02 * dir, 3.48, 0.41) * A(0.56, 0, -dir * 0.31),
				V(0.34, 1.75, 1.07),
				b.crest,
				M.Metal
			)
		end
	end
end
function Morph.create(parent, entry, cf, form, detail, cosmetics, quality)
	if Rig.supported(entry.beast) then
		return Rig.create(parent, entry, cf, form, detail and quality ~= 1, cosmetics, nil, 1, quality)
	end
	local b = Bestiary[entry.beast]
	local options = cosmetics or Finish.resolve(entry.look or {})
	local m = G.rig(parent, entry.beast .. "_F" .. form, cf)
	local self = { model = m, entry = entry, form = form, b = b, detail = detail, panels = {} }
	self.trail = options.trail
	local paint = options.paint or Cars[entry.car].paint
	if form == 4 then
		self.actor = Creature.create(m, b.id, cf, 1.16, "Z", detail, options.skin)
	elseif form == 3 then
		self.giga = buildGiga(m, cf, b, paint, self.panels)
		self.seat = C(0, 2.28, 0.13)
	elseif form <= 2 then
		self.kart = Chassis.create(m, entry, cf, {
			detail = detail,
			form = form,
			paint = paint,
			accent = options.flame or b.light,
			trim = options.trim,
			hub = options.hub,
			decal = options.decal,
		})
		self.seat = C(0, 1.85, 0.2)
		if form == 2 then
			megaCrest(self.kart.model, cf, b, self.panels)
		end
	end
	if self.seat then
		self.actor = Creature.create(
			m,
			b.id,
			cf * self.seat,
			if form == 3 then 0.91 else 0.74,
			"Driver",
			detail,
			options.skin
		)
	end
	self.field = G.orb(m, cf * C(0, 2.9, 0), V(9.8, 8.3, 10.8), b.light, M.ForceField)
	self.field.Transparency = 1
	return self
end
function Morph.pose(self, cf, c, time, close)
	if self.byName then
		Motion.race(self, cf, c, time, close)
		return
	end
	local t = math.clamp(c.anim or 0, 0, 1)
	local lift = math.sin(t * math.pi)
	local fold = math.clamp((t - 0.27) / 0.67, 0, 1)
	fold = fold * fold * (3 - 2 * fold)
	local at = cf * C(0, (if self.form == 4 then 1.52 else 0.65) * lift, 0)
	local mount = at
	self.model:PivotTo(at)
	if self.kart then
		mount = at * A(-lift * 0.07, 0, 0)
		Chassis.pose(self.kart, mount, c, time, close, fold)
	elseif self.giga then
		mount = at * C(0, 0.19 + 0.19 * math.sin(time * 5), 0) * A(0.14 * fold, 0, -c.wheel * 0.11)
		self.giga:PivotTo(mount)
	end
	if close or self.opening then
		local sweep = if self.form == 3 then 1.06 else 0.64
		local brake = math.clamp(c.wheel, -1, 1) * 0.06
		for _, panel in self.panels do
			local d = panel.side
			local x = d * math.sin(fold * math.pi) * 0.48
			panel.model:PivotTo(
				mount
					* panel.pivot
					* C(x, fold * 0.49, fold * 1.24)
					* A(fold * 0.28, -d * fold * sweep, d * fold * 0.81 + brake)
			)
		end
		self.opening = fold > 0
	end
	local action = if c.finish then "Joy" elseif c.impact > 0 then "Surprise" elseif c.v > 5 then "Run" else "Idle"
	Creature.pose(
		self.actor,
		mount * (self.seat or C()),
		time,
		action,
		c.v,
		close,
		if self.form == 4 then t else 0
	)
	self.field.Transparency = if c.primed
		then 0.45
		elseif c.shield > 0 or t > 0.08 then 0.62
		elseif c.effect > 0 then 0.77
		else 1
	if self.field.Transparency < 1 then
		self.field.Color = G.color(if c.primed then "FF5927" else self.b.light)
	end
end
return Morph
