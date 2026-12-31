-- The road supplies a continuous contact patch. Both bots and players integrate
-- lateral momentum, relative heading, suspension and longitudinal speed here.
local Z = script.Parent.Parent
local Track = require(script.Parent.Track)
local Cars = require(Z.Config.Cars)
local Vehicle = {}
local clamp = math.clamp
local function approach(a, b, k, dt)
	return a + (b - a) * (1 - math.exp(-k * dt))
end
function Vehicle.create(entry, index)
	local row = math.floor((index - 1) / 3)
	return {
		index = index,
		entry = entry,
		s = -6 - row * 10,
		x = ((index - 1) % 3 - 1) * 10,
		v = 0,
		side = 0,
		yaw = 0,
		wheel = 0,
		pitch = 0,
		roll = 0,
		bounce = 0,
		spring = 0,
		h = 0,
		vy = 0,
		air = 0,
		fall = 0,
		safe = 0,
		branch = false,
		lap = 1,
		gates = 0,
		nextGate = 1,
		bestLap = 1e6,
		lapStart = 0,
		drifting = false,
		charge = 0,
		energy = 32,
		nitro = 35,
		boost = 0,
		draft = false,
		combo = 0,
		chain = 0,
		shield = 0,
		slow = 0,
		guard = 0,
		clean = 0,
		impact = 0,
		turning = 0,
		points = 0,
		form = 1,
		formCd = 0,
		formTime = 0,
		powerCd = 0,
		effect = 0,
		fx = "",
		anim = 0,
		accel = 1,
		pace = 1,
		grip = 1,
		steering = 1,
		mass = 1,
		recharge = 1,
		capacity = 100,
		defence = 1,
		driver = { gas = 0, steer = 0, drift = false },
		surface = "road",
		stats = {
			drift = 0,
			stunts = 0,
			clean = 0,
			cells = 0,
			slip = 0,
			crashes = 0,
			blasts = 0,
			powers = 0,
			megaPowers = 0,
			combo = 0,
			branches = 0,
			top = 0,
			perfect = 0,
			boosts = 0,
			evolutions = 0,
			highForm = 1,
			blocks = 0,
		},
		mastery = { 0, 0, 0, 0 },
		trick = false,
		perfect = false,
	}
end
function Vehicle.charge(c, n)
	c.energy = math.clamp(c.energy + n * c.recharge, 0, c.capacity)
end
function Vehicle.boost(c, duration)
	c.boost = math.min(3, math.max(c.boost, duration) + math.min(c.boost, duration) * 0.35)
	c.combo = if c.chain > 0 then math.min(c.combo + 1, 5) else 1
	c.chain = 4
	c.stats.combo = math.max(c.stats.combo, c.combo)
	c.stats.boosts += 1
end
function Vehicle.action(c, kind)
	if c.finish or c.out or c.fall > 0 then
		return false
	end
	if kind == "Boost" and c.nitro >= 25 and c.boost < 0.4 then
		c.nitro -= 25
		Vehicle.boost(c, 1.65)
		return true
	elseif kind == "Trick" and c.h > 1 and not c.trick and c.vy > -8 then
		c.trick = true
		c.trickAt = c.air
		return true
	end
	return false
end
function Vehicle.hit(c, seconds)
	if c.guard > 0 or c.shield > 0 or c.fall > 0 or c.finish or c.out then
		return false
	end
	c.slow = math.clamp(seconds / c.defence, 0.3, 1.8)
	c.guard = c.slow + 2.6
	c.impact = 0.35
	c.v *= 0.88
	return true
end
local function crash(c)
	if c.impact > 0 or c.shield > 0 then
		return
	end
	c.v *= 0.77
	c.impact = 0.65
	c.clean = 0
	c.charge = 0
	c.chain = 0
	c.stats.crashes += 1
end
local function drift(c, dt, steer, grip)
	local held = c.driver.drift and c.v > 24 and c.h <= 0 and (math.abs(steer) > 0.13 or c.drifting)
	if held then
		if not c.drifting then
			c.driftSign = math.sign(steer)
		end
		c.stats.drift += dt
		local focused = if steer * c.driftSign < 0 then 1.25 else 1
		local gain = dt * (0.45 + math.min(1.15, math.abs(c.side) * 0.04)) * focused * (c.driftGain or 1)
		c.charge = math.min(4, c.charge + gain)
		c.points += gain * 95 * (1 + c.combo * 0.12)
		c.nitro = math.min(100, c.nitro + gain * 10)
		Vehicle.charge(c, gain * 7.5)
	elseif c.drifting then
		if c.charge > 0.43 then
			Vehicle.boost(c, 0.35 + c.charge * 0.38)
		end
		c.charge = 0
	end
	c.drifting = held
	return if held then grip * 0.54 else grip
