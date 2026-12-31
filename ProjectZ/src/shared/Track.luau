-- Metric Frenet coordinates. Progress isn't a timer; velocity is projected onto
-- the tangent, then adjusted for the actual radius of the chosen driving line.
local Courses = require(script.Parent.Parent.Config.Courses)
local Track = {}
local cache = {}
local function blend(a, b, c, d, t)
	local m = (c - a) * 0.5
	local n = (d - b) * 0.5
	return b + t * (m + t * (3 * (c - b) - 2 * m - n + t * (2 * (b - c) + m + n)))
end
local function dist(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 + (a.y - b.y) ^ 2)
end
local function sample(knots)
	local arc = {}
	local total = 0
	for i, b in knots do
		local a, c, d = knots[(i - 2) % #knots + 1], knots[i % #knots + 1], knots[(i + 1) % #knots + 1]
		local samples = math.max(32, math.ceil(math.sqrt((c[1] - b[1]) ^ 2 + (c[3] - b[3]) ^ 2)))
		for j = 0, samples - 1 do
			local t = j / samples
			local p = {
				x = blend(a[1], b[1], c[1], d[1], t),
				y = blend(a[2], b[2], c[2], d[2], t),
				z = blend(a[3], b[3], c[3], d[3], t),
			}
			if #arc > 0 then
				total += dist(p, arc[#arc])
			end
			p.s = total
			table.insert(arc, p)
		end
	end
	total += dist(arc[1], arc[#arc])
	local finish = table.clone(arc[1])
	finish.s = total
	table.insert(arc, finish)
	return arc, total
end
local function lerp(a, b, t)
	return a + (b - a) * t
end
local function xyz(a, b, t)
	return { x = lerp(a.x, b.x, t), y = lerp(a.y, b.y, t), z = lerp(a.z, b.z, t) }
end
function Track.build(config)
	local arc, length = sample(config.knots)
	local count = math.ceil(length / 3)
	local step = length / count
	local points = {}
	local j = 1
	for i = 1, count do
		local s = (i - 1) * step
		while arc[j + 1].s < s do
			j += 1
		end
		local a, b = arc[j], arc[j + 1]
		points[i] = xyz(a, b, (s - a.s) / (b.s - a.s))
	end
	for i, p in points do
		local prev, nextPoint = points[(i - 3) % count + 1], points[(i + 1) % count + 1]
		local dx, dz = nextPoint.x - prev.x, nextPoint.z - prev.z
		local d = math.sqrt(dx ^ 2 + dz ^ 2)
		assert(d > step, "Collapsed road at sample " .. i)
		p.dx, p.dz, p.slope = dx / d, dz / d, (nextPoint.y - prev.y) / d
	end
	for i, p in points do
		local a, b = points[(i - 4) % count + 1], points[(i + 2) % count + 1]
		p.turn = math.atan2(a.dx * b.dz - a.dz * b.dx, a.dx * b.dx + a.dz * b.dz) / (step * 6)
		p.bank = math.clamp(p.turn * 11, -0.19, 0.19)
	end
	local gates = {}
	for i = 1, config.gates do
		gates[i] = i / config.gates * length
	end
	return { length = length, width = config.width, step = step, points = points, gates = gates, config = config }
end
function Track.get(id)
	if not cache[id] then
		cache[id] = Track.build(assert(Courses.byId[id], "Unknown circuit"))
	end
	return cache[id]
end
function Track.at(track, s)
	local x = s % track.length / track.step
	local i = math.floor(x)
	local a, b, t = track.points[i % #track.points + 1], track.points[(i + 1) % #track.points + 1], x - i
	local p = xyz(a, b, t)
	p.dx, p.dz = lerp(a.dx, b.dx, t), lerp(a.dz, b.dz, t)
	p.turn, p.bank, p.slope = lerp(a.turn, b.turn, t), lerp(a.bank, b.bank, t), lerp(a.slope, b.slope, t)
	return p
end
function Track.surface(track, s)
	local t = s % track.length / track.length
	for _, zone in track.config.sections do
		if t >= zone[1] and t < zone[2] then
			return zone[3]
		end
	end
	return "road"
end
function Track.split(track, s)
	local branch = track.config.split
	local t = s % track.length / track.length
	if t < branch.from or t > branch.to then
		return 0
	end
	return math.sin(math.pi * (t - branch.from) / (branch.to - branch.from)) ^ 2 * branch.width * branch.side
end
function Track.halfWidth(track, s, branch)
	if not branch then
		return track.width
	end
	local f = math.abs(Track.split(track, s)) / track.config.split.width
	return track.width - (track.width - 13) * f
end
-- Keep elevated flyover columns out of the racing line underneath, including the bypass.
function Track.occupied(track, v, r, below)
	for index = 1, #track.points, 4 do
		local p = track.points[index]
		if below and p.y > v.Y - 11 then
			continue
		end
		if (p.x - v.X) ^ 2 + (p.z - v.Z) ^ 2 < r * r then
			return true
		end
		local shift = Track.split(track, (index - 1) * track.step)
		if shift ~= 0 and (p.x - p.dz * shift - v.X) ^ 2 + (p.z + p.dx * shift - v.Z) ^ 2 < r * r then
			return true
		end
	end
	return false
end
function Track.open(lap)
	return lap % 2 == 1
end
function Track.position(track, s, x, h, branch)
	local p = Track.at(track, s)
	local shift = if branch then Track.split(track, s) else 0
	local lateral = x + shift
	return Vector3.new(
		p.x - p.dz * lateral,
		p.y + h - math.sin(p.bank) * x + math.abs(shift) * 0.19,
		p.z + p.dx * lateral
	)
end
function Track.frame(track, s, x, h, branch)
	local pos = Track.position(track, s, x, h, branch)
	local front = Track.position(track, s + 1.5, x, h, branch)
	return CFrame.lookAt(pos, front) * CFrame.Angles(0, 0, -Track.at(track, s).bank)
end
function Track.obstacle(event, time, track)
	if event[3] == "bar" then
		return math.sin(time * 1.45 + event[1] * 12) * track.width * 0.62
	end
	return event[2] * track.width
end
function Track.verify(track)
	assert(track.length > 800 and track.width >= 18 and #track.gates >= 8)
	local prior = 0
	for _, gate in track.gates do
		assert(gate > prior + 30 and gate <= track.length)
		prior = gate
	end
	assert(prior == track.length and math.abs(Track.split(track, 0)) < 0.001)
	local last = 0
	for _, e in track.config.events do
		assert(e[1] > last and e[1] < 1 and math.abs(e[2]) <= 0.8)
		last = e[1]
	end
	local peak = 0
	for i, p in track.points do
		local span = dist(p, track.points[i % #track.points + 1])
		assert(math.abs(span - track.step) < 0.1 and math.abs(p.slope) < 0.5)
		peak = math.max(peak, math.abs(p.turn) * track.width)
	end
	local split = track.config.split
	assert(#track.config.events <= 32 and split.from > 0 and split.to < 1 and split.to > split.from)
	assert(split.width >= track.width and math.abs(split.side) == 1)
	for j = 0, 120 do
		local s = (split.from + (split.to - split.from) * j / 120) * track.length
		local p = Track.at(track, s)
		assert(
			p.turn * Track.split(track, s) + math.abs(p.turn) * Track.halfWidth(track, s, true) < 0.94,
			"Collapsed inner fork"
		)
	end
	assert(peak < 0.9, "Radius too tight: " .. peak)
	return peak
end
return Track
