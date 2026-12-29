-- Run from the repository root with Lune. No encoded source audio is needed.
local fs = require("@lune/fs")
local pcm = require("../src/client/Sound/PCM")
if not fs.isDir("audio") then
	fs.writeDir("audio")
end
local function wav(source)
	local count = buffer.len(source) / 4
	local size = 2 * count
	local data = buffer.create(44 + size)
	buffer.writestring(data, 0, "RIFF")
	buffer.writeu32(data, 4, 36 + size)
	buffer.writestring(data, 8, "WAVEfmt ")
	buffer.writeu32(data, 16, 16)
	buffer.writeu16(data, 20, 1)
	buffer.writeu16(data, 22, 1)
	buffer.writeu32(data, 24, pcm.rate)
	buffer.writeu32(data, 28, pcm.rate * 2)
	buffer.writeu16(data, 32, 2)
	buffer.writeu16(data, 34, 16)
	buffer.writestring(data, 36, "data")
	buffer.writeu32(data, 40, size)
	for i = 0, count - 1 do
		local value = math.round(32767 * buffer.readf32(source, i * 4))
		assert(math.abs(value) < 32767)
		buffer.writei16(data, 44 + i * 2, value)
	end
	return buffer.tostring(data)
end
for _, key in pcm.order do
	fs.writeFile("audio/" .. key .. ".wav", wav(pcm.render(key)))
end
print("WAV files exported", #pcm.order)
