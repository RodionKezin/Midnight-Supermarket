local Lighting = game:GetService("Lighting")
local Shared = game.ReplicatedStorage.Shared
local Store = require(Shared.Store)
local Story = require(Shared.Story)
local Build = require(Shared.Build)
local Weather = require(script.Parent.Weather)
local rgb = Color3.fromRGB
local dull = Build.color("404744")
local Environment = {}
Environment.__index = Environment
-- Tint, contrast, saturation, exposure. A cut to tape never blinks white.
local grades = {
	regular = { rgb(246, 246, 243), 0.086, -0.16, 0.02 },
	changed = { rgb(228, 239, 232), 0.13, -0.22, -0.06 },
	emergency = { rgb(242, 221, 204), 0.11, -0.24, -0.04 },
	trace = { rgb(220, 234, 242), 0.13, -0.32, -0.07 },
	last = { rgb(248, 229, 206), 0.105, -0.2, -0.06 },
	video = { rgb(197, 238, 213), 0.22, -0.68, 0.07 },
	blank = { rgb(26, 33, 31), 0.2, -1, -1.6 },
}
local function effect(class)
	local p = Instance.new(class)
	p.Name = "Night17_" .. class
	p.Parent = Lighting
	return p
end
function Environment.new(app, map, parent)
	local self = setmetatable({ app = app, lights = {}, age = 1, weather = Weather.new(parent) }, Environment)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or effect("Atmosphere")
	atmosphere.Density = 0.335
	atmosphere.Color = rgb(155, 174, 189)
	atmosphere.Decay = rgb(56, 70, 93)
	atmosphere.Haze = 1.72
	atmosphere.Glare = 0
	atmosphere.Offset = -0.09
	self.air = atmosphere
	self.grade = effect("ColorCorrectionEffect")
	self.bloom = effect("BloomEffect")
	self.bloom.Intensity = 0.14
	self.bloom.Size = 19
	self.bloom.Threshold = 1.43
	self.blur = effect("BlurEffect")
	self.blur.Size = 8
	self.blur.Enabled = false
	self.lens = effect("DepthOfFieldEffect")
	self.lens.NearIntensity = 0.04
	self.lens.FarIntensity = 0.095
	self.lens.InFocusRadius = 25
	self.lens.FocusDistance = 39
	Lighting.Ambient = rgb(61, 65, 72)
	Lighting.OutdoorAmbient = rgb(54, 65, 84)
	Lighting.ShadowSoftness = 0.47
	for _, p in map:GetDescendants() do
		local group = p:GetAttribute("Circuit")
		if group then
			local light = p:FindFirstChildOfClass("PointLight")
			local level = if light then light:GetAttribute("Level") else 0
			table.insert(self.lights, {
				shadow = light and light.Shadows,
				part = p,
				base = p.Color,
				light = light,
				level = level,
				group = group,
				gain = if group == "beacon" then 0 else 1,
				position = p.CFrame.Position,
				weak = group == "sales" and p.CFrame.Position.X < -15,
			})
		end
	end
	return self
end

local function stage(s, mode)
	if mode == "video" then
		return if s and s.power then "blank" else "video"
	end
	if not s or s.phase == "result" then
		return "regular"
	end
	if s.power then
		return "emergency"
	end
	if s.phase == "closing" or s.outcome then
		return "last"
	end
	if s.incident then
		return if Story.events[s.incident.key].level > 1 then "trace" else "changed"
	end
	return "regular"
end
function Environment:step(now, dt)
	local app = self.app
	local cam = workspace.CurrentCamera
	local s = app.state
	if s and s.phase == "result" then
		s = nil
	end
	local rain = if s then Story.weather[s.weather].rain else 1.15
	local low = app.options.low
	self.weather:step(dt, now, cam, rain, low)
	self.age += dt
	if self.age < 0.086 and self.mode == app.mode then
		return
	end
	local blend = 1 - math.exp(-math.min(self.age, 1) * 3.5)
	self.age = 0
	self.mode = app.mode
	local kind = stage(s, app.mode)
	local g = grades[kind]
	local grade = self.grade
	grade.TintColor = grade.TintColor:Lerp(g[1], blend)
	grade.Contrast += (g[2] - grade.Contrast) * blend
	grade.Saturation += (g[3] - grade.Saturation) * blend
	Lighting.ExposureCompensation += (g[4] - Lighting.ExposureCompensation) * blend
	self.air.Density = 0.214 + rain * 0.083 + (if kind == "trace" then 0.044 else 0)
	self.bloom.Enabled = not low and app.options.effects
	self.blur.Enabled = not low
		and (app.mode == "settings" or app.mode == "sound" or app.mode == "brief" or app.mode == "result")
	self.lens.Enabled = not low and (app.mode == "title" or app.mode == "brief")
	local t = if s then math.clamp((now - s.start) / Store.duration, 0, 1) else 0
	Lighting.ClockTime = (23 + 47 / 60 + t * 0.5) % 24
	local power = s and s.power
	local final = s and s.outcome
	local abnormal = s and s.incident
	local camera = cam.CFrame.Position
	local function on(i)
		return not power or table.find(power.order, i) < power.step
	end
	local sales = if on(2) then 1 else 0.16
	local cold = if on(1) then 1 else 0.09
	local service = if on(3) then 1 else 0.28
	if abnormal then
		sales *= if abnormal.key == "tape" then 0.77 else 0.86
	end
	if final == "ride" then
		sales = 0.19
	end
	local fading = if app.options.effects and abnormal
		then 1 - 0.24 * math.max(0, math.sin(now * 2.2)) ^ 8
		else 1
	for _, unit in self.lights do
		local group = unit.group
		local desired = 1
		if group == "sales" then
			desired = if unit.position.X < -33 then cold else sales
			if unit.weak then
				desired *= fading
			end
		elseif group == "backup" then
			desired = if power then 8.5 else 1
		elseif group == "warm" then
			desired = if power or final == "ride" then 0.45 else 1
		elseif group == "service" then
			desired = service
		elseif group == "beacon" then
			desired = if s and s.beacon then 1 else 0
		elseif group == "street" then
			desired = if final == "ride" then 0.74 else 1
		end
		local moving = math.abs(unit.gain - desired) > 0.003
		if moving then
			unit.gain += (desired - unit.gain) * blend
		end
		local light = unit.light
		if light then
			local clip = low and (unit.position - camera).Magnitude > 42
			light.Enabled = not clip and unit.gain > 0.014
			light.Shadows = not low and unit.shadow == true
			if moving or group == "beacon" then
				light.Brightness = unit.gain * (if group == "beacon" then 2.36 else unit.level)
			end
		end
		if moving and group ~= "beacon" then
			unit.part.Color = dull:Lerp(unit.base, math.clamp(unit.gain, 0.09, 1))
		end
	end
end
return Environment
