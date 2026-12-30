local Competition = require(script.Parent.Competition)
local Track = require(script.Parent.Track)
local Checkpoints = require(script.Parent.Checkpoints)
local Pilots = require(script.Parent.Pilots)
local Vehicle = require(script.Parent.Vehicle)
local Rules = require(script.Parent.Parent.Config.Rules)
local Evolution = require(script.Parent.Evolution)
local Abilities = require(script.Parent.Abilities)
local Race = {}
function Race.create(spec)
	local track = Track.get(spec.course)
	local world = {
		id = spec.id,
		mode = spec.mode,
		track = track,
		normal = spec.mode == "Ranked",
		spec = spec,
		cars = {},
		broken = {},
		laps = spec.laps or 2,
		now = -spec.countdown,
		tick = 0,
		weather = "Clear",
		order = {},
		limit = spec.limit or math.max(120, track.config.par * (spec.laps or 2) * 2.5),
	}
	assert(#spec.entries <= Rules.MaxDrivers)
	for i, entry in spec.entries do
		local c = Vehicle.create(entry, i)
		world.cars[i], world.order[i] = c, c
	end
	return world
end
function Race.control(world, c, gas, steer, drift)
	if c.finish or c.out then
		return
	end
	if world.now < 0 and gas > 0.6 and c.driver.gas <= 0.6 then
		c.perfect = world.now > -0.46
	end
	if world.now < 0 and gas <= 0.6 then
		c.perfect = false
	end
	c.driver = { gas = gas, steer = steer, drift = drift }
	c.lastControl = world.now
end
function Race.action(world, c, kind)
	if world.now < 0 or world.done or c.out or c.finish or c.fall > 0 then
		return false
	end
	if kind == "Evolve" then
		return Evolution.evolve(world, c)
	end
	if kind == "Power" then
		return Abilities.cast(world, c)
	end
	return Vehicle.action(c, kind)
end
local function higher(a, b)
	if a.finish and b.finish and a.finish ~= b.finish then
		return a.finish < b.finish
	end
	if a.finish and not b.finish then
		return true
	end
	if b.finish and not a.finish then
		return false
	end
	if a.out ~= b.out then
		return not a.out
	end
	if a.out and b.out and a.cutAt ~= b.cutAt then
		return (a.cutAt or 0) > (b.cutAt or 0)
	end
	if a.gates ~= b.gates then
		return a.gates > b.gates
	end
	if a.s ~= b.s then
		return a.s > b.s
	end
	return a.index < b.index
end
function Race.rank(world)
	Competition.sort(world, higher)
	for i, c in world.order do
		c.place = i
	end
end
function Race.step(world, dt)
	if world.done then
		return
	end
	local prev = world.now
	world.now += dt
	world.tick += 1
	if world.now < 0 then
		return
	end
	if prev < 0 then
		for _, c in world.cars do
			if c.perfect and c.driver.gas > 0.6 then
				c.stats.perfect = 1
				Vehicle.boost(c, 1.35)
			end
		end
	end
	local time = world.now
	world.weather = if time % 58 > 30 and time % 58 < 48 then world.track.config.weather else "Clear"
	local remaining = 0
	for _, c in world.cars do
		if c.finish or c.out then
			continue
		end
		if c.entry.bot then
			if world.tick % 3 == c.index % 3 or prev < 0 then
				Pilots.control(world.track, c, world, time)
				if c.primed and c.entry.level > 0.84 and c.threat.untilTime - time < 0.65 then
					Abilities.cast(world, c)
				elseif c.form < c.entry.formLimit and c.energy >= Evolution.cost(c, world) + 2 and c.v > 40 then
					Evolution.evolve(world, c)
				elseif
					c.v > 36
					and c.powerCd <= 0
					and (c.energy > 52 or c.form == 4 or c.form == c.entry.formLimit)
				then
					Abilities.cast(world, c)
				end
			end
		elseif time - (c.lastControl or 0) > 0.48 then
			c.driver = { gas = 0, steer = 0, drift = false }
		end
		c.draft = false
		if c.v > 24 then
			for _, r in world.cars do
				local gap = r.s - c.s
				if
					r ~= c
					and not r.finish
					and not r.out
					and r.branch == c.branch
					and gap > 5
					and gap < 31
					and math.abs(r.x - c.x) < 5
				then
					c.draft = true
					break
				end
			end
		end
		Abilities.step(world, c, dt)
		Evolution.step(world, c, dt)
		local from = c.s
		Vehicle.step(world.track, c, dt, time, world)
		Checkpoints.advance(world.track, c, from, c.s, dt, time, world.laps)
		if not c.finish then
			remaining += 1
		end
	end
	Race.rank(world)
	Competition.tick(world)
	if world.order[1].finish and not world.endBy then
		world.endBy = world.now + (if world.mode == "Drift" then 34 else 24)
	end
	if world.spec.league and world.endBy and world.now >= world.endBy then
		world.done = true
	end
	if remaining == 0 or time >= world.limit then
		world.done = true
	end
end
function Race.results(world)
	Race.rank(world)
	local totals = Competition.teams(world)
	local list = {}
	for i, c in world.order do
		list[i] = {
			name = c.entry.name,
			bot = c.entry.bot,
			id = c.entry.id,
			index = c.index,
			finish = c.finish,
			place = i,
			points = math.floor(c.points),
			bestLap = if c.lapStart > 0 then c.bestLap else nil,
			out = c.out or false,
			form = c.stats.highForm,
			team = c.entry.team,
			teamWin = c.teamWin,
			teamScore = if totals then totals[c.entry.team] else nil,
		}
	end
	return list
end
return Race
