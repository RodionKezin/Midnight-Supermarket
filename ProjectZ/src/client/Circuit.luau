local Z = game:GetService("ReplicatedStorage").Z
local G = require(Z.Shared.Geometry)
local Track = require(Z.Shared.Track)
local Landscape = require(script.Parent.Landscape)
local Landmarks = require(script.Parent.Landmarks)
local Circuit = {}
local C, V, A = CFrame.new, Vector3.new, CFrame.Angles
local M = Enum.Material
local edge = { bridge = "6190AD", wet = "587091", wind = "556584", ice = "95CADD", tunnel = "444863" }
local function line(parent, track, origin, a, b, branch, quality)
	local w = Track.halfWidth(track, a, branch)
	local endWidth = Track.halfWidth(track, b, branch)
	local function pos(s, x, y)
		return origin + Track.position(track, s, x, y, branch)
	end
	local x1, x2, x3, x4 = pos(a, -w, 0), pos(a, w, 0), pos(b, -endWidth, 0), pos(b, endWidth, 0)
	local typeName = Track.surface(track, a)
	local col = track.config.style
	local shade = if branch
		then "99764B"
		elseif edge[typeName] then edge[typeName]
		elseif col == "Prism" then "3F4066"
		elseif col == "Crater" then "513C51"
		elseif col == "Canopy" then "366270"
		else "424B68"
	local material = if typeName == "ice" then M.Ice else M.Asphalt
	G.triangle(parent, x1, x2, x3, 0.82, shade, material)
	G.triangle(parent, x2, x4, x3, 0.82, shade, material)
	for _, dir in { -1, 1 } do
		local x = w * dir
		local stripe = math.floor(a / 22) % 2 == 0
		local tint = if col == "Prism"
			then (if stripe then "86DFE3" else "8558AB")
			elseif col == "Canopy" then (if stripe then "FFE194" else "22A399")
			else (if stripe then "F2D688" else "E55544")
		G.beam(parent, pos(a, x, 0.1), pos(b, endWidth * dir, 0.1), 1.6, 0.28, tint)
		if not branch and typeName ~= "bridge" and math.abs(Track.split(track, (a + b) * 0.5)) < 0.001 then
			G.beam(parent, pos(a, x + dir, 0.85), pos(b, x + dir, 0.85), 0.78, 1.45, "25314D", M.Metal)
			if quality >= 2 then
				G.rod(parent, pos(a, x + dir, 1.63), pos(b, x + dir, 1.63), 0.24, "BFDAE5", M.Metal)
			end
		end
	end
	if not branch and math.floor(a / 18) % 2 == 0 then
		for _, dir in { -1, 1 } do
			G.beam(
				parent,
				pos(a, w * dir * 0.33, 0.1),
				pos((a + b) * 0.5, w * dir * 0.33, 0.1),
				0.35,
				0.06,
				"E2E2CF"
			)
		end
	end
end
local function arch(parent, cf, w, finish)
	for _, dir in { -1, 1 } do
		local p = cf * C(dir * (w + 2), 0, 0)
		G.wedge(parent, p * C(0, 5, 0) * A(0, dir * 1.57, 0), V(4, 14, 6), "C24D36")
		G.box(parent, p * C(0, 8.6, 0) * A(0, 0, dir * 0.14), V(2, 19, 2), "F1D6A5", M.Metal)
		G.orb(parent, p * C(-dir * 1.2, 18, 0), V(2, 4, 2), "F9AD3F", M.Metal)
	end
	G.box(parent, cf * C(0, 17.7, 0), V(2 * w + 5, 1, 2.2), "F8B93A", M.Metal)
	if finish then
		local crest = G.box(parent, cf * C(0, 16, 0), V(36, 5, 1.6), "203558")
		G.sign(crest, crest, "Z   /   GRAND   PRIX", "FBF2D1", nil, Enum.NormalId.Back)
		for idx = 1, 20 do
			for row = 1, 2 do
				G.box(
					parent,
					cf * C((idx - 10.5) * w / 10, 0.16, row * w / 10 - 4),
					V(w / 10, 0.12, w / 10),
					if (row + idx) % 2 == 0 then "EEEAD4" else "17233A"
				)
			end
		end
	end
