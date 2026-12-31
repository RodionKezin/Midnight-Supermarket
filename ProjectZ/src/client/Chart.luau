local Z = game:GetService("ReplicatedStorage").Z
local Track = require(Z.Shared.Track)
local K = require(script.Parent.Kit)
local Chart = {}
-- Project the same arc-length spline that drives the suspension. The fork is always mapped.
function Chart.draw(root, t, x, y, size, thumbnail)
	local xmin, xmax, zmin, zmax = math.huge, -math.huge, math.huge, -math.huge
	for _, p in t.points do
		xmin, xmax = math.min(xmin, p.x), math.max(xmax, p.x)
		zmin, zmax = math.min(zmin, p.z), math.max(zmax, p.z)
	end
	local scale = size / math.max(xmax - xmin, zmax - zmin)
	local cx = x + size / 2 - (xmin + xmax) * scale * 0.5
	local cy = y + size / 2 - (zmin + zmax) * scale * 0.5
	local function xy(s, branch)
		local p = Track.position(t, s, 0, 0, branch)
		return cx + p.X * scale, cy + p.Z * scale
	end
	local function stroke(a, b, n, weight, col, branch)
		local ax, ay = xy(t.length * a, branch)
		for i = 1, n do
			local bx, by = xy((a + (b - a) * i / n) * t.length, branch)
			local distance = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2) + weight * 0.43
			K.box(
				root,
				(ax + bx - distance) / 2,
				(ay + by - weight) / 2,
				distance,
				weight,
				col,
				0.035,
				math.deg(math.atan2(by - ay, bx - ax))
			)
			ax, ay = bx, by
		end
	end
	local dt = if thumbnail then 33 else 56
	if not thumbnail then
		stroke(0, 1, dt, 7, K.ink, false)
	end
	stroke(0, 1, dt, if thumbnail then 3 else 2.5, if thumbnail then K.ice else K.paper, false)
	local fork = t.config.split
	stroke(fork.from, fork.to, 11, if thumbnail then 2 else 3, K.mint, true)
	local sx, sy = xy(0, false)
	local dia = if thumbnail then 6 else 10
	K.box(root, sx - dia * 0.5, sy - dia * 0.5, dia, dia, K.orange, 0, 45)
	return xy
end
function Chart.race(root, r, x, y, w)
	local xy = Chart.draw(root, r.track, x, y, w, false)
	local markers = {}
	for i = 1, #r.cars do
		local m = K.pill(root, 0, 0, 10, 10, K.milk)
		m.AnchorPoint = Vector2.new(0.5, 0.5)
		markers[i] = m
	end
	local prev
	return function()
		for i, c in r.cars do
			local m = markers[i]
			if prev ~= r.view then
				local own = i == r.view
				local d = if own then 18 else 10
				m.BackgroundColor3 = Color3.fromHex(
					if own
						then K.gold
						elseif c.entry.team == 1 then K.blue
						elseif c.entry.team == 2 then K.orange
						else K.milk
				)
				m.Size = UDim2.fromOffset(d, d)
				m.ZIndex = if own then 3 else 2
			end
			local ax, ay = xy(c.s, c.branch)
			m.Position = UDim2.fromOffset(ax, ay)
			m.Visible = not c.out
		end
		prev = r.view
	end
end
return Chart
