local Route = { browse = 12, ready = 23, exit = 8, patience = 32 }
function Route.shelfX(index)
	return index * 20 - 50
end

-- x, z, facing vector and walk cycle flag
function Route.sample(customer, now)
	local side = if customer.lane == 1 then -1 else 1
	local x = Route.shelfX(customer.shelf) - 5 * side
	local check = 16 * side
	local points, elapsed
	if customer.left then
		elapsed = now - customer.left
		points = { { 0, check, 19 }, { 1, 8 * side, 19 }, { 3, 8 * side, 30 }, { 4, 0, 30 }, { 8, 0, 54 } }
	else
		elapsed = now - customer.start
		points = {
			{ 0, 0, 54 },
			{ 5, 0, 14 },
			{ 9, x, 14 },
			{ 12, x, -5 },
			{ 15, x, -5 },
			{ 18, x, 14 },
			{
				22,
				check,
				14,
			},
			{
				23,
				check,
				19,
			},
		}
	end
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		if elapsed < b[1] then
			local t = math.max(0, (elapsed - a[1]) / (b[1] - a[1]))
			local dx, dz = b[2] - a[2], b[3] - a[3]
			if dx == 0 and dz == 0 then
				return x, -5, side, 0, false
			end
			return a[2] + dx * t, a[3] + dz * t, dx, dz, true
		end
	end
	local last = points[#points]
	return last[2], last[3], 0, 1, false
end
return Route
