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
local Book = require(Z.Config.Bestiary)
local Rivals = require(Z.Config.Rivals)
local people = require(Z.Config.Atlas).people
local Evolution = require(script.Parent.Evolution)
local beasts = Book.list
local starters = require(Z.Config.Rules).Starters
function Pilots.entry(index, level, champion)
	local style = (index - 1) % #roster + 1
	local pair = (index - 1) % #beasts + 1
	local rival = champion and Rivals[champion]
	if rival then
		style = rival.style
	end
	local b = if rival then Book.byId[rival.beast] else beasts[pair]
	local spec = roster[style]
	return {
		id = -1000 - index,
		name = if rival then people[champion].name else spec[1] .. (if index > #roster then " II" else ""),
		bot = spec[2],
		level = level or 0.85,
		style = style,
		beast = b.id,
		car = starters[b.id] or b.car,
		formLimit = if rival then rival.limit elseif level and level >= 0.86 then 4 else 2,
		talents = {},
		look = {},
		assist = true,
		trust = 100,
		champion = if rival then champion else nil,
	}
end
function Pilots.control(track, c, world, now)
	local spec = roster[c.entry.style]
	local pace = c.entry.level
	local view = 18 + c.v * 0.46
	local look = Track.at(track, c.s + view)
	local bend = look.turn
	local rival = c.entry.champion
	local target: number = math.clamp(bend * 100, -1, 1) * track.width * spec[3] * 0.63
	target += math.sin(now * 1.72 + c.index * 4.12) * (1 - pace) * 9
	local other
	c.corner = math.abs(bend) > 0.005
	if rival == "Rei" and c.corner then
		target *= 0.7
	end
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
	local drift = rival ~= "Rei"
		and math.abs(bend) > 0.005
		and math.abs(aim) > 2.1
		and math.sin(now * 2.15 - c.index) < spec[6] * 2 - 1
	if rival == "Runo" then
		drift = math.abs(bend) > 0.0045
			and c.charge < 1.25
			and math.abs(c.x) < track.width * 0.62
			and math.abs(steer) > 0.2
	end
	c.driver =
		{ gas = if c.v > cap + 5 then -0.41 elseif c.v < cap then 1 else 0.23, steer = steer, drift = drift }
	if c.h > 2 then
		Vehicle.action(c, "Trick")
	end
	local boost = (math.abs(bend) < 0.004 or other) and pace > 0.68
	if rival == "Runo" then
		boost = (c.draft or c.chain > 0 or not c.corner) and not drift and pace > 0.61
	elseif rival == "Rei" then
		boost = not c.corner and math.abs(c.x) < track.width * 0.46 and c.shield <= 0 and pace > 0.63
	end
	if c.nitro >= spec[7] and c.v > 35 and boost then
		Vehicle.action(c, "Boost")
	end
end
-- The race loop validates the decision through the same abilities and evolution state machine.
function Pilots.action(w, c)
	local id = c.entry.champion
	if c.primed then
		local reacts = c.entry.level > 0.84 or (id == "Rei" and c.form >= 2 and c.entry.level > 0.64)
		if reacts and c.threat.untilTime - w.now < 0.65 then
			return "Power"
		end
		return nil
	end
	local ready = c.form < c.entry.formLimit
		and c.energy >= Evolution.cost(c, w) + 2
		and c.v > 40
		and c.formCd <= 0
	local cast = c.v > 36 and c.powerCd <= 0
	if id == "Runo" then
		if ready and (c.drifting or c.chain > 0 or w.now > 7) then
			return "Evolve"
		end
		if cast and (c.draft or not c.corner and (c.combo > 0 or c.nitro < 25)) then
			return "Power"
		end
	elseif id == "Rei" then
		if c.form == 1 and c.corner and cast and c.shield <= 0 and c.effect <= 0 then
			return "Power"
		end
		if ready and (c.form == 1 and (not c.corner or c.shield > 0) or c.lap >= 2) then
			return "Evolve"
		end
		if cast and c.form > 1 then
			for _, opponent in w.cars do
				if opponent == c or opponent.out or opponent.finish or c.branch ~= opponent.branch then
					continue
				end
				local gap = opponent.s - c.s
				if c.form == 2 and gap > 0 and gap < 55 and math.abs(opponent.x - c.x) < 9 then
					return "Power"
				end
				if c.form == 3 and gap < 0 and gap > -61 then
					return "Power"
				end
			end
		end
	elseif ready then
		return "Evolve"
	elseif cast and (c.energy > 52 or c.form == 4 or c.form == c.entry.formLimit) then
		return "Power"
	end
	return nil
end
return Pilots
