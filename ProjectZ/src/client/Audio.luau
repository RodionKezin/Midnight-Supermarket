local SoundService = game:GetService("SoundService")
local Run = game:GetService("RunService")
local Z = game:GetService("ReplicatedStorage").Z
local Cars = require(Z.Config.Cars)
local Score = require(script.Parent.Score)
local Synth = require(script.Parent.Synth)
local Kit = require(script.Parent.Kit)
local Audio = {}
local files = {
	ping = "volume_slider.ogg",
	wind = "action_falling.ogg",
	engine = "action_footsteps_plastic.mp3",
	rub = "action_get_up.mp3",
	pop = "action_jump.mp3",
	drum = "action_jump_land.mp3",
	spray = "action_swim.mp3",
}
local function voice(group, key, loop)
	local s = Instance.new("Sound")
	s.Name = key
	s.SoundId = "rbxasset://sounds/" .. files[key]
	s.Volume = 0
	s.Looped = loop == true
	s.Parent = group
	return s
end
local function studioOutput(folder)
	if not Run:IsStudio() then
		return nil
	end
	local outlet = Instance.new("Folder")
	outlet.Name = "Local synthesis"
	outlet.Parent = folder
	local ok, stream = pcall(function()
		local writer = Instance.new("AudioStreamWriter")
		writer.Layout = Enum.AudioChannelLayout.Mono
		writer.WindowSize = Enum.AudioWindowSize.Large
		writer.Parent = outlet
		local sink = Instance.new("AudioDeviceOutput")
		sink.Player = game:GetService("Players").LocalPlayer
		sink.Parent = outlet
		local link = Instance.new("Wire")
		link.SourceInstance = writer
		link.TargetInstance = sink
		link.Parent = outlet
		assert(writer.SampleRate == Synth.rate)
		local synth = Synth.new()
		local stall, reads, prior, written = 0, 0, 0, 0
		return function(theme, volume, rpm, level, dt)
			local available = writer:Space()
			if link.Connected and available > prior - written and written > 0 then
				stall = 0
				reads += 1
			else
				stall += dt
			end
			assert(stall < 2, "No PCM consumer")
			prior, written = available, 0
			if available > 0 then
				synth:change(theme)
				synth.music = volume * 0.39
				synth.drive = level * 0.155
				synth.frequency = rpm
				local n = math.min(available, math.clamp(math.ceil(dt * Synth.rate + 96), 256, 3200))
				written = writer:Write({ synth:mix(n) })
			end
			return reads >= 2 and stall < 0.28
		end
	end)
	if not ok then
		outlet:Destroy()
		return nil
	end
	return function(...)
		local success, ready = pcall(stream, ...)
		if not success then
			outlet:Destroy()
		end
		return success, ready
	end