end
local function suspension(c, dt, slope)
	if c.h > 0 or c.vy > 0 then
		c.air += dt
		c.vy -= (if c.sail then 46 else 74) * dt
		c.h += c.vy * dt
		if c.h <= 0 then
			c.spring = math.clamp(c.vy * 0.19, -9, 0)
			c.h, c.vy, c.air = 0, 0, 0
			if c.trick then
				c.trick = false
				c.stats.stunts += 1
				c.points += 160
				Vehicle.charge(c, 18)
				Vehicle.boost(c, 1.15)
			end
		end
	end
	c.spring += (-c.bounce * 115 - c.spring * 13) * dt
	c.bounce += c.spring * dt
	c.pitch = approach(
		c.pitch,
		if c.h > 0
			then math.atan(c.vy / 105)
			else clamp((c.acceleration or 0) * 0.0011 - slope * 0.04, -0.12, 0.09),
		8,
		dt
	)
end
local function eventCrossing(track, c, before, time, world)
	local old = before / track.length
	local new = c.s / track.length
	local split = track.config.split
	local round = math.floor(new)
	if
		old < round + split.from
		and new >= round + split.from
		and c.x * split.side > track.width * 0.38
		and Track.open(c.lap)
	then
		c.branch = true
		c.stats.branches += 1
	elseif new >= round + split.to then
		c.branch = false
	end
	for i, event in track.config.events do
		local mark = round + event[1]
		if old >= mark or new < mark then
			continue
		end
		local kind = event[3]
		local delta = math.abs(c.x - Track.obstacle(event, time, track))
		if kind == "cell" and delta < 8 then
			c.stats.cells += 1
			Vehicle.charge(c, 18)
			c.nitro = math.min(100, c.nitro + 20)
		elseif kind == "ramp" and delta < 9 and c.v > 32 and c.h <= 0 then
			c.vy = math.min(41, 17 + c.v * 0.18)
			c.h = 0.12
			c.air = 0
		elseif kind == "bar" and delta < 6 and c.h < 2.7 then
			Vehicle.hit(c, 0.8)
		elseif kind == "crate" and delta < 5 and c.h < 2.5 and (world.broken[i] or 0) < time then
			world.broken[i] = time + 8
			if c.boost > 0 or c.form >= 3 then
				c.nitro = math.min(100, c.nitro + 12)
			elseif c.shield <= 0 then
				c.v *= 0.91
			end
			c.stats.blasts += 1
		end
	end
