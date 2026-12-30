-- Render original project themes to raw mono float32, 48 kHz.
local T = require("../tests/Place")()
local fs = require("@lune/fs")
local process = require("@lune/process")
local Score = T.use(T.C.Score)
local Synth = T.use(T.C.Synth)
local wanted = process.args[2]
local out = {}
for _, id in { "Capital", "Frontier", "Stadium", "Sprint", "Final" } do
	if wanted and id ~= wanted then
		continue
	end
	local mix = Synth.new()
	mix.music = 0.54
	mix:change(id)
	local n = math.floor(Score.beat(id) * 128 * Synth.rate + 0.5)
	for i = 1, n, 8192 do
		table.insert(out, buffer.tostring(mix:mix(math.min(n - i + 1, 8192))))
	end
end
assert(#out > 0)
fs.writeFile(process.args[1] or "themes.f32", table.concat(out))
