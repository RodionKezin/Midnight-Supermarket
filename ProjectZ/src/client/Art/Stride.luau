-- Two-link leg in the sagittal plane. Reach is clamped only when the ankle leaves its envelope.
local Stride = {}
local A = CFrame.Angles
local V = Vector3.new
local function length(v)
	return math.sqrt(v.Y * v.Y + v.Z * v.Z)
end
local function angle(v)
	return math.atan2(-v.Z, -v.Y)
end
local function hinge(a, b, r)
	return math.acos(math.clamp((a * a + r * r - b * b) / (2 * a * r), -1, 1))
end
function Stride.solve(first, last, target, sign)
	local a, b = length(first), length(last)
	local r = math.clamp(length(target), math.abs(a - b) + 0.00001, a + b - 0.00001)
	local line = angle(target)
	local firstTurn = line + sign * hinge(a, b, r) - angle(first)
	local secondTurn = line - sign * hinge(b, a, r) - angle(last) - firstTurn
	return firstTurn, secondTurn
end
function Stride.leg(rig, j, phase: number, dash, rest, hop, land, charge, fold, steering)
	local front = j.kind == "frontLeg"
	local kind = if front then "F" else "B"
	local side = if j.side < 0 then "L" else "R"
	local knee = rig.byName["Knee" .. kind .. side]
	local pad = rig.byName["Pads" .. kind .. side]
	local body = j.parent.frame
	local floor = rig.bones[1].frame
	local step = phase + (if j.side < 0 then math.pi else 0) + (if front then 0 else math.pi)
	if rig.b.shape == "lynx" and dash > 0.6 then
		-- A four beat gallop with a short delay between the leading and trailing paws.
		step = phase * 0.74 + (if front then 0 else math.pi * 0.93) + (if j.side < 0 then 0.91 else 0)
	end
	local reach = dash * 0.554 * math.cos(step)
	local height = math.max(0, math.sin(step)) * 0.413 * dash
	local target = pad.source.center * rig.scale
	if rig.b.shape == "wolf" and rig.form == 4 then
		-- A skating stroke slides out and back rather than lifting the runner like a paw.
		height *= 0.27
		reach *= 0.76
	elseif rig.b.shape == "lynx" then
		height *= 1.47
		reach *= 1.46
	end
	local sign = if front then -1 else 1
	local crouch = hop * 0.64 + fold * 0.47 + rest * 0.146 + charge * 0.087
	target += V(0, height + crouch, reach + sign * (rest * 0.38 + hop * 0.246 + land * 0.144)) * j.scale
	local goal = body:PointToObjectSpace(floor * target) - j.offset.Position
	local a, b = Stride.solve(knee.offset.Position, pad.offset.Position, goal, sign)
	knee.turn = A(b, 0, 0)
	pad.pitch = height * 0.481 + hop * 0.321
	pad.yaw = if front then -0.188 * steering else 0
	return A(a, 0, 0)
end
function Stride.pad(rig, j)
	local level = j.parent.frame:ToObjectSpace(rig.bones[1].frame).Rotation
	return level * A(j.pitch or 0, j.yaw or 0, 0)
end
return Stride
