-- A deterministic audio graph double. Inspect the PCM sent to a simulated
-- ring buffer and the Sound calls made when that stream is unavailable.
local place = require("./Place")
local game, r = place.game, place.r
local scriptBank = game.StarterPlayer.StarterPlayerScripts.Client.Sound
local signal, connected, room, mode = {}, true, 2048, "live"
local peak, plays, ring = 0, {}, {}
local function pump(dt)
	if signal.callback then
		signal.callback(dt)
	end
end
function signal:Connect(callback)
	self.callback = callback
	return {
		Disconnect = function()
			self.callback = nil
		end,
	}
end
local writer = {
	SampleRate = 48000,
	Space = function()
		return room
	end,
	Write = function(_, samples)
		assert(#samples == 1)
		local buf = samples[1]
		local n = buffer.len(buf) / 4
		for i = 0, n - 1 do
			peak = math.max(peak, math.abs(buffer.readf32(buf, i * 4)))
		end
		return n
	end,
}
local services = {
	RunService = {
		Heartbeat = signal,
		IsStudio = function()
			return mode ~= "player"
		end,
	},
	Players = {},
	SoundService = game:GetService("SoundService"),
}
place.overrides.game = {
	GetService = function(_, name)
		return assert(services[name])
	end,
}
place.overrides.Instance = {
	new = function(class)
		if class == "AudioStreamWriter" then
			if mode == "missing" then
				error("API unavailable")
			end
			return writer
		elseif class == "AudioDeviceOutput" then
			return {}
		elseif class == "Wire" then
			return { Connected = connected }
		end
		return r.Instance.new(class)
	end,
}
place.overrides.task = {
	wait = function() end,
	spawn = function(f)
		if mode == "live" then
			f()
		end
	end,
}
r.implementMethod("Sound", "Play", function(obj)
	assert(not string.find(obj.SoundId, "rbxassetid://", 1, true))
	table.insert(plays, obj.Name)
end)
r.implementMethod("Sound", "Stop", function() end)
local Output = place.import(scriptBank.Output)
local PCM = place.import(scriptBank.PCM)
local app = { options = { basic = false } }
local out = Output.new(app)
assert(out:route("scan") == "house")
for i = 1, 4 do
	pump(1 / 60)
end
assert(out:route("scan") == "studio" and out:route("overnight") == "studio")
local complete = out.studio.printed
assert(complete == PCM.rate * PCM.spec.overnight[1])
out.studio.printed = PCM.rate
assert(out:route("overnight") == "house")
out:volume("overnight", 0.4)
out:step(0.5)
out.studio.printed = PCM.rate * 2
out:volume("overnight", 0.4)
local tape = out.studio.loops.overnight
assert(out:route("overnight") == "studio" and tape.index == 0.5 * PCM.rate * 4)
tape.index = math.floor(1.8 * PCM.rate) * 4
assert(out:route("overnight") == "house", "music caught up with synthesis")
out:volume("overnight", 0.4)
assert(tape.target == 0 and out.house.group.Volume > 0)
out.studio.printed = complete
out:volume("overnight", 0)
assert(tape.index == 0.5 * PCM.rate * 4)
table.clear(plays)
out:play("scan", 0.45)
for i = 1, 20 do
	pump(1 / 60)
end
assert(peak > 0.1 and peak < 0.85 and #plays == 0)
peak = 0
out:volume("overnight", 0.56)
for i = 1, 6 do
	pump(1 / 60)
end
assert(peak > 0.025)
app.options.basic = true
out:volume("overnight", 0.3)
assert(out:route("scan") == "house" and out.studio.loops.overnight.target == 0)
for _ = 1, 30 do
	out:step(0.02)
end
-- The handoff kept the half-second cursor. The next note falls at 1.3125.
assert(not table.find(plays, "Piano"), "music restarted at the beginning")
for _ = 1, 11 do
	out:step(0.02)
end
assert(table.find(plays, "Piano"), "missed the next piano note")
out:volume("overnight", 0)
assert(out.house.group.Volume == 0)
app.options.basic = false
room = 0
for _ = 1, 30 do
	pump(0.1)
end
assert(signal.callback == nil and out:route("scan") == "house" and not next(out.studio.bank))
for _, kind in { "missing", "player" } do
	mode = kind
	local fallback = Output.new(app)
	for _, key in PCM.order do
		assert(fallback:route(key) == "house", key)
		if PCM.spec[key][4] then
			fallback:volume(key, 0.6)
		else
			fallback:play(key, 0.3)
		end
		for _ = 1, 220 do
			fallback:step(0.02)
		end
	end
	assert(#fallback.house.pending == 0)
end
-- A cold or failed imported voice must not mute the backup route.
local sample = {
	IsLoaded = false,
	Play = function()
		table.insert(ring, 1)
	end,
}
out.files.scan = { sample }
assert(out:route("scan") == "house")
sample.IsLoaded = true
out:play("scan", 0.25)
assert(#ring == 1 and sample.Volume == 0.25)
app.options.basic = true
out:play("scan", 0.25)
assert(#ring == 1 and plays[#plays] == "tone")
print(
	"OK · Studio warmup, partial music handoff, PCM stream, stall recovery, manual override, unloaded ID and built-in score/effects"
)
