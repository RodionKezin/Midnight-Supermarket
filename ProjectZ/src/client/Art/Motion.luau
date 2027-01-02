-- Local poses only. Durations and the public clip names double as an animation interface.
local Stride = require(script.Parent.Stride)
local Rig = require(script.Parent.Rig)
local G = require(game:GetService("ReplicatedStorage").Z.Shared.Geometry)
local Motion = {}
local A, C = CFrame.Angles, CFrame.new
local sin, cos, pi = math.sin, math.cos, math.pi
Motion.clips = {
	{ "Idle", "Дыхание", 4.4 },
	{ "Walk", "Шаг", 2.8 },
	{ "Run", "Бег", 2.2 },
	{ "Jump", "Прыжок", 1.3 },
	{ "Landing", "Приземление", 1.1 },
	{ "Sleep", "Сон", 5.4 },
	{ "Happy", "Радость", 2.2 },
	{ "Alert", "Тревога", 1.8 },
	{ "Interaction", "Знакомство", 2.7 },
	{ "Ability", "Приём", 2.4 },
	{ "Victory", "Победа", 3.8 },
	{ "Defeat", "Поражение", 3.2 },
	{ "Transformation", "Превращение", 2.1 },
}
local alias = { Rest = "Sleep", Joy = "Happy", Surprise = "Alert", Greet = "Interaction" }
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function sample(rig, time: number, state, speed, car, reverse)
	if state ~= rig.action or time < (rig.lastTime or time) - 0.12 then
		local previous = rig.action
		rig.action = state
		rig.since = time
		rig.fade = if not previous then 0 elseif state == "Sleep" or previous == "Sleep" then 0.52 else 0.161
		for _, j in rig.bones do
			j.from = j.delta or C()
		end
	end
	local t = math.max(0, time - rig.since)
	local b = rig.b
	local sleeping = state == "Sleep"
	local hurt = if state == "Defeat" then 1 else 0
	local dash = if state == "Run" then 1 elseif state == "Walk" then 0.48 else 0
	local clock = if sleeping then time * 1.58 elseif state == "Alert" then time * 4.8 else time * 2.67
	local beat = sin(clock)
	local elation = if state == "Victory" or state == "Happy" then 1 else 0
	local nod = if state == "Interaction" then sin(t * 7.13) else 0
	local alert = if state == "Alert" then 1 else 0
	local charge = if state == "Ability" then math.sin(math.min(t * 2.92, pi)) else 0
	local hop = if state == "Jump" then math.sin(math.min(pi, t * 2.99)) else 0
	local land = if state == "Landing" then math.max(0, 1 - t * 2.09) ^ 2 else 0
	local rest = if sleeping then 1 else 0
	local beatRate = if b.shape == "dragon" then 1 elseif b.shape == "lynx" then 1.274 else 0.92
	local phase = time * (if dash > 0.6 then 12.34 else 7.89) * beatRate
	local awaken = math.clamp(reverse or 0, 0, 1)
	local flare = sin(awaken * pi)
	local fold = smooth((awaken - 0.22) / 0.74)
	local steering = car and (car.wheel or 0) or 0
	local v = math.min(1, (speed or 0) / 90)
	local glance = sin(time * 1.17) * 0.124 * (1 - 0.8 * dash)
	local blink = rest > 0 or (time % 3.851 < 0.141 and t > 0.22) or (hurt > 0 and t > 0.73)
	local hum = if car then math.clamp((car.energy or 0) / math.max(1, car.capacity or 100), 0, 1) else 0.66
	local dt = math.clamp(time - (rig.lastTime or time), 0, 0.12)
	if b.shape == "lynx" then
		rig.dynamo = ((rig.dynamo or 0) + dt * (0.8 + hum * hum * 6.3 + v * 2.9 + charge * 9)) % (2 * pi)
	end
	local glee = math.sin(t * 5.03) * elation
	local leap = if rig.role == "Driver" then 0 else hop
	local lift = flare * (if rig.form == 4 then 1.4 else 0.58)
	-- In a race the server already supplied height. Never jump twice.
	if not car or car.showcase then
		lift += leap * 1.72 * rig.scale
	end
	local body = C(0, lift, 0)
	if rig.form == 3 and b.shape ~= "beetle" and b.shape ~= "lynx" then
		body *= C(0, 0.193 + 0.119 * sin(time * 4.741), 0) * A(fold * 0.12, 0, -steering * 0.118)
	end
	local function joint(j)
		local k, d = j.kind, j.side
		local rank = j.source.rank or 1
		local sz = j.scale
		local stride = sin(phase + (if d < 0 then pi else 0))
		if k == "body" or k == "pilot" then
			local strideHeight = math.abs(cos(phase)) * 0.118 * dash
			local y = 0.042 * beat
				+ strideHeight
				+ 0.182 * math.abs(glee)
				- 0.483 * rest
				- 0.229 * land
				- 0.086 * hurt
			if k == "pilot" then
				y *= 0.33
			end
			return C(0, y * sz, 0)
				* A(
					-0.029 * beat - 0.118 * dash - 0.142 * rest + 0.097 * charge - 0.14 * hurt,
					0.031 * sin(time),
					-0.032 * sin(time * 1.19) - steering * 0.142
				)
		elseif k == "neck" then
			return A(
				0.054 * beat - 0.223 * rest + 0.147 * charge + 0.186 * flare - 0.143 * hurt,
				glance * 0.48,
				glee * 0.106
			)
		elseif k == "head" then
			return A(
				0.041 * beat
					+ 0.09 * dash
					- 0.34 * rest
					- 0.25 * hurt
					+ 0.128 * nod
					+ 0.196 * charge
					+ 0.091 * alert
					+ 0.117 * glee,
				glance - 0.21 * steering + 0.19 * nod + 0.31 * rest,
				0.033 * beat - 0.181 * glee + 0.142 * rest - 0.14 * nod
			)
		elseif k == "jaw" then
			return A(
				-(
						0.013
						+ 0.036 * (1 + beat)
						+ 0.297 * charge
						+ 0.24 * flare
						+ 0.085 * dash
						+ 0.124 * elation
						+ 0.096 * alert
					) * (1 - rest),
				0,
				0
			)
		elseif k == "eye" then
			Rig.eyelid(j, blink)
			return C(0, 0, -0.02 * sz * alert)
		elseif k == "arm" or k == "grip" then
			local hand = if d > 0 then nod * 0.5 else 0
			local reach = if k == "grip" then 0.19 else 1
			return A(
				(-0.381 * dash * stride + 0.361 * elation + 0.56 * charge + 0.171 * hop) * reach,
				-0.082 * d,
				d
						* (0.073 + 0.043 * beat + (0.86 * elation + hand + 0.49 * flare + 0.27 * alert + 0.21 * hop) * reach)
					+ steering * 0.18
			)
		elseif k == "fore" then
			return A(
				0.101 + 0.131 * beat + 0.342 * charge + 0.191 * elation + 0.307 * hop - 0.137 * dash * stride,
				0,
				-d * 0.05
			)
		elseif k == "hand" then
			return A(0.071 * sin(time * 1.971) - 0.293 * charge, 0, -d * 0.048)
		elseif k == "frontLeg" or k == "rearLeg" then
			return Stride.leg(rig, j, phase, dash, rest, hop, land, charge, fold, steering)
		elseif k == "pad" then
			return Stride.pad(rig, j)
		elseif k == "elbow" or k == "ankle" then
			return j.turn
		elseif k == "guard" or k == "mantle" then
			local strength = if k == "mantle" then 1 else 0.37
			return A(
				strength * (0.044 * beat - 0.062 * dash + 0.219 * charge),
				d * (0.437 * fold - 0.277 * charge) * strength,
				d * (0.037 * beat + 0.287 * flare - 0.148 * rest)
			)
		elseif k == "thigh" then
			return A(
				0.541 * dash * stride + 0.493 * rest + 0.33 * leap + 0.084 * land + 0.321 * flare,
				0,
				d * (0.045 + 0.086 * glee)
			)
		elseif k == "hock" then
			return A(
				-0.416 * dash * math.max(0, stride) - 0.955 * rest - 0.476 * leap - 0.161 * land - 0.488 * flare,
				0,
				0
			)
		elseif k == "foot" then
			return A(-0.24 * dash * stride + 0.614 * rest + 0.164 * leap, 0, -d * 0.045)
		elseif k == "wing" then
			local flap = sin(time * (2.253 + v * 4.771))
			return A(
				0.054 * beat,
				0.291 * d * fold - 0.193 * d * rest,
				d
					* (
						0.081 * flap
						+ 0.196 * charge
						+ 0.17 * glee
						- 0.342 * rest
						- 0.245 * fold
						+ 0.271 * flare
						+ 0.157 * leap
					)
			)
		elseif k == "sail" then
			return A(
				0.051 * beat,
				-d * (0.811 * fold + 0.419 * rest),
				d * (0.078 * sin(time * 3.83) - 0.551 * fold - 0.291 * rest + 0.311 * charge + 0.135 * flare)
			)
		elseif k == "tail" then
			return A(
				-0.053 * sin(time * 2.63 - rank * 0.751) + 0.019 - 0.049 * elation,
				-0.139 * sin(time * 2.04 - rank * 0.54) + 0.241 * rest + 0.102 * steering,
				0
			)
		elseif k == "rotor" then
			return A(d * ((rig.dynamo or 0) + 2 * pi * fold), 0, 0)
		elseif k == "aerial" then
			local twitch = hum * (0.5 + 0.5 * sin(time * 3.7 + d)) ^ 12
			return A(
				0.21 * dash + 0.19 * fold - 0.37 * charge,
				-d * 0.06 * twitch,
				d * (0.114 * beat - 0.275 * rest + 0.292 * twitch)
			)
		elseif k == "ear" then
			return A(
				-0.061 * sin(time * 3.01 + d) - 0.34 * rest + 0.146 * alert,
				d * 0.091 * charge,
				d * (0.04 * beat - 0.1 * alert - 0.32 * rest)
			)
		elseif k == "tendril" then
			return A(
				0.084 * sin(time * 3.462),
				d * (0.053 * cos(time * 2.8) - 0.251 * charge),
				d * (0.052 * beat - 0.159 * rest)
			)
		elseif k == "flame" then
			return A(0.134 * sin(time * 7.793), 0.147 * sin(time * 4.75), 0.138 * cos(time * 5.7))
		elseif k == "panel" then
			local sweep = if rig.form == 3 then 1.13 else 0.647
			return C(d * 0.493 * sin(fold * pi), 0.476 * fold, 0.822 * fold)
				* A(0.24 * fold, -d * fold * sweep, d * (0.802 * fold + 0.027 * beat) + steering * 0.053)
		elseif k == "steer" or k == "wheel" then
			local s = car and car.s or 0
			local q = if k == "steer" then fold else fold * fold
			return C(-d * q * 0.62, q * 0.37, 0)
				* A(0, if k == "steer" then -steering * 0.351 else 0, d * 0.71 * sin(q * pi))
				* A(-s / (j.source.radius or 1), 0, 0)
		elseif k == "core" then
			return A(0, 0, 0.054 * beat + 2 * pi * fold + 0.028 * hum * sin(time * 4.522))
		elseif k == "motor" then
			return C(0, 0, fold * 0.442) * A(0, 0, 0)
		elseif k == "cowl" then
			return C(0, 0.1 * flare, 0) * A(0.119 * fold, 0, 0)
		end
		return C()
	end
	local blend = if rig.fade > 0 then smooth(t / rig.fade) else 1
	rig.lastTime = time
	return body,
		function(j)
			local target = joint(j)
			j.delta = if blend < 1 then j.from:Lerp(target, blend) else target
			return j.delta
		end
