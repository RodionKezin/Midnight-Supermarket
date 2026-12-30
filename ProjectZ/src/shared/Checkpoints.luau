--!strict
local Types = require(script.Parent.Types)
local CP = {}
function CP.advance(
	track: Types.Circuit,
	car: any,
	from: number,
	to: number,
	dt: number,
	now: number,
	laps: number
): boolean
	if car.finish or to < from or to - from > 220 * dt + 0.01 or car.fall > 0 then
		return false
	end
	local gate = track.gates[car.nextGate] + (car.lap - 1) * track.length
	if from >= gate or to < gate then
		return false
	end
	if car.nextGate < #track.gates then
		car.nextGate += 1
	else
		local stamp = now - dt * (to - gate) / (to - from)
		local lapTime = stamp - car.lapStart
		car.bestLap = math.min(car.bestLap, lapTime)
		car.lapStart = stamp
		if car.lap == laps then
			car.finish = stamp
			car.s = gate
		else
			car.lap += 1
			car.nextGate = 1
		end
	end
	car.gates += 1
	car.safe = gate
	return true
end
return CP
