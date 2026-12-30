-- Mono, 48 kHz. Each loop retains its phase as the listener moves through a door.
local read, write = buffer.readf32, buffer.writef32
local clamp = math.clamp
local Mixer = {}
Mixer.__index = Mixer
function Mixer.new()
	return setmetatable({ bank = {}, loops = {}, shots = {} }, Mixer)
end
function Mixer:load(key, data, looped)
	self.bank[key] = data
	if looped then
		self.loops[key] = { buffer = data, index = 0, gain = 0, target = 0 }
	end
end
function Mixer:volume(key, value)
	local track = self.loops[key]
	if track then
		track.target = value
	end
end
function Mixer:play(key, gain)
	local data = self.bank[key]
	if not data or gain <= 0 then
		return
	end
	if #self.shots >= 8 then
		table.remove(self.shots, 1)
	end
	table.insert(self.shots, { buffer = data, index = 0, gain = gain, target = gain })
end
local function mix(channel, output, frames, looped)
	local src, index, gain = channel.buffer, channel.index, channel.gain
	local size = buffer.len(src)
	local change = (channel.target - gain) / frames
	if looped and gain < 0.0001 and channel.target < 0.0001 then
		channel.index = (index + frames * 4) % size
		return false
	end
	for dest = 0, frames * 4 - 4, 4 do
		gain += change
		write(output, dest, read(output, dest) + gain * read(src, index))
		index += 4
		if index >= size then
			if not looped then
				return true
			end
			index = 0
		end
	end
	channel.index, channel.gain = index, channel.target
	return false
end
function Mixer:render(frames)
	local output = buffer.create(frames * 4)
	for _, track in self.loops do
		mix(track, output, frames, true)
	end
	for i = #self.shots, 1, -1 do
		if mix(self.shots[i], output, frames, false) then
			table.remove(self.shots, i)
		end
	end
	for i = 0, frames * 4 - 4, 4 do
		local sample = read(output, i)
		write(output, i, clamp(sample, -0.89, 0.89))
	end
	return output
end
return Mixer