end
function Motion.play(rig, cf, time, state, speed, close, car, reverse)
	if not close then
		rig.model:PivotTo(cf)
		return
	end
	local body, pose = sample(rig, time, alias[state] or state, speed, car, reverse)
	Rig.pose(rig, cf * body, pose, true)
end
function Motion.race(rig, cf, c, time, close)
	local t = math.clamp(c.anim or 0, 0, 1)
	local air = (c.h or 0) > 0.297
	if rig.wasAir and not air then
		rig.landAt = time
	end
	rig.wasAir = air
	local name = c.clip
		or (
			if c.finish
				then "Victory"
				elseif t > 0 then "Transformation"
				elseif air then "Jump"
				elseif rig.landAt and time - rig.landAt < 0.31 then "Landing"
				elseif c.impact > 0 then "Alert"
				elseif c.effect > 0 then "Ability"
				elseif c.v > 5 then "Run"
				else "Idle"
		)
	Motion.play(rig, cf, time, name, c.v, close, c, t)
	local field = rig.field
	field.Transparency = if c.primed then 0.47 elseif c.shield > 0 then 0.761 elseif c.effect > 0 then 0.886 else 1
	if field.Transparency < 1 then
		field.Color = G.color(if c.primed then "FF5927" else rig.b.light)
	end
end
return Motion
