local Z = script.Parent.Parent
local Beasts = require(Z.Config.Bestiary).byId
local Vehicle = require(script.Parent.Vehicle)
local Evolution = require(script.Parent.Evolution)
local Abilities = {}
local function friends(c, r)
	return c.entry.team ~= nil and c.entry.team == r.entry.team
end
local function inRange(c, r, power)
	if r == c or r.out or r.finish or r.branch ~= c.branch or friends(c, r) then
		return false
	end
	local gap = r.s - c.s
	if math.abs(gap) > power.radius then
		return false
	end
	if power.offense == "wake" then
		return gap < 0 and math.abs(r.x - c.x) < 13
	end
	if power.offense == "cone" then
		return gap > 0 and math.abs(r.x - c.x) < 9 + 0.26 * gap
	end
	if power.offense == "lock" then
		return gap > 0
	end
	return true
end
local function mark(w, c, power)
	local best
	local function apply(target)
		if target.threat or target.guard > 0 or target.shield > 0 then
			return
		end
		target.primed = true
		target.threat = { untilTime = w.now + 1.12, source = c, location = target.x, power = power }
	end
	for _, r in w.cars do
		if inRange(c, r, power) then
			if power.offense ~= "lock" then
				apply(r)
			elseif not best or r.s < best.s then
				best = r
			end
		end
	end
	if best then
		apply(best)
	end
end
function Abilities.cast(w, c)
	if not Evolution.allowed(w, c) or w.spec.noPowers then
		return false
	end
	if c.primed and c.energy >= 5 then
		c.energy -= 5
		c.shield = math.max(c.shield, 1.4)
		c.threat, c.primed = nil, false
		c.stats.blocks += 1
		Vehicle.charge(c, 9)
		return true
	end
	if c.powerCd > 0 then
		return false, "Приём восстанавливается"
	end
	local b = Beasts[c.entry.beast]
	local power = b.powers[c.form]
	if c.energy < power.cost then
		return false, "Ядро ещё не заряжено"
	end
	c.energy -= power.cost
	c.powerCd = power.cd / (if w.normal then 1 else b.skill)
	c.stats.powers += 1
	local relay = if w.normal then 0 else (c.entry.talents and c.entry.talents.relay or 0)
	if relay > 0 then
		for _, r in w.cars do
			if r == c or (friends(c, r) and not r.out and not r.finish and math.abs(c.s - r.s) < 50) then
				Vehicle.charge(r, 3 * relay)
			end
		end
	end
	if c.form == 2 then
		c.stats.megaPowers += 1
	end
	c.effect = power.duration or 1.05
	c.fx = power.name
	c.gripBuff = power.grip
	c.paceBuff = power.pace
	if power.boost then
		Vehicle.boost(c, power.boost)
	end
	if power.tow then
		for _, r in w.cars do
			if r ~= c and friends(c, r) and not r.out and not r.finish then
				Vehicle.boost(r, power.tow)
				r.nitro = math.min(100, r.nitro + power.nitro)
			end
		end
	end
	if power.refund then
		Vehicle.charge(c, power.refund)
	end
	if power.jump and c.h <= 0 and c.v > 20 then
		c.h, c.vy, c.air = 0.15, power.jump, 0
	end
	if power.shield then
		c.shield = math.max(c.shield, power.shield)
	end
	if power.second then
		c.second = w.now + power.second
	end
	if power.cleanse then
		c.slow = 0
		c.impact = 0
	end
	if power.chain then
		c.chain = math.max(c.chain, power.chain)
	end
	if power.nitro then
		c.nitro = math.min(100, c.nitro + power.nitro)
	end
	if power.draft and c.draft then
		Vehicle.charge(c, power.draft)
		c.powerCd *= 0.45
	end
	if power.offense then
		mark(w, c, power)
	end
	if power.team then
		for _, r in w.cars do
			if r ~= c and friends(c, r) and not r.out then
				r.shield = math.max(r.shield, power.team)
				Vehicle.charge(r, 8)
			end
		end
	end
	return true
end
function Abilities.step(w, c, dt)
	c.powerCd = math.max(0, c.powerCd - dt)
	c.effect = math.max(0, c.effect - dt)
	if c.effect <= 0 then
		c.gripBuff, c.paceBuff = nil, nil
	end
	if c.second and w.now >= c.second then
		Vehicle.boost(c, 1.65)
		c.second = nil
	end
	local threat = c.threat
	if threat and w.now >= threat.untilTime then
		c.threat, c.primed = nil, false
		local source = threat.source
		if not source.out and math.abs(c.x - threat.location) < 7 and c.h < 2.5 then
			local element = Beasts[source.entry.beast].element
			local resonance = c.lastElement and element ~= c.lastElement and w.now - (c.lastHit or 0) < 8
			local duration = threat.power.slow + (if resonance then 0.22 else 0)
			if Vehicle.hit(c, duration) then
				c.lastHit, c.lastElement = w.now, element
				Vehicle.charge(source, if resonance then 14 else 6)
			end
		end
	end
end
return Abilities
