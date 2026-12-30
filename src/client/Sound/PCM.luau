-- Original sound effects, no sample library. The same deterministic source
-- supplies both the optional Studio monitor and the offline WAV exporter.
local Score = require(if script then script.Parent.Score else "./Score")
local read, write = buffer.readf32, buffer.writef32
local PCM = { rate = 48000 }
-- seconds, mix bus, trim at source, optional loop
PCM.spec = {
	rain = { 6, "ambience", 0.52, true },
	road = { 8, "ambience", 0.26, true },
	wind = { 7.5, "ambience", 0.28, true },
	chiller = { 5, "ambience", 0.21, true },
	vents = { 4.5, "ambience", 0.19, true },
	scan = { 0.24, "foley", 0.55 },
	tray = { 0.31, "foley", 0.39 },
	drawer = { 0.72, "foley", 0.5 },
	approved = { 0.39, "foley", 0.43 },
	reject = { 0.29, "foley", 0.35 },
	key = { 0.09, "foley", 0.23 },
	overnight = { Score.seconds, "music", 0.45, true },
	receipt = { 0.81, "foley", 0.41 },
	step = { 0.35, "foley", 0.24 },
	cart = { 1.13, "foley", 0.31 },
	parcel = { 0.63, "foley", 0.39 },
	mop = { 0.79, "foley", 0.33 },
	door = { 1.23, "foley", 0.35 },
	dispatch = { 0.63, "radio", 0.32 },
	relay = { 1.27, "foley", 0.38 },
	chime = { 1.29, "radio", 0.29 },
	phone = { 1.24, "radio", 0.39 },
	vhs = { 1.42, "radio", 0.38 },
	punch = { 0.41, "foley", 0.38 },
	bus = { 5.12, "ambience", 0.46 },
}
PCM.order = {
	"rain",
	"scan",
	"punch",
	"receipt",
	"dispatch",
	"door",
	"step",
	"chime",
	"vents",
	"chiller",
	"wind",
	"road",
	"parcel",
	"cart",
	"mop",
	"relay",
	"phone",
	"vhs",
	"bus",
	"tray",
	"drawer",
	"approved",
	"reject",
	"key",
	"overnight",
}
-- Keep the seed order above stable. Load interactive sounds before long beds.
PCM.priority = { "scan", "key", "punch", "tray", "drawer", "approved", "reject", "receipt", "overnight" }
for _, key in PCM.order do
	if not table.find(PCM.priority, key) then
		table.insert(PCM.priority, key)
	end
end
local min, max, clamp, abs = math.min, math.max, math.clamp, math.abs
local sin, exp, cos, pi = math.sin, math.exp, math.cos, math.pi
local tau = pi * 2
local function strike(t, width)
	return if t >= 0 and t < width * 9 then exp(-t / width) else 0
end
local function pulse(t, f)
	return sin(t * tau * f)
