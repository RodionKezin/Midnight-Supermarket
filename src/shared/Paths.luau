-- Paths are flat x,z arrays in travel order. One server transition replaces
-- a complete leg. No per-frame replication or dependence on client collisions.
local Store = require(if script then script.Parent.Store else "./Store")
local Paths = {
	-- Keep the first stop well inside the aisle and room for three more
	-- baskets, even when the people ahead are waiting for the same item.
	shelfStops = { -2, 1.4, 4.8, -5.4 },
}

local function length(dx, dz)
	return math.sqrt(dx * dx + dz * dz)
end

function Paths.travel(c, mode, path, now)
	c.mode, c.since, c.path = mode, now, path
	local distance = 0
	for i = 3, #path, 2 do
		distance += length(path[i] - path[i - 2], path[i + 1] - path[i - 1])
	end
	c.due = now + distance / c.speed
end

function Paths.stop(c, mode, now, duration, dx, dz)
	local p = c.path
	c.path = { p[#p - 1], p[#p] }
	c.mode, c.since, c.due = mode, now, now + duration
	c.dx, c.dz = dx, dz
end

function Paths.sample(c, now)
	local p = c.path
	local travel = math.max(0, now - c.since) * c.speed
	local dx, dz = 0, 1
	for i = 3, #p, 2 do
		local x, z = p[i - 2], p[i - 1]
		local d = length(p[i] - x, p[i + 1] - z)
		if d > 0.001 then
			dx, dz = (p[i] - x) / d, (p[i + 1] - z) / d
			if travel < d then
				return x + dx * travel, z + dz * travel, dx, dz, true
			end
			travel -= d
		end
	end
	if #p == 2 then
		dx, dz = c.dx, c.dz
	end
	return p[#p - 1], p[#p], dx, dz, false
end

function Paths.enter()
	return { 3, 39, 3, 29, 3, 10 }
end

function Paths.shop(dept, z)
	local x = Store.departments[dept].stop
	return { 3, 10, x, 10, x, z }
end

function Paths.emptyExit(dept, z)
	local x = Store.departments[dept].stop
	return { x, z, x, 9, 7, 9, 7, 39 }
end

function Paths.line(dept, z, lane, slot)
	local x = Store.departments[dept].stop
	local register = Store.counters[lane]
	local side = if lane == 1 then 1 else -1
	return {
		x,
		z,
		x,
		8.5,
		register + side * (slot - 1) * 3.8,
		8.5,
		register + side * (slot - 1) * 3.8,
		12.45,
	}
end

function Paths.advance(c, lane, slot)
	local x, z = Paths.sample(c, c.due)
	return { x, z, Store.counters[lane] + (if lane == 1 then 1 else -1) * (slot - 1) * 3.8, 12.45 }
end

function Paths.leave(lane)
	local x = Store.counters[lane]
	local side = if lane == 1 then -1 else 1
	local outer = x + side * 7.6
	-- Exit around the far end of the belt, away from the next customer.
	return { x, 12.45, outer, 12.45, outer, 21, 7, 21, 7, 39 }
end
return Paths
