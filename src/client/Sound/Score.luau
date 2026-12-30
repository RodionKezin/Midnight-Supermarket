-- "Overnight Transfer" · an original 16-bar store tape, 80 bpm.
-- Both the Studio renderer and the small built-in instrument read this score.
local read, write = buffer.readf32, buffer.writef32
local Score = { seconds = 48, events = {} }
local beat = 0.75
-- Bass, pickup, electric piano voicing, then pairs of beat / vibraphone note.
local bars = {
	{ 38, 45, { 53, 60, 64 }, { 0.52, 69, 1.75, 64, 2.61, 67 } },
	{ 43, 47, { 53, 59, 64 }, { 0.26, 62, 2.06, 59 } },
	{ 34, 41, { 53, 57, 62 }, { 1.55, 65, 2.01, 69, 3.24, 72 } },
	{ 33, 40, { 52, 55, 62 }, { 0.12, 71, 1.54, 69 } },
	{ 41, 45, { 53, 57, 64 }, { 0.57, 64, 1.78, 60, 2.58, 62 } },
	{ 40, 46, { 55, 58, 62 }, { 0.28, 67, 2.71, 65, 3.24, 62 } },
	{ 31, 38, { 53, 58, 62 }, { 0.56, 69, 2.46, 65 } },
	{ 33, 40, { 52, 55, 61 }, { 0.02, 64, 1.27, 58, 1.81, 61 } },
	{ 34, 41, { 53, 60, 62 }, { 0.49, 69, 1.78, 72, 2.63, 65 } },
	{ 36, 33, { 52, 57, 62 }, { 0.31, 67, 2.55, 64 } },
	{ 38, 45, { 53, 60, 64 }, { 1.54, 62, 2.02, 69, 3.32, 76 } },
	{ 35, 43, { 53, 57, 62 }, { 0.18, 74, 1.79, 71 } },
	{ 34, 41, { 53, 57, 60 }, { 0.56, 72, 2.02, 69, 3.27, 65 } },
	{ 31, 38, { 53, 58, 62 }, { 0.23, 62, 1.61, 57, 2.72, 58 } },
	{ 40, 34, { 55, 58, 62 }, { 0.58, 65, 2.56, 62 } },
	{ 33, 37, { 52, 55, 61 }, { 0.08, 64, 1.78, 61 } },
}

local function note(bar, offset, voice, key, level)
	table.insert(Score.events, {
		at = ((bar - 1) * 4 + offset) * beat,
		voice = voice,
		key = key,
		level = level,
	})
end
for i, bar in bars do
	note(i, 0, "bass", bar[1], 0.45)
	if i % 4 ~= 0 then
		note(i, if i % 2 == 1 then 2.59 else 2.98, "bass", bar[2], 0.255)
	end
	for j, pitch in bar[3] do
		note(i, 0.028 * j, "keys", pitch, 0.26 - j * 0.023)
		if i % 4 == 2 then
			note(i, 2.59 + 0.026 * (4 - j), "keys", pitch, 0.105)
		end
	end
	for n = 1, #bar[4], 2 do
		note(i, bar[4][n], "vibe", bar[4][n + 1], if n == 1 then 0.38 else 0.31)
	end
	if i >= 3 and i ~= 8 and i ~= 16 then
		note(i, 1.03, "brush", 60, 0.11)
		note(i, 3.04, "brush", 63, 0.095)
		note(i, 3.61, "brush", 67, 0.049)
	end
end
table.sort(Score.events, function(a, b)
	return a.at < b.at
end)

local roots = { bass = 36, keys = 58, vibe = 68, brush = 60 }
local lengths = { bass = 2.3, keys = 3.9, vibe = 3.25, brush = 0.335 }
local floor, min, tanh = math.floor, math.min, math.tanh
local tau, sin, exp = math.pi * 2, math.sin, math.exp

