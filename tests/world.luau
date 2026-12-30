-- Static reachability test in the built place. Upright padded boxes approximate
-- a player; the test does not emulate Humanoid movement or moving door timing.
local place = require("./Place")
local world = place.import(place.game.ServerScriptService.Server.Map)()
local Shared = place.game.ReplicatedStorage.Shared
local Store = place.import(Shared.Store)
local Focus = place.import(Shared.Focus)
local Paths = place.import(Shared.Paths)
local V = place.r.Vector3.new
local hulls, parts, lights = {}, 0, 0
local function hull(p, cf)
	local pos = cf.Position
	local right, back = cf.RightVector, -cf.LookVector
	local w, h, d = p.Size.X / 2, p.Size.Y / 2, p.Size.Z / 2
	return {
		p = p,
		x = pos.X,
		y = pos.Y,
		z = pos.Z,
		ax = right.X,
		az = right.Z,
		bx = back.X,
		bz = back.Z,
		w = w,
		h = h,
		d = d,
	}
end
for _, v in world.map:GetDescendants() do
	if v:IsA("BasePart") then
		assert(v.Anchored)
		parts += 1
		if v.CanCollide then
			local cf = v.CFrame
			for _, door in world.doors do
				if v.Parent == door.model then
					cf += V(door.offset, 0, 0)
				end
			end
			if cf.Position.Y + v.Size.Y * 0.5 > 0.55 and cf.Position.Y - v.Size.Y * 0.5 < 6.15 then
				table.insert(hulls, hull(v, cf))
			end
		end
	elseif v:IsA("Light") then
		lights += 1
	end
end
print("Map:", parts, "anchored parts,", #hulls, "obstacles in walk band,", lights, "lights")
local function blocked(x, z, radius)
	for _, v in hulls do
		local dx, dz = x - v.x, z - v.z
		if
			math.abs(dx * v.ax + dz * v.az) < v.w + radius
			and math.abs(dx * v.bx + dz * v.bz) < v.d + radius
		then
			return v.p
		end
	end
	return nil
end
local function visible(head, p)
	local count = math.ceil((V(p.x, p.y, p.z) - head).Magnitude / 0.055)
	for i = 0, count do
		local t = i / count
		local x, y, z = head.X + (p.x - head.X) * t, head.Y + (p.y - head.Y) * t, head.Z + (p.z - head.Z) * t
		for _, v in hulls do
			local dx, dz = x - v.x, z - v.z
			if
				math.abs(y - v.y) < v.h
				and math.abs(dx * v.ax + dz * v.az) < v.w
				and math.abs(dx * v.bx + dz * v.bz) < v.d
			then
				return false
			end
		end
	end
	return true
end
local function key(x, z)
	return x + z * 1024
end
local queue = { { 10, -32 } }
local reached = { [key(10, -32)] = true }
local cursor = 1
while cursor <= #queue do
	local a = queue[cursor]
	cursor += 1
	for _, offset in { { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } } do
		local x, z = a[1] + offset[1], a[2] + offset[2]
		local id = key(x, z)
		if not reached[id] and math.abs(x) < 60 and z < 57 and z > -65 and not blocked(x, z, 1.34) then
			reached[id] = true
			table.insert(queue, { x, z })
		end
	end
end
local errors = {}
local tested = 0
for id, p in Store.sites do
	local views = 0
	for _, a in queue do
		local head = V(a[1], 4.8, a[2])
		if Focus.inRange(head, p) and visible(head, p) then
			views += 1
			if views >= 3 then
				break
			end
		end
	end
	if views < 3 then
		table.insert(errors, "Can't reach or see " .. id)
	end
	tested += 1
end
for i = 1, 4 do
	local x = Store.spawn[1] + ((i - 1) % 2 - 0.5) * 2.75
	local z = Store.spawn[2] - math.floor((i - 1) / 2) * 2.6
	local head = V(x, 4.8, z)
	assert(
		not blocked(x, z, 1.2) and Focus.inRange(head, Store.sites.punch) and visible(head, Store.sites.punch),
		"punch " .. i
	)
end
local function check(path)
	local c = { speed = 1 }
	Paths.travel(c, "test", path, 0)
	for t = 0, c.due, 0.15 do
		local x, z = Paths.sample(c, t)
		local hit = blocked(x, z, 1.43)
		if hit then
			table.insert(errors, string.format("Route %.1f %.1f hits %s", x, z, hit:GetFullName()))
			break
		end
	end
end
check(Paths.enter())
for i in Store.departments do
	for _, z in Paths.shelfStops do
		check(Paths.shop(i, z))
		check(Paths.emptyExit(i, z))
		for lane = 1, 2 do
			for slot = 1, 2 do
				check(Paths.line(i, z, lane, slot))
			end
		end
	end
end
check(Paths.leave(1))
check(Paths.leave(2))
assert(#errors == 0, table.concat(errors, "\n"))
print("OK ·", tested, "points have >=3 sightlines. All 4 spawn slots and shopper paths clear.")
require("./route")(place, reached, key, visible)
