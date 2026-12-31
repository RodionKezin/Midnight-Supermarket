local Z = game:GetService("ReplicatedStorage").Z
local G = require(Z.Shared.Geometry)
local Arch = require(Z.Shared.Architecture)
local Track = require(Z.Shared.Track)
local Landscape = {}
local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local M = Enum.Material
local function safe(t, q, r)
	return not Track.occupied(t, q, r, false)
end
local function routeDetails(m, t, origin, quality)
	local count = math.floor(t.length / 59)
	local volcanic = t.config.region == "Frontier"
	for i = 1, count do
		local s = i / count * t.length
		local p = Track.at(t, s)
		local sign = if p.turn > 0 then -1 else 1
		local d = Track.frame(t, s, sign * (t.width + 3), 0)
		local f = C(origin + d.Position) * A(0, math.atan2(-p.dx, -p.dz), 0)
		if math.abs(Track.split(t, s)) > 0.01 or Track.surface(t, s) == "tunnel" then
			continue
		end
		if math.abs(p.turn) > 0.005 then
			local board = f * C(sign * 2, 3.2, 0) * A(0, -sign * 0.81, 0)
			G.box(m, board, V(10, 5.7, 0.63), "192738", M.Metal)
			for _, offset in { -1, 1 } do
				for _, dir in { -1, 1 } do
					G.box(
						m,
						board * C(1.95 * offset, dir, 0.39) * A(0, 0, -dir * sign * 0.73),
						V(1.05, 3.37, 0.23),
						"FFD24C",
						M.Neon
					)
				end
			end
		else
			local pole = f * C(sign * 1.3, 6.8, 0)
			G.post(m, pole, 0.5, 13.7, "F3DFA0", M.Metal)
			G.box(m, pole * C(0, 2, 2.3), V(0.31, 7.33, 4.5), if i % 2 == 0 then "E04438" else "215385")
			G.box(m, pole * C(0, -0.68, 2.3), V(0.34, 0.61, 4.52), "FDE09B")
			G.orb(m, pole * C(0, 7.2, 0), V(1.7, 1.7, 1.7), "F7D57B", M.Metal)
		end
		if i % 4 == 0 and quality > 1 and math.abs(p.turn) < 0.008 then
			local loc = Track.position(t, s, sign * (t.width + 28), -4)
			if safe(t, loc, t.width + 16) then
				local side = C(origin + loc) * A(0, math.atan2(-p.dx, -p.dz) + math.pi * 0.5 * sign, 0)
				Arch.stand(m, side, 1.34, if quality == 3 then 2 else 1)
			end
		elseif quality > 1 and not volcanic and i % 3 == 1 then
			for _, side in { -1, 1 } do
				local at = Track.position(t, s, side * (t.width + 13), -10)
				if safe(t, at, t.width + 6) then
					G.post(m, C(origin + at - V(0, 45, 0)), 16, 90, "79718A", M.Brick)
					G.post(m, C(origin + at), 19, 3, "D8BA8F", M.Sandstone)
					Arch.cypress(m, C(origin + at), 2.35, i % 4 + 1)
				end
			end
		end
	end
end
function Landscape.build(circuit, quality)
	local origin, t = circuit.origin, circuit.track
	local m = G.group(circuit.model, "Backdrops")
	local volcanic = t.config.region == "Frontier"
	local mine = t.config.style == "Prism"
	local peaks = if mine then "353259" elseif volcanic then "663B49" else "7389AF"
	G.box(
		m,
		C(origin - V(0, 23, 0)),
		V(2850, 3, 2850),
		if mine then "315372" elseif volcanic then "D95E35" else "4888AE",
		if volcanic and not mine then M.Neon else M.Glass
	)
	local center = C(origin)
	-- A continuous irregular ridge, with two facing bands and a second skyline.
	for layer = 1, 2 do
		local count = if layer == 1 then 42 else 31
		local function at(i)
			i %= count
			local phi = i / count * math.pi * 2 + 0.23 * layer
			local radius = 675 + 164 * layer + 39 * math.sin(i * 2.61)
			local height = 60 + layer * 53 + math.sin(i * 5.6) * 37 + (i % 3) * 47 + math.cos(i * 4) * 62
			local function point(r, y, spin)
				return origin + V(math.cos(phi + spin) * r, y, math.sin(phi + spin) * r)
			end
			return point(radius - 153, -64, 0), point(radius, height, 0.038), point(radius + 60, -38, 0.062)
		end
		for i = 0, count - 1 do
			local a, b, c = at(i)
			local d, e, f = at(i + 1)
			local col = if layer == 2
				then (if mine then "574589" elseif volcanic then "985D5B" else "92A5BE")
				elseif i % 3 == 0 then peaks
				else (if mine then "46587A" elseif volcanic then "794050" else "577F86")
			G.triangle(m, a, b, d, 1, col, M.Rock)
			G.triangle(m, d, e, b, 1, col, M.Rock)
			if layer == 1 then
				G.triangle(m, b, c, f, 1, peaks, M.Rock)
				G.triangle(m, b, e, f, 1, peaks, M.Rock)
			end
		end
	end
	if t.config.style == "Banners" then
		Arch.palace(m, center * C(0, -0.2, 0), 2.46, quality)
		G.post(m, center * C(0, -12.5, 0), 263, 23, "646584", M.Slate)
		Arch.crown(m, center * C(0, 223, 0) * A(0.21, 1.23, 0.3), 2.21)
	end
	for j = 0, math.floor(t.length / (if quality == 1 then 102 else 68)) - 1 do
		local s = j * (if quality == 1 then 102 else 68) + 0.143 * t.length
		local side = if j % 3 == 1 then 1 else -1
		local p = Track.position(t, s, side * (83 + j % 4 * 8), -38)
		if mine or not safe(t, p, 74) or (not volcanic and p.X ^ 2 + p.Z ^ 2 < 145 ^ 2) then
			continue
		end
		local h = if volcanic then -17 else p.Y + 11
		local f = C(origin + V(p.X, h, p.Z)) * A(0, j * 0.69, 0)
		if volcanic then
			Arch.spire(m, f, 6 + j % 5, "553C4A")
			G.wedge(m, f * C(0, 11, 12) * A(0.14, 0, 0.19), V(22, 74, 16), "A15236", M.Rock)
		else
			G.post(m, f * C(0, -48, 0), 69, 96, "817681", M.Brick)
			G.post(m, f, 74, 3, "CFB594", M.Sandstone)
			if j % 3 == 0 then
				Arch.house(m, f, 2.17, if j % 2 == 0 then "2F7D86" else "AE554D", false, quality == 3)
			else
				Arch.bell(m, f, 1.43 + 0.35 * (j % 4), if j % 2 == 0 then "A1524D" else "2D7890", quality == 3)
			end
			if quality >= 2 then
				Arch.cypress(m, f * C(22, 1, 0), 2.55, j % 4 + 1)
			end
		end
	end
	routeDetails(m, t, origin, quality)
end
return Landscape
