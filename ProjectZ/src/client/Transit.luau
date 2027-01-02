-- Local decoration. The two cars share a cable and counterbalance one another.
local Z = game:GetService("ReplicatedStorage").Z
local Atlas = require(Z.Config.Atlas)
local G = require(Z.Shared.Geometry)
local Arch = require(Z.Shared.Architecture)
local Transit = {}
local C, V, A = CFrame.new, Vector3.new, CFrame.Angles
local M = Enum.Material
local ink, gold, cream = "233651", "EAA641", "FFE1A4"

local function skyline(scene, center, hot, q)
	local n = if q == 1 then 10 elseif q == 2 then 17 else 23
	local stone = if hot then "693953" else "566E90"
	local edge = if hot then "8C4746" else "719799"
	for i = 1, n do
		local bearing = 2 * math.pi * i / n
		if hot and math.cos(bearing) > 0.87 then
			continue
		end
		local f = C(center) * A(0, bearing, 0) * C(0, -53, -255 - 11 * (i % 4))
		local scale = 3.1 + (i * 13 % 7) * 0.92
		Arch.spire(scene, f, scale, if i % 3 == 0 then edge else stone)
		if q >= 2 and i % 3 == 1 then
			local at = f * C(41, 0, -13)
			Arch.spire(scene, at, scale * 0.86, edge, if hot then "F87844" else nil)
		end
		if not hot and q > 1 and i % 5 == 3 then
			-- Outlying cliff villages.
			local head = f * C(-28, 47 + 21 * math.sin(i), 2)
			G.post(scene, head * C(0, -40, 0), 43, 80, stone, M.Rock)
			G.post(scene, head, 46, 2.32, "567D79", M.Grass)
			Arch.bell(scene, head, 1.32, "367183", false, false)
			Arch.cypress(scene, head * C(11, 0, 6), 2.3, 2)
			Arch.cypress(scene, head * C(11, 0, -5), 1.61, 1)
		end
	end
end
local function station(m, f, height, tint)
	G.post(m, f * C(0, -height / 2, 0), 2.32, height, ink, M.Metal)
	G.post(m, f * C(0, 5 - height, 0), 4.22, 10, tint, M.Brick)
	G.box(m, f * C(0, 0.84, 0), V(21, 1.24, 4.22), tint, M.Metal)
	for _, side in { -1, 1 } do
		G.beam(m, f * V(0, -6, 0), f * V(side * 6, 0.76, 0), 0.77, 0.83, ink, M.Metal)
		G.round(m, f * C(7 * side, 0.82, 0), V(1.93, 2.21, 2.21), gold, M.Metal)
		G.box(m, f * C(side * 9, 1.68, 0), V(0.88, 0.88, 2.2), "FFD679", M.Neon)
	end
end
local function car(m, f, hot, tint, detail)
	local rig = G.rig(m, if hot then "Ore" else "Coach", f)
	G.round(rig, f * C(0, 0.56, 0), V(1.12, 1.46, 1.46), ink, M.Metal)
	G.box(rig, f * C(0, -1.62, 0), V(0.48, 4.12, 0.6), gold, M.Metal)
	G.box(rig, f * C(0, -8.7, 0), V(6.44, 1.53, 10.6), tint, M.Metal)
	G.box(rig, f * C(0, -9.52, 0), V(5.65, 0.68, 9.6), ink, M.Metal)
	if hot then
		G.box(rig, f * C(0, -7.39, 0), V(7.8, 1.48, 11.8), ink, M.Metal)
		G.box(rig, f * C(0, -6.76, 0), V(7.94, 0.37, 11.9), gold, M.Metal)
		for i = 1, 5 do
			local a = f * A(0, i * 1.26, 0) * C(0, -5.64, 2.32) * A(0.38, 0, 0.3)
			G.wedge(rig, a, V(2.33, 3.88 + i % 3, 2.87), if i % 2 == 0 then "C366CC" else "F49F4A", M.Glass)
		end
		for _, s in { -1, 1 } do
			G.beam(rig, f * V(0, -1.6, 0), f * V(3.65 * s, -7.94, 0), 0.5, 0.5, tint, M.Metal)
		end
	else
		G.box(rig, f * C(0, -5.81, 0), V(6.18, 4.38, 10.15), "184261", M.Glass)
		G.box(rig, f * C(0, -3.74, 0), V(7, 0.76, 11.21), tint, M.Metal)
		G.box(rig, f * C(0, -4.11, 0), V(7.02, 0.23, 11.26), gold, M.Metal)
		for _, s in { -1, 1 } do
			G.box(rig, f * C(0, -7.44, 5.13 * s), V(3.18, 0.47, 0.25), "FFDC9A", M.Neon)
			if detail then
				for j = -1, 1 do
					G.box(rig, f * C(s * 3.1, -5.81, j * 4.92), V(0.34, 4.02, 0.45), cream, M.Metal)
				end
				G.box(rig, f * C(s * 3.14, -7.83, 0), V(0.22, 0.53, 10.35), cream, M.Metal)
			end
		end
	end
	return rig
end
local function carriage(line, side, time)
	local phase = (math.sin(time * 0.135 + 0.61) * side + 1) * 0.5
	-- Stop just short of the return wheels. The hanger pivots at the cable.
	return line.axis
		* C(7 * side, 0, -8 - phase * (line.span - 16))
		* A(0.023 * math.sin(time * 1.45 + side), 0, 0.024 * math.sin(time * 1.1))
end
function Transit.build(parent, region, quality)
	local center = Atlas.regions[region].center
	local hot = region == "Frontier"
	local scene = G.group(nil, "Skyline")
	skyline(scene, center, hot, quality)
	local line = { model = scene, region = region, quality = quality, cars = {}, time = 0, nextMove = 0 }
	if quality > 1 then
		local start = center + (if hot then V(-123, 51, 79) else V(128, 42, -90))
		local finish = center + (if hot then V(-90, 51, -119) else V(118, 42, 123))
		local tint = if hot then "AC5741" else "24757F"
		local axis = CFrame.lookAt(start, finish)
		local span = (finish - start).Magnitude
		line.axis, line.span = axis, span
		station(scene, axis, start.Y, tint)
		station(scene, axis * C(0, 0, -span), finish.Y, tint)
		for _, s in { -1, 1 } do
			G.rod(scene, axis * V(7 * s, 0, 0), axis * V(7 * s, 0, -span), 0.34, ink, M.Metal)
			local vehicle = car(scene, carriage(line, s, 0), hot, tint, quality == 3)
			table.insert(line.cars, { model = vehicle, side = s })
		end
	end
	scene.Parent = parent
	return line
end
function Transit.step(line, dt)
	if #line.cars == 0 then
		return
	end
	line.time += dt
	if line.time < line.nextMove then
		return
	end
	line.nextMove = line.time + 1 / (if line.quality == 2 then 20 else 30)
	for _, carriageModel in line.cars do
		carriageModel.model:PivotTo(carriage(line, carriageModel.side, line.time))
	end
end
return Transit
