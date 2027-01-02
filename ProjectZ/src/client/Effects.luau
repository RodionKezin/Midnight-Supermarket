local Lighting = game:GetService("Lighting")
local Z = game:GetService("ReplicatedStorage").Z
local Bestiary = require(Z.Config.Bestiary).byId
local G = require(Z.Shared.Geometry)
local Aura = require(script.Parent.Aura)
local FX = {}
local C, V, A = CFrame.new, Vector3.new, CFrame.Angles
local function post(kind, name)
	local item = Instance.new(kind)
	item.Name = name
	item.Parent = Lighting
	return item
end
local function attach(rig, quality)
	local core = rig.model.PrimaryPart
	local col = rig.trail or rig.b.light
	local straps = {}
	for _, d in { -1, 1 } do
		local left = Instance.new("Attachment")
		left.Position = V(d * 2.2, 0.73, 2.44)
		left.Parent = core
		local right = Instance.new("Attachment")
		right.Position = left.Position + V(d * 0.45, 0.42, 0)
		right.Parent = core
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = left, right
		trail.Lifetime = 0.23
		trail.Color = ColorSequence.new(G.color(col), G.color("FFF1C5"))
		trail.LightEmission = 0.58
		trail.FaceCamera = true
		trail.Enabled = false
		trail.Transparency = NumberSequence.new(0.22, 1)
		trail.Parent = core
		table.insert(straps, trail)
	end
	local stars = Instance.new("ParticleEmitter")
	stars.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	stars.Color = ColorSequence.new(G.color(col), G.color("FFEDB0"))
	stars.LightEmission = 0.72
	stars.Speed = NumberRange.new(7, 15)
	stars.Lifetime = NumberRange.new(0.21, 0.53)
	stars.SpreadAngle = Vector2.new(120, 120)
	stars.Size = NumberSequence.new(0.78, 0)
	stars.Transparency = NumberSequence.new(0.15, 1)
	stars.EmissionDirection = Enum.NormalId.Top
	stars.Rate = if quality == 1 then 8 else 21
	stars.Enabled = false
	stars.Parent = core
	return { stars = stars, straps = straps }
end
function FX.install(app)
	local bloom = post("BloomEffect", "Pearl")
	bloom.Threshold, bloom.Intensity, bloom.Size = 1.8, 0.14, 18
	local sun = post("SunRaysEffect", "Rays")
	sun.Intensity, sun.Spread = 0.031, 0.78
	local grade = post("ColorCorrectionEffect", "Ink")
	local haze = post("Atmosphere", "Dust")
	haze.Offset = 0.13
	local current = ""
	function app.effects(_dt)
		local r, p = app.race, app.p
		if not p then
			return
		end
		local q = p.settings.quality
		local storm = r and r.world.weather ~= "Clear"
		local course = r and r.track.config
		local mine = course and course.style == "Prism"
		local hot = (if course then course.region else app.hubActive and app.region) == "Frontier" and not mine
		local key = (if course then course.id else "Hub")
			.. tostring(hot)
			.. tostring(storm)
			.. q
			.. tostring(p.settings.flash)
		if current ~= key then
			current = key
			Lighting.ClockTime = if course then course.time elseif hot then 17.85 else 15.4
			Lighting.GlobalShadows = q > 1
			Lighting.ExposureCompensation = if storm then -0.32 elseif hot then -0.07 else 0.01
			Lighting.Brightness = if storm then 1.55 else 2.17
			grade.Contrast = 0.072
			grade.Saturation = if storm then -0.12 else 0.073
			grade.TintColor =
				G.color(if mine then "E7DFFF" elseif hot then "FFE4CC" elseif storm then "DCE9FF" else "FFF6E9")
			haze.Color =
				G.color(if mine then "B6C6FF" elseif hot then "FFD5BE" elseif storm then "A3B6D0" else "C5DFF1")
			haze.Decay = G.color(if mine then "593E8C" elseif hot then "AD4353" else "6987BA")
			haze.Haze = if storm then 2.42 else 1.16
			haze.Density = if storm then 0.355 else 0.247
			bloom.Enabled = q > 1 and p.settings.flash
			sun.Enabled = q == 3 and not storm
		end
		if not r then
			return
		end
		local car, rig = r.cars[r.view], r.rigs[r.view]
		if r.fxRig and r.fxRig ~= rig then
			local prev = r.fxRig.effects
			if prev then
				prev.stars.Enabled = false
				for _, trail in prev.straps do
					trail.Enabled = false
				end
			end
		end
		local changed = r.fxRig ~= rig
		r.fxRig = rig
		Aura.draw(r, rig, car, p.settings)
		if not rig or car.out or not rig.model.Parent then
			return
		end
		local active = rig.effects
		if not active then
			active = attach(rig, q)
			rig.effects = active
		end
		if changed and car.anim > 0 and p.settings.flash then
			active.stars:Emit(10 * q)
		end
		for _, trail in active.straps do
			trail.Enabled = car.boost > 0 or car.drifting or car.form == 4
		end
		active.stars.Enabled = p.settings.flash and (car.drifting or car.effect > 0)
		if not r.lines then
			r.lines = {}
			for i = 1, if q == 1 then 8 elseif q == 2 then 18 else 28 do
				local line = G.box(r.model, C(), V(0.036, 0.036, 4.8), "FDEBC7", Enum.Material.Neon)
				line.Transparency = 1
				r.lines[i] = line
			end
		end
		local running = car.boost > 0 and p.settings.flash
		if storm or running or r.fxActive then
			local cam = workspace.CurrentCamera.CFrame
			local color = if running then Bestiary[car.entry.beast].light elseif hot then "FF9B39" else "CEE9FF"
			for i, line in r.lines do
				local ph = i * 2.39996
				local t = (r.now * 2.6 + i * 0.12) % 1
				local rain = storm and not running and not mine
				line.Transparency = if running then 0.46 + t * 0.51 elseif rain then 0.61 else 1
				line.Color = G.color(color)
				if rain then
					line.CFrame = cam
						* C(math.sin(ph) * 17, (t - 0.5) * (if hot then 29 else -29), -20 + math.cos(ph) * 9)
						* A(1.22, 0, 0)
					line.Size = V(0.044, 0.044, if hot then 0.43 else 3)
				else
					line.CFrame = cam * C(math.sin(ph) * 14, math.cos(ph) * 9, -19 + t * 9)
					line.Size = V(0.041, 0.041, 5)
				end
			end
		end
		r.fxActive = storm or running
	end
end
return FX
