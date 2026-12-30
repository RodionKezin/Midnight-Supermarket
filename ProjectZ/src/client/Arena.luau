-- The title shot, turntable and awards ceremony share one reusable stadium set.
local Z = game:GetService("ReplicatedStorage").Z
local G = require(Z.Shared.Geometry)
local Arch = require(Z.Shared.Architecture)
local Pilots = require(Z.Shared.Pilots)
local Morph = require(script.Parent.Morph)
local Arena = {}
local C, V, A = CFrame.new, Vector3.new, CFrame.Angles
local M = Enum.Material
local pi = math.pi
local base = C(0, 1650, 0)
local dark, cream, gold = "20304E", "F4D8A4", "FFBD42"
function Arena.ringFrame(theta, radius)
	return base * A(0, theta, 0) * C(0, 0, -radius) * A(0, pi / 2, 0)
end
function Arena.build(parent, quality)
	local model = G.group(parent, "Dawn Coliseum")
	local arena = { model = model, base = base, runners = {}, sparks = {} }
	G.post(model, base * C(0, -3.05, 0), 267, 4, "415475", M.Asphalt)
	G.post(model, base * C(0, -1.08, 0), 166, 0.11, gold, M.Metal)
	G.post(model, base * C(0, -1.03, 0), 164, 0.13, "465673", M.Asphalt)
	G.post(model, base * C(0, -0.96, 0), 123, 0.07, cream)
	G.post(model, base * C(0, -0.9, 0), 121, 0.11, "374864")
	G.post(model, base * C(0, -0.92, 0), 68, 0.21, "252D48")
	for i = 1, 24 do
		local f = base * A(0, i * pi / 12, 0)
		G.box(model, f * C(0, -0.91, -72), V(9, 0.085, 0.56), cream)
		if i % 2 == 1 then
			local stand = f * C(0, -2, -109) * A(0, pi, 0)
			Arch.stand(model, stand, 1.35, if quality > 1 then 2 else 1)
			G.box(model, stand * C(0, 5, -15.3), V(54, 6, 1), if i % 4 == 1 then "D2553E" else "268397")
			local flag = G.box(model, stand * C(0, 5, -16), V(27, 4, 0.4), dark)
			G.sign(flag, flag, "Z   /   LEGENDS", cream)
		else
			Arch.bell(model, f * C(0, 0, -125), 1.57, if i % 4 == 0 then "277B89" else "BD5243", quality == 3)
			for _, d in { -1, 1 } do
				G.post(model, f * C(d * 12, 21, -121), 1.12, 44, gold, M.Metal)
				G.box(model, f * C(d * 12, 34, -119), V(7.1, 16, 0.65), if i % 4 == 0 then "ED5543" else "405F98")
				G.box(model, f * C(d * 12, 28, -118.64), V(7.13, 1, 0.55), cream)
			end
		end
	end
	for i = 1, 3 do
		local r = 16.5 - i * 2.15
		G.post(model, base * C(0, -0.84 + 0.19 * i, 0), r, 0.19, if i == 2 then gold else dark, M.Metal)
	end
	G.post(model, base * C(0, -0.094, 0), 10.7, 0.17, "445C76", M.Metal)
	for i = 1, 24 do
		local f = base * A(0, i * pi / 12, 0)
		G.box(model, f * C(0, -0.198, -5.59), V(if i % 3 == 0 then 0.86 else 0.31, 0.11, 0.27), cream, M.Metal)
	end
	G.post(model, base * C(0, -0.03, 0), 8.9, 0.07, "506986", M.Metal)
	Arch.palace(model, base * C(154, 0, 175), 1.84, quality)
	Arch.crown(model, base * C(-42, 46, 117) * A(0.17, 0.19, 0.15), 1.16)
	for i = 1, if quality == 1 then 2 else 4 do
		local e = Pilots.entry(i, 0.82)
		local cf = Arena.ringFrame(i * 1.51, 68 + i * 2) * C(0, -0.83, 0)
		local c =
			{ entry = e, v = 62, impact = 0, boost = 1, s = 0, wheel = 0.23, anim = 0, shield = 0, effect = 0 }
		arena.runners[i] = { rig = Morph.create(model, e, cf, 1, false), car = c }
	end
	for i = 1, if quality == 1 then 8 else 31 do
		local color = ({ gold, "58C6CC", "F15B43" })[i % 3 + 1]
		arena.sparks[i] = G.box(model, base, V(0.09, 0.17, 0.021), color, M.Metal)
	end
	return arena
end
function Arena.animate(stage, time)
	for i, entry in stage.runners do
		local angle = i * 1.51 + time * (0.84 - i * 0.013)
		local cf = Arena.ringFrame(angle, 65 + i * 3.1) * C(0, -0.83, 0)
		entry.car.s = time * 62
		Morph.pose(entry.rig, cf, entry.car, time, false)
	end
	for i, p in stage.sparks do
		local t = time + i * 12.6
		p.CFrame = base
			* C(math.sin(i * 2.9) * 14 + math.cos(t), (i * 17.19 - time * 1.44) % 14, 6 * math.sin(i * 4.32) + 4)
			* A(t, t * 0.3, t * 0.58)
	end
end
return Arena