end
function Circuit.build(parent, track, origin, quality)
	local model = G.group(parent, "Route_" .. track.config.id)
	local circuit = { model = model, events = {}, origin = origin, track = track }
	local function cf(s, x, h, b)
		return C(origin) * Track.frame(track, s, x, h, b)
	end
	local count = math.ceil(track.length / (if quality == 1 then 23 else 16))
	for i = 1, count do
		local a, b = track.length * (i - 1) / count, track.length * i / count
		line(model, track, origin, a, b, false, quality)
		local split = track.config.split
		if b > split.from * track.length and a < split.to * track.length then
			line(model, track, origin, a, b, true, quality)
		end
		if Track.surface(track, a) == "tunnel" then
			local t = cf((a + b) * 0.5, 0, 0)
			for _, dir in { -1, 1 } do
				G.box(model, t * C(dir * (track.width + 4), 7, 0), V(4, 19, b - a + 8), "263657", M.Slate)
				G.box(
					model,
					t * C(dir * (track.width - 1), 12, 0) * A(0, 0, -dir * 0.69),
					V(12, 1.4, 2.4),
					"9AA8B9",
					M.Metal
				)
				G.box(
					model,
					t * C(dir * 14, 16.7, 0),
					V(0.8, 0.24, 10),
					if track.config.style == "Prism" then "9FE9FF" else "FFF0A2",
					M.Neon
				)
			end
			G.box(model, t * C(0, 18, 0), V(track.width * 2 + 9, 2, b - a + 8), "364865", M.Slate)
		end
		if i % 3 == 0 then
			for _, dir in { -1, 1 } do
				local t = cf(a, dir * (track.width - 4), -1)
				if not Track.occupied(track, t.Position - origin, track.width + 7, true) then
					local h = math.max(8, t.Position.Y - origin.Y + 22)
					G.post(model, C(t.Position - V(0, h * 0.5, 0)), 4.8, h, "606783", M.Concrete)
				end
			end
		end
	end
	arch(model, cf(0, 0, 0), track.width, true)
	for idx, s in track.gates do
		if
			idx < #track.gates
			and idx % 3 == 0
			and math.abs(Track.split(track, s)) < 0.01
			and Track.surface(track, s) ~= "tunnel"
		then
			arch(model, cf(s, 0, 0), track.width, false)
		end
	end
	for i = 1, 12 do
		local t = cf(-6 - math.floor((i - 1) / 3) * 10, ((i - 1) % 3 - 1) * 10, 0.18)
		G.box(model, t * C(0, 0, -3.8), V(7, 0.08, 0.4), "E9E5C8")
	end
	for i, e in track.config.events do
		local kind = e[3]
		local loc = cf(e[1] * track.length, e[2] * track.width, 0)
		local moving = G.rig(model, kind, loc)
		if kind == "cell" then
			G.ring(moving, loc * C(0, 3, 0), 3, 0.45, 0.68, 10, "F6C65A", M.Metal)
			G.box(moving, loc * C(0, 3, 0) * A(0, 0, 0.785), V(2, 2, 0.55), "81F3F0", M.Neon)
			G.orb(moving, loc * C(0, 3, 0), V(1.45, 1.45, 1), "FFF0A7", M.Neon)
		elseif kind == "ramp" then
			G.wedge(moving, loc * C(0, 1.13, 7) * A(0, math.pi, 0), V(17, 2.42, 14), "EA6938", M.DiamondPlate)
			for _, d in { -1, 1 } do
				G.wedge(moving, loc * C(7 * d, 1.28, 7) * A(0, math.pi, 0), V(1.2, 2.52, 14), "F4CA4F")
			end
		elseif kind == "crate" then
			G.box(moving, loc * C(0, 1.85, 0), V(4, 3.7, 4), "AA613C", M.WoodPlanks)
			for _, d in { -1, 1 } do
				G.box(moving, loc * C(0, 1.85, 2.08) * A(0, 0, d * 0.78), V(4.9, 0.55, 0.25), "EDD298")
			end
		elseif kind == "bar" then
			G.box(moving, loc * C(0, 1.4, 0), V(7, 2.8, 1.8), "D34337", M.Metal)
			for k = -1, 1 do
				G.box(moving, loc * C(k * 2, 1.4, 1) * A(0, 0, -0.36), V(0.9, 2.5, 0.2), "FEF1DC")
			end
		elseif kind == "hint" then
			local sign = G.box(moving, loc * C(0, 6, 0), V(9, 2, 0.4), "24314A")
			G.sign(
				sign,
				sign,
				if track.config.split.side > 0 then "Z    >>" else "<<    Z",
				"FFD456",
				nil,
				Enum.NormalId.Back
			)
			circuit.hint = sign
		end
		circuit.events[i] = { part = moving, home = loc, event = e }
	end
	Landscape.build(circuit, quality)
	Landmarks.build(circuit, model, quality)
	return circuit
end
function Circuit.update(o, time, broken, lap)
	local t = o.track
	Landmarks.step(o, time)
	for i, obj in o.events do
		local e = obj.event
		if e[3] == "bar" then
			local x = Track.obstacle(e, time, t)
			obj.part:PivotTo(C(o.origin) * Track.frame(t, e[1] * t.length, x, 0))
		elseif e[3] == "crate" then
			local gone = bit32.extract(broken, i - 1) == 1
			if obj.gone ~= gone then
				obj.gone = gone
				obj.part:PivotTo(if gone then obj.home * C(0, -100, 0) else obj.home)
			end
		elseif e[3] == "cell" then
			obj.part:PivotTo(
				obj.home * C(0, math.sin(time * 3 + i) * 0.35, 0) * A(0, math.sin(time * 2 + i) * 0.36, 0)
			)
		end
	end
	if o.hint then
		o.hint.Color = G.color(if Track.open(lap) then "008573" else "A5393A")
	end
end
return Circuit
