-- One independent, loss-tolerant snapshot per tick, below 1 KB for twelve racers.
local Wire = {}
local pairs16 = {
	{ "x", 120 },
	{ "side", 80 },
	{ "v", 100 },
	{ "yaw", 5000 },
	{ "h", 100 },
	{ "vy", 80 },
	{ "points", 0.25 },
	{ "formTime", 100 },
	{ "powerCd", 100 },
	{ "formCd", 100 },
}
local bytes = {
	{ "lap", 1 },
	{ "place", 1 },
	{ "form", 1 },
	{ "energy", 1 },
	{ "nitro", 1 },
	{ "combo", 1 },
	{ "charge", 50 },
	{ "boost", 50 },
	{ "shield", 20 },
	{ "guard", 20 },
	{ "slow", 30 },
	{ "impact", 200 },
	{ "fall", 100 },
	{ "anim", 100 },
	{ "effect", 10 },
	{ "air", 50 },
	{ "capacity", 1 },
	{ "nextGate", 1 },
	{ "objective", 1 },
	{ "pulses", 1 },
	{ "wheel", 100, 120 },
	{ "roll", 200, 128 },
	{ "pitch", 100, 128 },
	{ "bounce", 72, 128 },
	{ "accel", 80 },
	{ "pace", 80 },
	{ "steering", 80 },
	{ "grip", 80 },
	{ "mass", 80 },
}
local flags = { "drifting", "trick", "draft", "perfect", "finish", "out", "branch", "primed" }
local stride = 5 + #pairs16 * 2 + #bytes
local header = 10
local function quant(n)
	return math.clamp(math.round(n), 0, 255)
end
-- Four two-bit rolling counters. A dropped datagram delays the cue instead of losing it.
local pulseNames = { "blocks", "stunts", "cells", "blasts" }
local function packPulses(stats)
	return stats.blocks % 4 + stats.stunts % 4 * 4 + stats.cells % 4 * 16 + stats.blasts % 4 * 64
end
function Wire.changed(previous, current)
	if not previous or previous == current then
		return nil
	end
	local diff = bit32.bxor(previous, current)
	for i, name in pulseNames do
		if bit32.extract(diff, (i - 1) * 2, 2) ~= 0 then
			return name
		end
	end
	return nil
end
function Wire.encode(w)
	local b = buffer.create(header + stride * #w.cars)
	buffer.writef32(b, 0, w.now)
	local broken = 0
	for i, due in w.broken do
		if w.now < due then
			broken = bit32.bor(broken, bit32.lshift(1, i - 1))
		end
	end
	buffer.writeu32(b, 4, broken)
	buffer.writeu8(b, 8, if w.weather == "Clear" then 0 else 1)
	buffer.writeu8(b, 9, #w.cars)
	for i, c in w.cars do
		local offset = header + (i - 1) * stride
		buffer.writef32(b, offset, c.s)
		local status = 0
		for j, key in flags do
			if c[key] then
				status += 2 ^ (j - 1)
			end
		end
		buffer.writeu8(b, offset + 4, status)
		offset += 5
		for _, field in pairs16 do
			buffer.writei16(b, offset, math.clamp(math.round((c[field[1]] or 0) * field[2]), -32768, 32767))
			offset += 2
		end
		for _, field in bytes do
			local value = if field[1] == "objective"
				then math.floor(c.stats[w.spec.objective] or 0)
				elseif field[1] == "pulses" then packPulses(c.stats)
				else c[field[1]] or 0
			buffer.writeu8(b, offset, quant(value * field[2] + (field[3] or 0)))
			offset += 1
		end
	end
	return b
end
function Wire.decode(b, count)
	if typeof(b) ~= "buffer" or buffer.len(b) ~= header + stride * count or buffer.readu8(b, 9) ~= count then
		return nil
	end
	local result =
		{ time = buffer.readf32(b, 0), broken = buffer.readu32(b, 4), weather = buffer.readu8(b, 8), cars = {} }
	for i = 1, count do
		local offset = header + (i - 1) * stride
		local c = { s = buffer.readf32(b, offset) }
		local mask = buffer.readu8(b, offset + 4)
		for j, key in flags do
			c[key] = bit32.extract(mask, j - 1) ~= 0
		end
		offset += 5
		for _, field in pairs16 do
			c[field[1]] = buffer.readi16(b, offset) / field[2]
			offset += 2
		end
		for _, field in bytes do
			c[field[1]] = (buffer.readu8(b, offset) - (field[3] or 0)) / field[2]
			offset += 1
		end
		result.cars[i] = c
	end
	return result
end
return Wire