-- Record four patches once, then resample at each note's pitch. The slight
-- pitch drift, tremolo and tine decay belong to the instruments, not the clock.
local function patch(voice, rate, pause)
	local frames = math.round(lengths[voice] * rate)
	local src = buffer.create(4 * (frames + 1))
	local frequency = 440 * 2 ^ ((roots[voice] - 69) / 12)
	local rng, low = 269, 0
	for index = 0, frames - 1 do
		local t = index / rate
		local p = frequency * tau * t + 0.08 * sin(17.8 * t) + 0.015 * sin(49 * t)
		local sample
		if voice == "keys" then
			local tine = 0.41 * exp(-t * 5.8) * sin(3.012 * p)
			local tremolo = 0.91 + 0.09 * sin(25.5 * t)
			sample = (0.65 * sin(p + tine) + 0.29 * sin(1.0023 * p) + 0.15 * sin(2.002 * p))
				* (1 - exp(-t * 125))
				* exp(-t * 1.26)
				* tremolo
		elseif voice == "bass" then
			local x = p + 1.4 * (1 - exp(-t * 39))
			sample = (sin(x) + 0.32 * sin(x * 2) + 0.09 * sin(3 * x)) * (1 - exp(-t * 57)) * exp(-t * 2.75)
		elseif voice == "vibe" then
			sample = (sin(p) + 0.18 * exp(-t * 12) * sin(p * 3.984) + 0.06 * sin(2.001 * p))
				* (1 - exp(-t * 185))
				* exp(-t * 2.06)
				* (0.94 + 0.06 * sin(t * 32))
		else
			rng = rng * 48271 % 2147483647
			local white = rng / 1073741824 - 1
			low += (white - low) * 0.43
			sample = (white - low) * exp(-23 * t) * (1 - exp(-350 * t))
		end
		write(src, index * 4, sample * min(1, (frames - index) / 1600))
		if pause and index % 1024 == 1023 then
			pause()
		end
	end
	return src
end

-- Print the tape in playback order. A listener can switch over as soon as
-- the playhead has enough music ahead of it. Render the few notes that ring
-- across the join first, including those needed by the longest delay tap.
function Score.render(rate, pause, publish)
	local length = math.round(Score.seconds * rate)
	local track = buffer.create(length * 4)
	local master = buffer.create(length * 4)
	local short = math.round(rate * 0.071)
	local long = math.round(rate * beat * 0.75)
	local bank = {}
	local work = 0
	local function record(n)
		local src = bank[n.voice] or patch(n.voice, rate, pause)
		bank[n.voice] = src
		local step = 2 ^ ((n.key - roots[n.voice]) / 12)
		local index = math.round(n.at * rate) * 4
		local source = 0
		local limit = buffer.len(src) / 4 - 1
		while source < limit do
			local whole = floor(source)
			local a = read(src, whole * 4)
			local b = read(src, whole * 4 + 4)
			local value = a + (source - whole) * (b - a)
			write(track, index, read(track, index) + n.level * value)
			source += step
			index += 4
			if index == length * 4 then
				index = 0
			end
			work += 1
			if pause and work >= 4096 then
				work = 0
				pause()
			end
		end
	end
	local printed = 0
	local function finish(stop)
		for i = printed, stop - 1 do
			local x = read(track, i * 4)
				+ 0.13 * read(track, (i - short) % length * 4)
				+ 0.168 * read(track, (i - long) % length * 4)
				+ 0.067 * read(track, (i - 2 * long) % length * 4)
			write(master, i * 4, 0.69 * tanh(1.48 * x))
			if pause and i % 4096 == 4095 then
				pause()
			end
		end
		printed = stop
		if publish then
			publish(master, printed)
		end
	end
	local tail = {}
	if publish then
		for _, n in Score.events do
			local span = math.ceil(math.round(lengths[n.voice] * rate) * 2 ^ ((roots[n.voice] - n.key) / 12))
			if math.round(n.at * rate) + span >= length - 2 * long - 1 then
				record(n)
				tail[n] = true
			end
		end
	end
	for _, n in Score.events do
		local start = math.round(n.at * rate)
		if publish and start - printed >= rate / 4 then
			finish(start)
		end
		if not tail[n] then
			record(n)
		end
	end
	finish(length)
	return master
end

return Score
