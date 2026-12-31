local Track = require(script.Parent.Track)
local Vehicle = require(script.Parent.Vehicle)
local Pilots = {}
-- Racing line bias, passing gap, corner speed, drift propensity and nitro reserve.
local roster: { { any } } = {
	{ "Рин", "Attack", 0.62, 8, 86, 0.72, 25 },
	{ "Йори", "Technical", 0.85, 13, 81, 0.43, 38 },
	{ "Сэна", "Careful", 0.32, 17, 69, 0.16, 55 },
	{ "Лис", "Speed", 0.55, 12, 93, 0.31, 25 },
	{ "Кай", "Drifter", 0.46, 12, 79, 0.99, 44 },
	{ "Тори", "Strategy", 0.75, 14, 84, 0.57, 50 },
	{ "Арис", "Balance", 0.5, 14, 80, 0.5, 36 },
}
local Z = script.Parent.Parent
local beasts = require(Z.Config.Bestiary).list
local starters = require(Z.Config.Rules).Starters
function Pilots.entry(index, level, champion)
	local style = (index - 1) % #roster + 1
	local pair = (index - 1) % #beasts + 1
	local spec = roster[style]
	return {
		id = -1000 - index,
		name = champion or spec[1] .. (if index > #roster then " II" else ""),
		bot = spec[2],
		level = level or 0.85,
		style = style,
		beast = beasts[pair].id,
		car = starters[beasts[pair].id] or beasts[pair].car,
		formLimit = if level and level >= 0.86 then 4 else 2,
		talents = {},
		look = {},
		assist = true,
		trust = 100,
		champion = champion ~= nil,
	}
end
function Pilots.control(track, c, world, now)
	local spec = roster[c.entry.style]
	local pace = c.entry.level
	local view = 18 + c.v * 0.46
	local look = Track.at(track, c.s + view)
	local bend = look.turn
	local target: number = math.clamp(bend * 100, -1, 1) * track.width * spec[3] * 0.63
	target += math.sin(now * 1.72 + c.index * 4.12) * (1 - pace) * 9
	local other
	for _, r in world.cars do
		local gap = r.s - c.s
		if
			r ~= c
			and not r.out
			and not r.finish
			and r.branch == c.branch
			and gap > 0
			and gap < spec[4] + view * 0.4
			and math.abs(r.x - c.x) < 7
		then
			other = r
			target = if r.x > 0 then r.x - 9 else r.x + 9
			break
		end
	end
	for _, e in track.config.events do
		local d = (e[1] * track.length - c.s) % track.length
		if d < view + 12 then
			local x = Track.obstacle(e, now + d / math.max(16, c.v), track)
			if (e[3] == "bar" or e[3] == "crate") and math.abs(x - target) < 8 and c.shield <= 0 then
				target = if x > 0 then x - 10 else x + 10
			elseif
				e[3] == "cell"
				or e[3] == "ramp"
				or (e[3] == "hint" and Track.open(c.lap) and spec[3] > 0.5)
			then
				target = x
			end
		end
	end
	target = math.clamp(target :: number, -track.width * 0.68, track.width * 0.68)
	local aim = target - c.x - c.side * 0.16
	local steer = math.clamp(aim * 0.095 + look.turn * 9, -1, 1)
	local safe = spec[5] * (if world.weather == "Rain" then 0.94 else 1)
	local cap = (if math.abs(bend) > 0.008 then safe else 115) * pace
	if c.surface == "ice" or math.abs(c.x) > track.width * 0.7 then
		cap *= 0.92
	end
	local drift = math.abs(bend) > 0.005
		and math.abs(aim) > 2.1
		and math.sin(now * 2.15 - c.index) < spec[6] * 2 - 1
	c.driver =
		{ gas = if c.v > cap + 5 then -0.41 elseif c.v < cap then 1 else 0.23, steer = steer, drift = drift }
	if c.h > 2 then
		Vehicle.action(c, "Trick")
	end
	if c.nitro >= spec[7] and c.v > 35 and (math.abs(bend) < 0.004 or other) and pace > 0.68 then
		Vehicle.action(c, "Boost")
	end
end
return Pilots
