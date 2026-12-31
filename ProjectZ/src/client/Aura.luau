-- A single rising ribbon per viewed racer. Geometry is reused across upgrades and cameras.
local G = require(game:GetService("ReplicatedStorage").Z.Shared.Geometry)
local C, V, A = CFrame.new, Vector3.new, CFrame.Angles
local Aura = {}
local function make(scene, quality)
	local parts = {}
	for i = 1, (if quality == 1 then 6 elseif quality == 2 then 12 else 18) do
		local shard = G.wedge(scene.model, C(), V(0.2, 0.4, 2), "FFF5CE", Enum.Material.Neon)
		shard.Transparency = 1
		table.insert(parts, shard)
	end
	scene.shards = parts
end
function Aura.draw(scene, rig, car, settings)
	local t = math.clamp(car.anim, 0, 1)
	local z = car.form == 4
	local show = rig and car.form > 1 and t > 0 and settings.flash and not car.out and not car.finish
	if not show then
		if scene.lit then
			for _, part in scene.shards do
				part.Transparency = 1
			end
			scene.lit = false
		end
		return
	end
	if not scene.shards then
		make(scene, settings.quality)
	end
	scene.lit = true
	local at = rig.model.PrimaryPart.CFrame
	local motion = rig.b.motion
	local curl = math.sin(math.pi * t)
	local count = #scene.shards
	local spin = if motion == "skate" or motion == "sail" then -1 else 1
	local rise = if motion == "soar" or motion == "sail" then 1.33 elseif motion == "roll" then 0.68 else 1
	for i, part in scene.shards do
		local trail = (i - 1) / count
		local phi = trail * math.pi * 2 + spin * (1 - t) * 5.9
		local wave = math.sin((trail * 3 + t) * math.pi * 2)
		local y = (1 - t) * (if z then 7.3 else 4.3) * rise + wave * 0.66 + 0.4
		local radius = (if z then 5.4 else 4.2) + curl * 1.36 + wave * 0.31
		local tilt = if motion == "pulse" then wave * 0.54 elseif motion == "surf" then -0.44 else -0.15
		part.CFrame = at * A(0, phi, 0) * C(radius, y, 0) * A(tilt, 0, 0.28 * spin)
		part.Size = V(0.09 + 0.1 * curl, 0.14 + 0.34 * curl, 1.12 + curl * (if z then 2.45 else 1.35))
		part.Color = G.color(if i % 3 == 0 then "FFF0C6" elseif i % 2 == 0 then rig.b.crest else rig.b.light)
		part.Transparency = 1 - curl * 0.81
	end
end
return Aura
