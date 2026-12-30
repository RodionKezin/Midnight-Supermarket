-- Wavetable instrument shared by Studio's optional PCM sink and the offline renderer.
local Score = require(script.Parent.Score)
local Synth = { rate = 48000 }
Synth.__index = Synth
local size = 2048
local tau = math.pi * 2
local waves = {}
for _, kind in { "bass", "lead", "chime", "engine" } do
	local wave = table.create(size)
	for i = 1, size do
		local angle = (i - 1) * tau / size
		local a, b, c = math.sin(angle), math.sin(angle * 2), math.sin(angle * 3)
		wave[i] = if kind == "bass"
			then a * 0.75 + b * 0.21 + c * 0.12
			elseif kind == "lead" then 0.54 * a + 0.17 * c + 0.09 * math.sin(5 * angle)
			elseif kind == "chime" then 0.67 * a + 0.26 * b + 0.11 * math.sin(6 * angle)
			else 0.56 * a + 0.21 * b + 0.19 * c + 0.07 * math.sin(7 * angle)
	end
	waves[kind] = wave
end
local function note(kind, pitch, gain, seconds)
	local n = math.floor(Synth.rate * seconds)
	local wave = waves[kind]
	local inc = 440 * 2 ^ ((pitch - 69) / 12) * size / Synth.rate
	local data = buffer.create(n * 4)
	local seed = 3961
	for i = 0, n - 1 do
		local t = i / Synth.rate
		local amp = (1 - i / n) ^ 2
		local value
		if wave then
			value = wave[math.floor(i * inc) % size + 1] * math.min(t * 220, 1)
		elseif kind == "kick" then
			value = math.sin(t * tau * (52 + 81 * math.exp(-t * 25)))
		else
			seed = seed * 48271 % 2147483647
			value = (seed / 1073741824 - 1) * (if kind == "hat" then 0.43 else 0.76)
		end
		buffer.writef32(data, i * 4, value * amp * gain)
	end
	return data
end
function Synth.new()
	local self = setmetatable(
		{
			theme = "",
			bank = {},
			notes = {},
			frame = 0,
			nextBeat = 0,
			index = 0,
			phase = 0,
			drive = 0,
			music = 0,
			frequency = 58,
		},
		Synth
	)
	self.emit = function(kind, pitch, gain, seconds)
		local key = kind .. "_" .. pitch .. "_" .. gain .. "_" .. seconds
		local pcm = self.bank[key]
		if not pcm then
			pcm = note(kind, pitch, gain, seconds)
			self.bank[key] = pcm
		end
		table.insert(self.notes, { data = pcm, pos = 0 })
	end
	return self
end
function Synth:change(name)
	if name == self.theme then
		return
	end
	self.theme = name
	self.frame, self.index, self.nextBeat = 0, 0, 0
end
function Synth:mix(n)
	local out = buffer.create(n * 4)
	local written = 0
	while written < n do
		if self.frame >= self.nextBeat then
			Score.events(self.theme, self.index, self.emit)
			self.index += 1
			self.nextBeat = math.floor(Score.beat(self.theme) * self.index * Synth.rate + 0.5)
		end
		local part = math.min(self.nextBeat - self.frame, n - written)
		for j = #self.notes, 1, -1 do
			local key = self.notes[j]
			local pcm = key.data
			local frames = math.min(part, buffer.len(pcm) / 4 - key.pos)
			for k = 0, frames - 1 do
				local offset = (written + k) * 4
				buffer.writef32(
					out,
					offset,
					buffer.readf32(out, offset) + buffer.readf32(pcm, (key.pos + k) * 4) * self.music
				)
			end
			key.pos += frames
			if key.pos >= buffer.len(pcm) / 4 then
				table.remove(self.notes, j)
			end
		end
		self.frame += part
		written += part
	end
	local inc = self.frequency * size / Synth.rate
	if self.drive > 0 then
		local phase = self.phase
		for i = 0, n - 1 do
			local value = waves.engine[math.floor(phase) % size + 1]
			buffer.writef32(out, i * 4, buffer.readf32(out, i * 4) + value * self.drive)
			phase += inc
		end
		self.phase = phase % size
	end
	return out
end
return Synth
