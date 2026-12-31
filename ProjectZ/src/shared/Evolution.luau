local Z = script.Parent.Parent
local Vehicle = require(script.Parent.Vehicle)
local Beasts = require(Z.Config.Bestiary).byId
local Cars = require(Z.Config.Cars)
local Forms = require(Z.Config.Forms)
local Evolution = {}
local function talents(c, w)
	return if w.normal then {} else c.entry.talents
end
function Evolution.allowed(w, c)
	return not w.done and w.now >= 0 and not c.finish and not c.out and c.fall <= 0
end
function Evolution.cost(c, w)
	local f = Forms[c.form + 1]
	return if f then f.cost - (talents(c, w).focus or 0) * 2 else 0
end
function Evolution.evolve(w, c)
	if not Evolution.allowed(w, c) or c.form >= 4 then
		return false
	end
	local nextForm = c.form + 1
	local spec = Forms[nextForm]
	if nextForm > c.entry.formLimit or c.entry.trust < spec.trust then
		return false, "Форма ещё не открыта"
	end
	if w.spec.noForms or c.v < 8 then
		return false, "Нужно набрать скорость"
	end
	if c.formCd > 0 or c.anim > 0 then
		return false, "Ядро перестраивается"
	end
	local cost = Evolution.cost(c, w)
	if c.energy < cost then
		return false, "Нужно энергии: " .. cost
	end
	c.energy -= cost
	c.form = nextForm
	c.formCd = if nextForm == 4 then 5.5 else 3.4
	local beast = Beasts[c.entry.beast]
	c.formTime = spec.duration * (if w.normal then 1 else beast.stability) + (talents(c, w).focus or 0)
	c.anim = 1
	c.shield = math.max(c.shield, 0.75)
	c.stats.evolutions += 1
	c.stats.highForm = math.max(nextForm, c.stats.highForm)
	c.powerCd = math.min(c.powerCd, 1.05)
	return true
end
local function motion(c, b, now, dt, weather)
	local pace, grip, steer = 0, 0, 0
	if b.motion == "soar" and c.boost > 0.6 and c.h <= 0 and c.v > 46 and c.flight <= 0 then
		c.vy, c.h, c.air, c.flight = 22, 0.21, 0, 2.8
	elseif b.motion == "surf" then
		if c.drifting then
			pace = 0.08
			steer = 0.17
		end
		if c.surface == "wet" or weather == "Rain" then
			grip = 0.32
		end
	elseif b.motion == "roll" then
		local load = math.min(1, c.v / 83)
		grip = 0.26 * load
		c.slow = math.max(0, c.slow - 0.71 * load * dt)
		steer = -0.06 * load
		pace = 0.054 * load
	elseif b.motion == "sail" then
		if c.h > 0 then
			steer = 0.24
		elseif c.surface == "wind" then
			pace = 0.08
		end
	elseif b.motion == "skate" then
		grip = 0.34
		steer = if c.drifting then 0.22 else 0.06
		if c.surface == "ice" then
			pace = 0.09
		end
	elseif b.motion == "pulse" and math.abs(c.wheel) < 0.32 then
		pace = if now % 1.64 < 0.76 then 0.115 else -0.015
	end
	return pace, grip, steer
end
local function approach(c, key, value, k)
	c[key] += (value - c[key]) * k
end
function Evolution.step(w, c, dt)
	local b = Beasts[c.entry.beast]
	local skills = talents(c, w)
	local motor = if w.normal then 0 else (c.entry.motor or 0)
	if not c.flight then
		c.flight = 0
		c.weight = Cars[c.entry.car].weight
		c.capacity = if w.normal then 100 else b.battery + 5 * (skills.energy or 0)
		c.recharge = (if w.normal then 1 else b.regen) * (1 + 0.055 * (skills.energy or 0))
		c.defence = if w.normal then 1 else b.armor
		c.stamina = if w.normal then 1 else b.stamina
		c.driftGain = (if w.normal then 1 else b.drift) * (1 + 0.065 * (skills.drift or 0))
	end
	c.formCd = math.max(0, c.formCd - dt)
	c.anim = math.max(0, c.anim - dt)
	c.flight = math.max(0, c.flight - dt)
	c.mastery[c.form] += dt
	if c.form > 1 then
		c.formTime = math.max(0, c.formTime - dt)
		if c.formTime == 0 then
			c.form = 1
			c.formCd = 4
			c.anim = 0.45
		end
	end
	local pace, grip, steer = 0, 0, 0
	c.sail = c.form == 4 and b.motion == "sail"
	if c.form == 4 then
		pace, grip, steer = motion(c, b, w.now, dt, w.weather)
	end
	local bonus = 0
	if b.motion == "soar" and c.boost > 0 then
		bonus = 3.6
	elseif b.motion == "skate" and (c.surface == "ice" or c.clean > 0.01) then
		bonus = 3.8
	elseif b.motion == "pulse" and (c.draft or c.combo >= 2) then
		bonus = 4
	elseif b.motion == "surf" and (c.drifting or c.surface == "wet" or w.weather == "Rain") then
		bonus = 3
	elseif b.motion == "roll" and c.v > 87 then
		bonus = 2.48
	elseif b.motion == "sail" and (c.h > 0 or c.draft) then
		bonus = 5.22
	end
	if c.v > 15 and bonus > 0 then
		Vehicle.charge(c, bonus * dt)
	end
	local f = Forms[c.form]
	local ease = 1 - math.exp(-dt * 5)
	approach(c, "pace", f.speed * (if w.normal then 1 else b.speed) + pace + (c.paceBuff or 0), ease)
	approach(
		c,
		"accel",
		f.accel * (if w.normal then 1 else b.accel) + 0.035 * (skills.launch or 0) + 0.018 * motor,
		ease
	)
	approach(c, "grip", f.grip * (if w.normal then 1 else b.grip) + grip + (c.gripBuff or 0), ease)
	approach(c, "mass", f.mass * (if w.normal then 1 else 1 + (c.weight - 1) * 0.38), ease)
	approach(c, "steering", f.turn * (if w.normal then 1 else b.turn) + steer + 0.03 * (skills.tech or 0), ease)
	c.recharge = f.regen * (if w.normal then 1 else b.regen) * (1 + 0.055 * (skills.energy or 0))
end
return Evolution