end
function Audio.install(app)
	local bus = Instance.new("Folder")
	bus.Name = "Z Audio"
	bus.Parent = SoundService
	local banks, active, loops = {}, {}, {}
	local monitor = studioOutput(bus)
	local songs = Instance.new("SoundGroup")
	songs.Name = "Z Ensemble"
	songs.Parent = SoundService
	local echo = Instance.new("ReverbSoundEffect")
	echo.DecayTime, echo.WetLevel, echo.DryLevel = 1.6, -15, -1
	echo.Parent = songs
	local filter = Instance.new("EqualizerSoundEffect")
	filter.LowGain, filter.MidGain, filter.HighGain = 3, -1, -9
	filter.Parent = songs
	local preload = {}
	for key in files do
		local bank = { cursor = 1 }
		for i = 1, if key == "ping" then 14 else 4 do
			bank[i] = voice(bus, key, false)
		end
		banks[key] = bank
		table.insert(preload, bank[1])
	end
	task.defer(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(preload)
		end)
	end)
	local volume = 0.5
	local function hit(key, speed, gain, duration, music)
		if gain <= 0.0001 then
			return
		end
		local bank = banks[key]
		local sound = bank[bank.cursor]
		bank.cursor = bank.cursor % #bank + 1
		sound:Stop()
		sound.SoundGroup = if music then songs else nil
		sound.Volume = math.min(1.4, gain)
		sound.PlaybackSpeed = math.clamp(speed, 0.25, 3.6)
		active[sound] = { t = duration, total = duration, gain = sound.Volume }
		sound:Play()
	end
	local function layer(name, key, gain, rate, dt)
		local sound = loops[name]
		if not sound then
			sound = voice(bus, key, true)
			loops[name] = sound
		end
		sound.Volume += (gain - sound.Volume) * (1 - math.exp(-dt * 10))
		sound.PlaybackSpeed = math.clamp(rate, 0.25, 3.6)
		if sound.Volume > 0.003 and not sound.Playing then
			sound:Play()
		elseif sound.Volume <= 0.003 and sound.Playing then
			sound:Stop()
		end
	end
	local metronome, tick, theme, prior = 0, 0, "", {}
	function app.cue(name)
		if name == "key" then
			hit("ping", 1.67, 0.48 * volume, 0.1)
		elseif name == "line" then
			hit("pop", 1.16, 0.48 * volume, 0.19)
			hit("ping", 1.3, 0.26 * volume, 0.14)
		elseif name == "beast" then
			hit("rub", 0.64, 0.62 * volume, 0.46)
			hit("ping", 0.85, 0.42 * volume, 0.3)
		elseif name == "start" then
			hit("ping", 1.87, 0.89 * volume, 0.53)
			hit("drum", 1.24, 0.59 * volume, 0.32)
		elseif name == "shift" then
			hit("pop", 0.68, 0.87 * volume, 0.46)
			hit("wind", 2.41, 0.85 * volume, 0.62)
			hit("ping", 1.4, 0.57 * volume, 0.37)
		elseif name == "boost" then
			hit("wind", 1.92, 0.9 * volume, 0.73)
			hit("pop", 1.43, 0.52 * volume, 0.3)
		elseif name == "hit" then
			hit("drum", 0.69, 0.81 * volume, 0.39)
			hit("rub", 1.5, 0.42 * volume, 0.26)
		elseif name == "cells" then
			hit("ping", 2.3, 0.62 * volume, 0.22)
			hit("ping", 1.15, 0.45 * volume, 0.28)
		elseif name == "blocks" then
			hit("pop", 1.37, 0.84 * volume, 0.21)
			hit("ping", 1.72, 0.51 * volume, 0.29)
		elseif name == "stunts" then
			hit("drum", 1.61, 0.82 * volume, 0.24)
			hit("wind", 1.42, 0.53 * volume, 0.46)
		elseif name == "blasts" then
			hit("rub", 0.68, 0.76 * volume, 0.32)
			hit("drum", 0.86, 0.79 * volume, 0.18)
		elseif name == "danger" then
			hit("ping", 0.6, 0.88 * volume, 0.36)
		elseif name == "finish" then
			hit("ping", 1.26, 0.88 * volume, 0.65)
			hit("ping", 1.89, 0.84 * volume, 0.79)
		end
	end
	Kit.click = function()
		app.cue("key")
	end
	local function update(dt)
		if not app.p then
			return
		end
		local settings = app.p.settings
		volume = settings.sound * 0.1
		local music = settings.music * 0.1
		local r = app.race
		local c = r and r.cars[r.view]
		local speed, level, rpm, drift, wet, rain = 0, 0, 55, 0, 0, 0
		local nextTheme = if app.hubActive and app.region == "Frontier"
			then "Frontier"
			elseif app.state == "Online" or app.state == "Queue" then "Stadium"
			else "Capital"
		if c then
			local vehicle = Cars[c.entry.car]
			speed = c.v / 115
			local load = math.max(0, c.driver.gas)
			local gears = math.min(4, math.floor(c.v / 24))
			rpm = (52 + load * 15 + speed * 104 + (c.v - gears * 24) * 1.42)
				* vehicle.engine
				* (0.91 + 0.09 * c.form)
			level = volume * (0.38 + 0.42 * speed + 0.21 * load)
			drift = if c.drifting then volume * 0.34 else 0
			rain = if r.world.weather ~= "Clear" then volume * 0.25 else 0
			wet = if c.surface == "wet" or c.surface == "ice" then volume * speed * 0.28 else 0
			nextTheme = if c.form == 4
					or c.finish
					or (c.lap == (r.spec.laps or 2) and c.s % r.track.length > 0.71 * r.track.length)
				then "Final"
				elseif r.track.config.region == "Frontier" then "Frontier"
				else "Sprint"
			if prior.id ~= r.spec.id then
				prior = { id = r.spec.id }
			end
			local timer = math.ceil(-r.now)
			if timer >= 0 and timer <= 3 and timer ~= prior.timer then
				if timer == 0 then
					app.cue("start")
				else
					hit("ping", 1.05, 0.64 * volume, 0.16)
				end
			end
			prior.timer = timer
			if c.form ~= prior.form and prior.form then
				app.cue("shift")
			end
			prior.form = c.form
			for flag, event in
				{ boost = "boost", impact = "hit", primed = "danger", effect = "beast", finish = "finish" }
			do
				local on = if type(c[flag]) == "number" then c[flag] > 0 else c[flag]
				if on and not prior[flag] then
					app.cue(event)
				end
				prior[flag] = on
			end
		end
		if theme ~= nextTheme then
			theme, metronome, tick = nextTheme, 0, 0
		end
		for sound, info in active do
			info.t -= dt
			if info.t <= 0 then
				sound:Stop()
				active[sound] = nil
			else
				sound.Volume = info.gain * math.min(1, info.t / info.total * 2)
			end
		end
		local native = false
		if monitor then
			local ok, ready = monitor(theme, music, rpm, level, dt)
			if not ok then
				monitor = nil
			else
				native = ready
			end
		end
		metronome -= dt
		if metronome <= 0 then
			if not native and music > 0 then
				Score.events(theme, tick, function(kind, pitch, gain, duration)
					if kind == "kick" then
						hit("drum", 0.79, gain * music * 0.51, duration, true)
					elseif kind == "hat" or kind == "brush" then
						hit("rub", 2.12, gain * music * 0.48, duration, true)
					else
						hit("ping", 2 ^ ((pitch - 65) / 12), gain * music * 0.54, duration, true)
					end
				end)
			end
			metronome = math.max(0, metronome + Score.beat(theme))
			tick += 1
		end
		layer("motor", "engine", level * (if native then 0.1 else 0.33), rpm / 132, dt)
		layer("intake", "wind", level * 0.25, rpm / 196, dt)
		layer("wind", "wind", volume * (0.047 + speed * 0.26), 0.88 + speed * 0.43, dt)
		layer("slide", "rub", drift, 0.75 + speed * 0.58, dt)
		layer("spray", "spray", wet, 1 + speed * 0.3, dt)
		layer("weather", "wind", rain, 1.94, dt)
	end
	local connection = Run.Heartbeat:Connect(update)
	script.Destroying:Connect(function()
		connection:Disconnect()
		bus:Destroy()
		songs:Destroy()
	end)
end
return Audio
