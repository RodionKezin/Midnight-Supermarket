-- Each 200 ms sample uses eight DataStore-safe ASCII characters.
-- 18 bits distance, 12 lateral, 6 altitude, 6 yaw and 6 state bits.
local Z = script.Parent.Parent
local Cars = require(Z.Config.Cars)
local Courses = require(Z.Config.Courses)
local Book = require(Z.Config.Bestiary)
local Ghost = { interval = 0.2, maxSamples = 1024, version = 1 }
local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local reverse = {}
for i = 1, #alphabet do
	reverse[string.byte(alphabet, i)] = i - 1
end
local function char(x)
	local i = bit32.band(x, 63) + 1
	return string.sub(alphabet, i, i)
end
local function sample(c)
	local s = math.clamp(math.round((c.s + 64) * 20), 0, 262143)
	local x = math.clamp(math.round((c.x + 32) * 64), 0, 4095)
	local h = math.clamp(math.round(c.h * 4), 0, 63)
	local yaw = math.clamp(math.round(c.yaw * 28 + 32), 0, 63)
	local flags = c.form
		- 1
		+ (if c.branch then 4 else 0)
		+ (if c.boost > 0 then 8 else 0)
		+ (if c.fall > 0 then 16 else 0)
	return char(bit32.rshift(s, 12))
		.. char(bit32.rshift(s, 6))
		.. char(s)
		.. char(bit32.rshift(x, 6))
		.. char(x)
		.. char(h)
		.. char(yaw)
		.. char(flags)
end
function Ghost.capture(record, car, elapsed)
	if elapsed < 0 or record.closed or car.out then
		return
	end
	local frames = record.frames
	if #frames >= Ghost.maxSamples then
		record.overflow = true
		return
	end
	if elapsed + 0.0001 >= #frames * Ghost.interval or car.finish then
		table.insert(frames, sample(car))
		record.closed = car.finish ~= nil
	end
end
function Ghost.pack(record, car)
	if not record or not record.closed or record.overflow or not car.finish then
		return nil
	end
	return {
		version = Ghost.version,
		ms = math.round(car.finish * 1000),
		blob = table.concat(record.frames),
		car = car.entry.car,
		beast = car.entry.beast,
	}
end
function Ghost.valid(id, record, ms)
	if
		type(record) ~= "table"
		or type(record.blob) ~= "string"
		or not Courses.byId[id]
		or not Cars[record.car]
		or not Book.byId[record.beast]
		or record.version ~= Ghost.version
		or ms ~= record.ms
		or type(ms) ~= "number"
		or ms <= 0
	then
		return false
	end
	local n = #record.blob
	return n % 8 == 0
		and n >= 16
		and n <= 8 * Ghost.maxSamples
		and not string.find(record.blob, "[^%w%-_]")
		and math.abs((n / 8 - 1) * Ghost.interval - ms * 0.001) < Ghost.interval + 0.04
end
local function pose(str, i)
	local p, q, r, a, b, h, y, flags = string.byte(str, i * 8 + 1, i * 8 + 8)
	local mask = reverse[flags]
	return {
		s = (reverse[p] * 4096 + reverse[q] * 64 + reverse[r]) * 0.05 - 64,
		x = (64 * reverse[a] + reverse[b]) / 64 - 32,
		h = reverse[h] * 0.25,
		yaw = (reverse[y] - 32) / 28,
		form = bit32.band(mask, 3) + 1,
		branch = bit32.btest(mask, 4),
		boost = bit32.btest(mask, 8),
		fall = bit32.btest(mask, 16),
	}
end
function Ghost.at(record, t)
	local duration = record.ms / 1000
	if t < 0 or t > duration then
		return nil
	end
	local n = #record.blob / 8
	local i = math.clamp(math.floor(t / Ghost.interval), 0, n - 2)
	local a, b = pose(record.blob, i), pose(record.blob, i + 1)
	local span = if i == n - 2 then duration - i * Ghost.interval else Ghost.interval
	local alpha = math.clamp((t - i * Ghost.interval) / math.max(span, 0.001), 0, 1)
	if b.s < a.s - 10 or b.fall ~= a.fall then
		return if alpha < 0.5 then a else b
	end
	for _, key in { "s", "x", "h", "yaw" } do
		a[key] += (b[key] - a[key]) * alpha
	end
	if alpha > 0.5 then
		a.form, a.boost, a.branch = b.form, b.boost, b.branch
	end
	return a
end
return Ghost
