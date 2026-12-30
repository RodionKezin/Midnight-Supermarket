-- A compact instrument for clients without uploaded audio or a Studio stream.
-- All files are shipped in Roblox's own content/sounds directory. No web IDs.
local Score = require(script.Parent.Score)
local House = {}
House.__index = House
local files = {
	tone = "volume_slider.ogg",
	air = "action_falling.ogg",
	tap = "action_jump_land.mp3",
	brush = "action_get_up.mp3",
	roll = "action_footsteps_plastic.mp3",
	rustle = "action_jump.mp3",
}
-- Source, speed, gain, audible duration and optional delay in seconds.
local accents = {
	scan = { { "tone", 2.35, 1.14, 0.143 }, { "tap", 2.6, 0.43, 0.105, 0.115 } },
	tray = { { "rustle", 1.77, 0.7, 0.2 }, { "tap", 1.35, 0.73, 0.13, 0.09 } },
	drawer = {
		{ "tap", 0.78, 0.8, 0.33 },
		{ "tone", 1.47, 0.61, 0.35, 0.042 },
		{ "tap", 1.23, 0.9, 0.2, 0.35 },
	},
	approved = { { "tone", 1.28, 0.85, 0.1 }, { "tone", 1.92, 0.89, 0.19, 0.12 } },
	reject = { { "tone", 0.61, 0.98, 0.12 }, { "tone", 0.56, 0.96, 0.12, 0.14 } },
	key = { { "tap", 2.7, 0.86, 0.079 } },
	receipt = { { "roll", 2.6, 0.62, 0.43 }, { "brush", 2.1, 0.88, 0.23, 0.39 } },
	punch = { { "tap", 1.7, 0.94, 0.103 }, { "tap", 1.05, 0.99, 0.23, 0.12 } },
	door = { { "air", 2.14, 0.92, 0.66 }, { "tap", 0.89, 0.68, 0.27, 0.52 } },
	step = { { "roll", 1.19, 0.52, 0.21 } },
	cart = { { "roll", 1.93, 0.78, 0.79 }, { "tap", 1.17, 0.39, 0.15, 0.11 } },
	parcel = { { "brush", 1.19, 0.73, 0.44 }, { "tap", 0.89, 0.92, 0.27, 0.28 } },
	mop = { { "brush", 0.67, 0.83, 0.64 }, { "air", 2.21, 0.76, 0.45 } },
	dispatch = { { "air", 2.58, 0.84, 0.36 }, { "tone", 1.72, 0.53, 0.09, 0.24 } },
	relay = { { "tap", 0.63, 0.99, 0.76 }, { "tap", 1.86, 0.9, 0.13, 0.086 } },
	chime = { { "tone", 1.65, 0.95, 0.43 }, { "tone", 1.32, 0.88, 0.51, 0.37 } },
	phone = { { "tone", 1.16, 1, 0.25 }, { "tone", 1.23, 1, 0.25, 0.27 }, { "tone", 1.16, 1, 0.26, 0.54 } },
	vhs = { { "brush", 0.76, 0.79, 0.7 }, { "tap", 1.54, 0.94, 0.2, 0.63 } },
	bus = { { "air", 0.58, 1.04, 3.65 }, { "air", 1.96, 0.95, 0.91, 3.31 }, { "tap", 0.54, 0.63, 0.47, 3.8 } },
}
local beds = {
	rain = { 1.78, 0.62 },
	road = { 0.49, 0.62 },
	wind = { 0.86, 0.54 },
	chiller = { 0.24, 0.79 },
	vents = { 0.67, 0.73 },
}
local function voice(parent, kind, name)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxasset://sounds/" .. files[kind]
	sound.Volume = 0
	sound.Parent = parent
	return sound
end
local function bank(parent, count, kind, group)
	local pool = { index = 1 }
	for i = 1, count do
		local sound = voice(parent, kind, if group then "Piano" else kind)
		if group then
			sound.SoundGroup = group
		end
		table.insert(pool, sound)
	end
	return pool
end
function House.new(parent)
	local self = setmetatable(
		{ active = {}, pending = {}, fx = {}, beds = {}, running = {}, music = 0, cursor = 1, clock = 0 },
		House
	)
	local folder = Instance.new("Folder")
	folder.Name = "House"
	folder.Parent = parent
	local group = Instance.new("SoundGroup")
	group.Name = "Ceiling speakers"
	group.Parent = game:GetService("SoundService")
	local eq = Instance.new("EqualizerSoundEffect")
	eq.HighGain = -13
	eq.MidGain = -2
	eq.LowGain = 3
	eq.Parent = group
	local room = Instance.new("ReverbSoundEffect")
	room.DecayTime, room.WetLevel, room.DryLevel = 2.45, -12, -1
	room.Parent = group
	self.group = group
	self.notes = bank(folder, 12, "tone", group)
	for kind in files do
		self.fx[kind] = bank(folder, if kind == "tone" or kind == "tap" then 4 else 2, kind)
	end
	for key, settings in beds do
		local loop = voice(folder, "air", key)
		loop.PlaybackSpeed = settings[1]
		loop.Looped = true
		self.beds[key] = loop
	end
	return self
end
local function trigger(self, pool, speed, gain, length)
	local sound = pool[pool.index]
	pool.index = pool.index % #pool + 1
	if self.active[sound] then
		sound:Stop()
	end
	sound.PlaybackSpeed = speed
	sound.Volume = gain
	sound:Play()
	self.active[sound] = { age = 0, length = length, gain = gain }
end
function House:play(key, gain)
	if gain <= 0 then
		return
	end
	for _, part in accents[key] do
		if part[5] then
			if #self.pending >= 16 then
				table.remove(self.pending, 1)
			end
			table.insert(self.pending, { delay = part[5], part = part, gain = gain })
		else
			trigger(self, self.fx[part[1]], part[2], gain * part[3], part[4])
		end
	end
end
function House:volume(key, gain)
	if key == "overnight" then
		self.music = gain
		self.group.Volume = gain
		return
	end
	local loop = self.beds[key]
	loop.Volume = gain * beds[key][2]
	if gain > 0.001 and not self.running[key] then
		self.running[key] = true
		loop:Play()
	elseif gain <= 0.001 and self.running[key] then
		self.running[key] = nil
		loop:Stop()
	end
end
function House:step(dt)
	for sound, part in self.active do
		part.age += dt
		if part.age >= part.length then
			sound:Stop()
			self.active[sound] = nil
		else
			local fade = (part.length - part.age) / math.min(0.055, part.length * 0.42)
			sound.Volume = part.gain * math.min(1, fade)
		end
	end
	for i = #self.pending, 1, -1 do
		local q = self.pending[i]
		q.delay -= dt
		if q.delay <= 0 then
			local part = q.part
			if q.delay > -0.23 then
				trigger(self, self.fx[part[1]], part[2], q.gain * part[3], part[4])
			end
			table.remove(self.pending, i)
		end
	end
	-- Keep phase through a blackout, skipping stale notes after a long frame.
	self.clock += dt
	if self.clock >= Score.seconds then
		self.clock %= Score.seconds
		self.cursor = 1
	end
	local n = Score.events[self.cursor]
	while n and n.at <= self.clock do
		if self.music > 0.001 and self.clock - n.at < 0.15 and n.voice ~= "brush" then
			local level = if n.voice == "vibe" then 1.25 else 0.84
			trigger(
				self,
				self.notes,
				2 ^ ((n.key - 67) / 12),
				n.level * level,
				if n.voice == "bass" then 1.25 else 0.81
			)
		end
		self.cursor += 1
		n = Score.events[self.cursor]
	end
end
return House
