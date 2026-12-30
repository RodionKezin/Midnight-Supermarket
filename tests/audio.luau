-- These are file and sample tests, not listening tests in Roblox.
local fs = require("@lune/fs")
local PCM = require("../src/client/Sound/PCM")
local Mixer = require("../src/client/Sound/Mixer")
local mixer = Mixer.new()
local seconds = 0
for _, key in PCM.order do
	local source = PCM.render(key)
	local n = buffer.len(source) / 4
	local spec = PCM.spec[key]
	local path = "audio/" .. key .. ".wav"
	local wav = buffer.fromstring(fs.readFile(path))
	assert(buffer.readstring(wav, 0, 4) == "RIFF" and buffer.readstring(wav, 8, 4) == "WAVE")
	assert(buffer.len(wav) == 44 + n * 2 and buffer.readu32(wav, 40) == 2 * n)
	assert(
		buffer.readu32(wav, 24) == 48000 and buffer.readu16(wav, 34) == 16 and buffer.readu16(wav, 22) == 1
	)
	local energy, prev, slew = 0, 0, 0
	for i = 0, n - 1 do
		local v = buffer.readf32(source, i * 4)
		assert(
			math.abs(v) <= 0.7 and math.abs(buffer.readi16(wav, 44 + 2 * i) - math.round(32767 * v)) <= 1,
			path
		)
		energy += v * v
		slew += math.abs(prev - v) ^ 2
		prev = v
	end
	assert(energy / n > 0.0002)
	if spec[4] then
		assert(
			math.abs(prev - buffer.readf32(source, 0)) < 5 * math.sqrt(slew / n),
			key .. " loop discontinuity"
		)
	end
	mixer:load(key, source, spec[4])
	mixer:volume(key, spec[3])
	seconds += n / PCM.rate
end
for i = 1, 23 do
	mixer:play("scan", 0.5)
end
assert(#mixer.shots == 8)
mixer:render(48000)
assert(#mixer.shots == 0)
mixer:play("bus", 0.4)
mixer:play("cart", 0.31)
local peak = 0
for n = 1, 500 do
	if n % 50 == 0 then
		mixer:play("scan", 0.33)
	end
	local output = mixer:render(1000)
	assert(buffer.len(output) == 4000)
	for i = 0, 999 do
		peak = math.max(peak, math.abs(buffer.readf32(output, 4 * i)))
	end
end
assert(peak > 0.1 and peak < 0.89, "mix peak")
for k in mixer.loops do
	mixer:volume(k, 0)
end
mixer:render(48000)
local silence = mixer:render(2048)
assert(#mixer.shots == 0 and buffer.tostring(silence) == string.rep("\0", 8192))
print(
	string.format(
		"OK · %d files · %.2fs original PCM · repeatable content, loop seams, voice cap, silence · trial peak %.3f",
		#PCM.order,
		seconds,
		peak
	)
)

-- A short-rate reference keeps this test fast. Every frame has to match
-- the final loop at the time it is handed off, including delayed tails.
local Score = require("../src/client/Sound/Score")
local rate = 4000
local complete = Score.render(rate)
local ready, blocks = 0, 0
Score.render(rate, nil, function(partial, count)
	assert(count > ready)
	for frame = ready, count - 1 do
		local off = frame * 4
		assert(
			math.abs(buffer.readf32(complete, off) - buffer.readf32(partial, off)) < 0.000001,
			"premature music block at " .. frame
		)
	end
	ready = count
	blocks += 1
end)
assert(ready == Score.seconds * rate and blocks > 16)
print("OK ·", blocks, "progressive score blocks agree with the full reference, including the loop boundary")