end
local function waveform(key)
	local seed = 1729 + assert(table.find(PCM.order, key)) * 7919
	local function rand()
		seed = seed * 48271 % 2147483647
		return seed / 2147483647
	end
	local low, body, mid, air = 0, 0, 0, 0
	local drop, ring, level = 0, 0, 0
	local function nextSample(t, duration)
		local white = 2 * rand() - 1
		low += (white - low) * 0.019
		body += (low - body) * 0.027
		mid += (white - mid) * 0.15
		air += (white - air) * 0.51
		local bass = low - body
		local hiss = air - mid
		if key == "rain" then
			-- A soft wash with individual large drops under the metal awning.
			if rand() < 0.0019 then
				drop, ring, level = t, 740 + rand() * 2600, rand() ^ 3
			end
			local age = t - drop
			local ping = level * strike(age, 0.0048) * (pulse(age, ring) + pulse(age, ring * 1.37) * 0.21)
			return (mid * 0.79 + air * 0.27 + white * 0.19 + bass * 1.34) * (0.96 + 0.09 * sin(t * 2.12))
				+ 0.48 * ping
		elseif key == "wind" then
			local gust = 0.72 + 0.23 * sin(t * 1.58) + 0.17 * sin(t * 2.68)
			return (bass * 3.7 + low * 0.87 + mid * 0.19) * gust + 0.029 * sin(t * 961 + 11 * sin(t * 2.77))
		elseif key == "road" then
			local pass = exp(-((t - 3.27) ^ 2) * 0.95)
			local engine = sin(tau * (105 * t - 2.6 * t * t))
			return ((low * 2.56 + mid * 0.27 + air * 0.054) * (0.23 + pass) + pass * 0.058 * engine)
		elseif key == "chiller" then
			local rotor = sin(t * 59.93 * tau) + 0.58 * pulse(t, 120) + 0.18 * pulse(t, 238.52)
			return 0.147 * rotor + mid * 0.22 + bass * 0.69 + 0.038 * sin(3891 * t + 4 * sin(t * 5.5))
		elseif key == "vents" then
			return (mid * 0.48 + low * 1.52) * (0.95 + 0.062 * pulse(t, 22))
				+ 0.068 * pulse(t, 86)
				+ 0.026 * pulse(t, 172)
		elseif key == "scan" then
			local gate = clamp((t - 0.018) * 370, 0, 1) * exp(-max(0, t - 0.118) * 55)
			return strike(t, 0.014) * (mid + 0.4 * hiss)
				+ gate * (0.45 * pulse(t, 1580) + 0.094 * pulse(t, 3160) + 0.041 * pulse(t, 4740))
				+ 0.38 * strike(t - 0.157, 0.024) * (low * 3 + mid)
		elseif key == "tray" then
			return 0.48 * strike(t, 0.083) * (mid + hiss)
				+ strike(t - 0.106, 0.048) * (low * 3.2 + 0.3 * pulse(t, 132))
		elseif key == "drawer" then
			local slide = max(0, sin(t * 6.1))
			local stop = strike(t - 0.448, 0.048) + strike(t - 0.531, 0.024)
			local coins = strike(t - 0.46, 0.12) * (pulse(t, 3151) + pulse(t, 2387))
			return (strike(t, 0.028) + stop) * (mid + low * 4 + 0.25 * pulse(t, 112))
				+ slide * (0.17 * mid + 0.28 * low)
				+ 0.072 * coins
				+ 0.23 * strike(t - 0.038, 0.201) * (pulse(t, 1206) + pulse(t, 1827) * 0.41)
		elseif key == "approved" then
			return 0.32 * strike(t, 0.066) * pulse(t, 845)
				+ 0.36 * strike(t - 0.113, 0.11) * pulse(t - 0.113, 1267.5)
		elseif key == "reject" then
			return (pulse(t, 282) + 0.3 * pulse(t, 846)) * (strike(t, 0.073) + strike(t - 0.13, 0.07))
		elseif key == "key" then
			return (mid + bass * 3.9 + 0.22 * pulse(t, 471))
				* (strike(t, 0.013) + 0.52 * strike(t - 0.032, 0.011))
		elseif key == "receipt" then
			local motor = if t < 0.57 then 0.66 else 0.04
			return motor
					* (0.17 * pulse(t, 224) + 0.085 * pulse(t, 448) + hiss * 0.27 + 0.65 * strike(
						t % 0.045,
						0.011
					) * mid)
				+ strike(t - 0.622, 0.05) * (hiss + white * 0.47 + low)
		elseif key == "step" then
			return (low * 3 + 0.28 * pulse(t, 96)) * strike(t, 0.04)
				+ (0.52 * mid + hiss * 0.17) * strike(t - 0.076, 0.063)
				+ 0.17 * white * strike(t - 0.018, 0.016)
		elseif key == "cart" then
			local a = t % 0.32
			local tick = strike(a, 0.038) + 0.73 * strike(a - 0.087, 0.03)
			return 2 * bass
				+ 0.17 * mid
				+ tick * (0.34 * pulse(t, 1079) + 0.18 * pulse(t, 1982) + 0.5 * white)
		elseif key == "parcel" then
			return (1.92 * bass + 0.77 * mid + 0.17 * hiss) * (0.25 + 0.42 * sin(47 * t) ^ 2)
				+ strike(t - 0.39, 0.058) * (low * 3 + 0.21 * pulse(t, 94))
		elseif key == "mop" then
			local swish = sin(t * pi / duration)
			return swish * (mid * 0.45 + hiss * 0.24) + swish ^ 7 * 0.04 * sin(t * 5825 + 24 * sin(19 * t))
		elseif key == "door" then
			local slide = sin(t * pi / duration)
			return slide * (mid * 0.72 + low + hiss * 0.12 + 0.081 * pulse(t, 219) + 0.044 * pulse(t, 394))
				+ (strike(t, 0.054) + strike(t - 1.067, 0.049)) * (0.81 * mid + low * 2.6)
		elseif key == "dispatch" then
			return (0.94 * hiss + 0.27 * white) * (strike(t, 0.116) + 0.5 * strike(t - 0.41, 0.048))
				+ 0.21 * pulse(t, 920) * strike(t - 0.27, 0.031)
		elseif key == "relay" then
			return (strike(t, 0.049) + strike(t - 0.097, 0.03)) * (white * 0.47 + mid * 1.54)
				+ strike(t - 0.08, 0.32) * (0.21 * pulse(t, 63) + low * 2.75)
		elseif key == "chime" then
			return (0.42 * pulse(t, 1067) + 0.21 * pulse(t, 1651) + 0.077 * pulse(t, 2411)) * strike(t, 0.29)
				+ white * 0.41 * strike(t, 0.009)
		elseif key == "phone" then
			local bell = strike(t % 0.079, 0.044)
			return (if t < 0.765 then bell else strike(t - 0.765, 0.15))
				* (pulse(t, 933) + 0.41 * pulse(t, 1727) + 0.27 * pulse(t, 2451))
		elseif key == "vhs" then
			local sweep = sin(t * pi / duration)
			return sweep * (mid * 0.21 + 0.088 * sin(tau * (274 * t + 242 * t * t)) + 0.04 * pulse(t, 573))
				+ strike(t - 1.18, 0.074) * mid * 1.5
		elseif key == "punch" then
			return (strike(t, 0.047) + strike(t - 0.127, 0.03) * 0.77)
					* (mid + low * 2.64 + 0.35 * pulse(t, 169))
				+ strike(t - 0.041, 0.015) * hiss
		elseif key == "bus" then
			local idle = sin(tau * (71 * t - 3.27 * t * t))
			return (0.72 * low + 0.14 * idle + 0.13 * bass) * (0.81 + 0.14 * pulse(t, 9.14))
				+ strike(t - 3.78, 0.515) * (0.78 * hiss + 0.45 * mid)
		end
		error("Unknown cue " .. key)
	end
	return nextSample
end
function PCM.render(key, pause, publish)
	local spec = assert(PCM.spec[key])
	if key == "overnight" then
		return Score.render(PCM.rate, pause, publish)
	end
	local frames = math.round(PCM.rate * spec[1])
	local loop = spec[4]
	local overlap = if loop then 14400 else 0
	local sample = waveform(key)
	local data = buffer.create(frames * 4)
	local peak = 0
	for i = 0, frames + overlap - 1 do
		local t = i / PCM.rate
		local value = sample(t, spec[1])
		if loop and i >= frames then
			local theta = (i - frames) / overlap * pi * 0.5
			value = value * cos(theta) + read(data, (i - frames) * 4) * sin(theta)
		elseif not loop then
			value *= min(1, t * 450, (spec[1] - t) * 24)
		end
		peak = max(peak, abs(value))
		write(data, (i % frames) * 4, value)
		if pause and i % 1024 == 1023 then
			pause()
		end
	end
	assert(peak > 0.01, "empty effect")
	local gain = 0.69 / peak
	for i = 0, frames - 1 do
		write(data, i * 4, read(data, i * 4) * gain)
		if pause and i % 8192 == 8191 then
			pause()
		end
	end
	return data
end
return PCM