end
local timers = { "boost", "guard", "slow", "shield", "impact", "chain" }
function Vehicle.step(track, c, dt, time, world)
	if c.finish or c.out then
		return
	end
	if c.fall > 0 then
		c.fall = math.max(0, c.fall - dt)
		if c.fall == 0 then
			c.s, c.x, c.v, c.yaw, c.side, c.h, c.vy = c.safe, 0, 23, 0, 0, 0, 0
			c.branch, c.trick = false, false
			c.shield = 2
		end
		return
	end
	for _, k in timers do
		c[k] = math.max(0, c[k] - dt)
	end
	if c.chain <= 0 then
		c.combo = 0
	end
	local p = Track.at(track, c.s)
	local surface = Track.surface(track, c.s)
	c.surface = surface
	local car = Cars[c.entry.car]
	local gas = c.driver.gas
	local steer = c.driver.steer
	local assist = c.entry.assist
	local slick = if surface == "ice" then 0.5 elseif surface == "wet" then 0.76 else 1
	local grip = (if world.normal then 1 else car.grip)
		* c.grip
		* slick
		* (if world.weather == "Rain" and surface ~= "tunnel" then 0.9 else 1)
	grip = drift(c, dt, steer, grip)
	local air = c.h > 0
	local target = car.speed * c.pace * (if c.slow > 0 then 0.68 else 1)
	if world.normal then
		target *= 98 / car.speed
	end
	if c.draft then
		c.stats.slip += dt
		target += 6
		Vehicle.charge(c, dt * 4)
	end
	if c.boost > 0 then
		target += 23 + c.combo * 1.4
	end
	if c.branch then
		target += 8
	end
	local thrust = (if world.normal then 40 else car.drive) * c.accel
	local drive = math.max(gas, 0) * thrust * (1.24 - 0.74 * math.clamp(c.v / target, 0, 1))
	if c.boost > 0 then
		drive += 29
	end
	local drag = 3.5 + math.max(0, c.v - target) * 4 + math.max(0, -gas) * 68
	drag += math.abs(c.side) * 0.11 + (if c.drifting then 9 elseif c.driver.drift then 17 else 0)
	if gas <= 0 and c.boost <= 0 then
		drag += 9
	end
	-- Approach the edge under braking when assisted. A driver holding the racing line
	-- carries more speed than one relying solely on the safety correction.
	if assist and not air then
		local space = Track.halfWidth(track, c.s, c.branch) - math.abs(c.x + c.side * 0.39)
		drag += math.clamp((11 - space) * 7, 0, 52) * math.clamp(c.v / 65, 0, 1)
	end
	c.acceleration = if air then 0 else (drive - drag - p.slope * 33) / c.mass
	c.v = clamp(c.v + c.acceleration * dt, 0, 155)
	c.stats.top = math.max(c.stats.top, c.v)
	c.wheel = approach(c.wheel, steer, if c.drifting then 6 else 10, dt)
	local carTurn = if world.normal then 1 else car.turn
	local speedRatio = math.min(1, c.v / 32)
	local turnForce = c.wheel * c.steering * carTurn * (if c.drifting then 2.3 else 1.94)
	local auto = if assist then 0.4 else 0
	local center = if assist then math.clamp(-c.x * 0.014, -0.84, 0.84) * (1 - math.abs(steer)) else 0
	local headingRate = turnForce + center - p.turn * c.v * (1 - auto)
	if c.drifting then
		headingRate += c.driftSign * 0.49
	end
	c.yaw =
		clamp(c.yaw + dt * (headingRate * speedRatio - c.yaw * (if c.drifting then 2.9 else 4.1)), -1.03, 1.03)
	local sideTarget = c.v * math.sin(c.yaw) - c.v ^ 2 * p.turn * (0.008 / grip) + p.bank * 9
	if surface == "wind" then
		sideTarget += math.sin(2 * time) * 8
	end
	c.side = approach(c.side, sideTarget, if air then (if c.sail then 4.6 else 1.7) else 10 * grip, dt)
	c.x += c.side * dt
	local edge = Track.halfWidth(track, c.s, c.branch) - 2.4
	if math.abs(c.x) > edge then
		if surface == "bridge" and c.shield <= 0 then
			crash(c)
			c.fall = 1.15
			return
		end
		if math.abs(c.side) > 11 then
			crash(c)
		end
		local dir = math.sign(c.x)
		c.x = dir * (edge - 0.24)
		c.side = -dir * math.max(4, math.abs(c.side) * 0.28)
		c.yaw = -dir * 0.14
		c.v *= 1 - dt * 0.9
	end
	c.roll = approach(c.roll, clamp(c.side * 0.004 - p.turn * c.v * 0.09, -0.24, 0.24), 7, dt)
	suspension(c, dt, p.slope)
	local before = c.s
	local metric = math.clamp(1 - c.x * p.turn, 0.8, 1.32)
	local ground = math.sqrt(1 + p.slope ^ 2)
	c.s += dt * math.max(0, c.v * math.cos(c.yaw)) / (metric * ground) * (if c.branch then 1.09 else 1)
	eventCrossing(track, c, before, time, world)
	if math.abs(p.turn) > 0.0045 and c.v > 43 and c.impact <= 0 then
		c.clean += dt
		if c.clean >= 0.85 then
			c.stats.clean += 1
			c.clean = 0
			Vehicle.charge(c, 7)
			c.nitro = math.min(100, c.nitro + 6)
		end
	elseif math.abs(p.turn) < 0.001 then
		c.clean = 0
	end
	if c.v > 18 then
		Vehicle.charge(c, dt * 1.65)
		c.nitro = math.min(100, c.nitro + dt * 0.75 * (c.stamina or 1))
	end
end
return Vehicle
