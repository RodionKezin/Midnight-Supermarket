-- A conservative two-stud grid of the built districts. Only static walk clearance is
-- evaluated here. Steps, avatar dimensions and streaming require a Studio pass.
local function openPaths(T, district, region)
	local blocked, visited, queue = {}, {}, {}
	local stride, step = 201, 2
	local function cell(x, z)
		return (math.round(z / step) + 100) * stride + math.round(x / step) + 100
	end
	for _, part in district:GetDescendants() do
		if not part:IsA("BasePart") or not part.CanCollide then
			continue
		end
		local cf = part.CFrame
		local h = part.Size * 0.5
		local p = cf.Position - region.center
		local up, right, look = cf.UpVector, cf.RightVector, cf.LookVector
		local function extent(r, u, l)
			return math.abs(r) * h.X + math.abs(u) * h.Y + math.abs(l) * h.Z
		end
		local dy = extent(right.Y, up.Y, look.Y)
		if p.Y + dy < 2.62 or p.Y - dy > 5.6 then
			continue
		end
		local dx = extent(right.X, up.X, look.X) + 1.2
		local dz = extent(right.Z, up.Z, look.Z) + 1.2
		for i = math.ceil((p.X - dx) / step), math.floor((p.X + dx) / step) do
			for j = math.ceil((p.Z - dz) / step), math.floor((p.Z + dz) / step) do
				local x, z = i * step - p.X, j * step - p.Z
				local function overlaps(axis)
					local a, b = axis.X, axis.Z
					local length = math.sqrt(a * a + b * b)
					if length < 0.0001 then
						return true
					end
					a, b = a / length, b / length
					local limit = extent(a * right.X + b * right.Z, a * up.X + b * up.Z, a * look.X + b * look.Z)
					return math.abs(a * x + b * z) <= limit + 1.2
				end
				if overlaps(right) and overlaps(look) and overlaps(up) then
					blocked[cell(i * step, j * step)] = true
				end
			end
		end
	end
	local function position(v)
		return cell(v.X, v.Z)
	end
	local atlas = T.use(T.Z.Config.Atlas)
	local base = position(atlas.sites[region.entry].spawn.Position - region.center)
	assert(not blocked[base], region.entry .. " blocked")
	local head = 1
	visited[base] = 0
	queue[1] = base
	while head <= #queue do
		local here = queue[head]
		head += 1
		for _, off in { 1, -1, stride, -stride } do
			local target = here + off
			if visited[target] or blocked[target] then
				continue
			end
			local i, j = target % stride - 100, math.floor(target / stride) - 100
			if i * i + j * j > 87 * 87 then
				continue
			end
			visited[target] = visited[here] + step
			table.insert(queue, target)
		end
	end
	return function(v, id)
		local nearest = math.huge
		for dx = -4, 4, step do
			for dz = -4, 4, step do
				if dx * dx + dz * dz <= 16 then
					nearest = math.min(nearest, visited[cell(v.X + dx, v.Z + dz)] or math.huge)
				end
			end
		end
		assert(nearest < 475, id .. " unreachable from " .. region.entry)
	end
end
return function(T, test)
	local atlas = T.use(T.Z.Config.Atlas)
	local root = T.use(T.S.Kingdom).build(T.r.Instance.new("Folder"))
	for name, region in atlas.regions do
		test("walk from " .. region.entry .. " to each site, gate and rune", function()
			local reach = openPaths(T, root[name], region)
			for _, site in atlas.sites do
				if site.region == name then
					reach(site.spawn.Position - region.center, site.id)
				end
			end
			for _, rune in atlas.runes do
				if rune.region == name then
					reach(rune.point, rune.id)
				end
			end
			if name == "Capital" then
				for i, point in atlas.gates do
					reach(point, "gate " .. i)
				end
			end
		end)
	end
	root:Destroy()
	test("gondolas use separate lanes, stay on the line and counterbalance", function()
		local d = require("./Display")()
		local transit = d.T.use(d.T.C.Transit)
		for id in atlas.regions do
			local line = transit.build(d.T.world.Workspace, id, 3)
			assert(#line.cars == 2 and #line.model:GetDescendants() < 350)
			for _, o in line.model:GetDescendants() do
				if o:IsA("BasePart") then
					assert(not (o.CanCollide or o.CanQuery or o.CanTouch))
				end
			end
			local min, max = math.huge, 0
			for _ = 1, 480 do
				transit.step(line, 0.1)
				local sum = 0
				for _, item in line.cars do
					local v = line.axis:PointToObjectSpace(item.model.PrimaryPart.CFrame.Position)
					assert(math.abs(v.X - 7 * item.side) < 0.001 and math.abs(v.Y) < 0.001)
					assert(-v.Z >= 7.998 and -v.Z < line.span - 7.998)
					if item.side == 1 then
						min = math.min(min, -v.Z)
						max = math.max(max, -v.Z)
					end
					sum -= v.Z
				end
				assert(math.abs(sum - line.span) < 0.002)
			end
			assert(max - min > line.span - 17)
			line.model:Destroy()
		end
	end)
	test("hub refresh keeps one local skyline and releases it on exit", function()
		local d = require("./Display")()
		local a, world = d.app, d.T.world.Workspace
		a.region = "Capital"
		a.p = { settings = { quality = 3 } }
		a.hubScene(true)
		local first = world.Skyline
		assert(first:FindFirstChild("Coach"))
		a.hubScene(true)
		assert(first == world.Skyline)
		a.region = "Frontier"
		a.hubScene(true)
		assert(first.Parent == nil and world.Skyline:FindFirstChild("Ore"))
		a.p.settings.quality = 1
		a.hubScene(true)
		assert(#world.Skyline:GetDescendants() <= 40 and not world.Skyline:FindFirstChild("Ore"))
		a.hubScene(false)
		assert(not world:FindFirstChild("Skyline"))
	end)
end
