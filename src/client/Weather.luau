-- World-space rain, tiled in front of the camera. The same pool is reused
-- across cuts. Only tiles outside the walls and the canopy can produce rain.
local Shared = game.ReplicatedStorage.Shared
local Build = require(Shared.Build)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Weather = {}
Weather.__index = Weather
local hidden = CF(0, -120, 0)
local tilt = A(0.036, 0, -0.108)
local function frac(x)
	return x - math.floor(x)
end
function Weather.new(parent)
	local b = Build.new(parent):section("Rain", 0, 0, 0)
	local self = setmetatable({ parts = {}, frames = {}, seeds = {}, rings = {}, elapsed = 0 }, Weather)
	for i = 1, 112 do
		local r = frac(i * 0.61803399)
		local p =
			b:box("Rain", 0, -120, 0, 0.024, 0.52 + r * 0.78, 0.024, "ACBCC2", Enum.Material.SmoothPlastic)
		p.Transparency = 0.45 + 0.35 * frac(i * 0.177)
		self.seeds[i] = {
			x = frac(i * 0.754877666) * 49,
			z = frac(i * 0.569840296) * 49,
			h = r * 23,
			speed = 28 + frac(i * 0.317) * 15,
		}
		self.parts[i] = p
		self.frames[i] = hidden
	end
	-- Specular ripples on the wet patches. Never a collider.
	for i, p in
		{ { -21.5, 49 }, { -2, 36 }, { 7, 54 }, { 29, 36 }, { -31, 37 }, { 1, -49 }, { -46, 6 }, { 42, 14 } }
	do
		local ring = b:round("Ripple", p[1], -0.181, p[2], 0.5, 0.016, "8A9FAA")
		ring.Transparency = 1
		table.insert(self.rings, { part = ring, offset = i * 0.237 })
	end
	return self
end
function Weather:step(dt, now, cam, intensity, low)
	self.elapsed += dt
	if self.elapsed < (if low then 1 / 17 else 1 / 31) then
		return
	end
	self.elapsed = 0
	local origin = cam.CFrame.Position
	local zone = origin + cam.CFrame.LookVector * 14
	local count = math.floor(math.min(112, (if low then 33 else 92) * intensity))
	local active = math.abs(zone.X) > 14 or zone.Z > 8 or zone.Z < -19
	if not active then
		count = 0
	end
	if count > 0 or self.count ~= count then
		local t = now % 3600
		for i, p in self.seeds do
			if i > count then
				self.frames[i] = hidden
				continue
			end
			local x = zone.X + (p.x - t * 3.5 - zone.X + 24.5) % 49 - 24.5
			local z = zone.Z + (p.z - t * 1.25 - zone.Z + 24.5) % 49 - 24.5
			local y = 0.38 + (p.h - t * p.speed) % 23
			if
				(math.abs(x) < 38.85 and z < 32 and z > -40.84)
				or (math.abs(x + 13) < 4.61 and z < -44.69 and z > -68.5)
			then
				self.frames[i] = hidden
			else
				self.frames[i] = CF(x, y, z) * tilt
			end
		end
		workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
		self.count = count
	end
	for _, ring in self.rings do
		local p = ring.part
		if low or (p.CFrame.Position - origin).Magnitude > 26 then
			if p.Transparency < 1 then
				p.Transparency = 1
			end
		else
			local phase = (now * 1.58 + ring.offset) % 1
			local diameter = 0.19 + phase * 0.91
			p.Size = V(0.016, diameter, diameter)
			p.Transparency = 0.69 + 0.31 * phase
		end
	end
end
return Weather
