-- Radial roads are the same ones Kingdom.build creates. The origin of each region is its plaza.
local Z = game:GetService("ReplicatedStorage").Z
local Atlas = require(Z.Config.Atlas)
local K = require(script.Parent.Kit)
local AtlasMap = {}
local function road(panel, x, y, dx, dy, col, thickness)
	local distance = math.sqrt(dx * dx + dy * dy)
	if distance < 1 then
		return
	end
	return K.box(
		panel,
		x + (dx - distance) / 2,
		y + (dy - thickness) / 2,
		distance,
		thickness,
		col,
		0.08,
		math.deg(math.atan2(dy, dx))
	)
end
function AtlasMap.draw(app, root, locate, goal)
	local tall = app.vertical
	local w, h = if tall then math.min(724, app.w - 36) else 541, if tall then math.min(720, app.h - 702) else 652
	local map = K.box(
		root,
		if tall then (app.w - w) / 2 else app.w - w - 18,
		if tall then (app.h - 674 - h) / 2 else (app.h - 652) / 2,
		w,
		h,
		K.ink,
		0.04
	)
	local region = Atlas.regions[app.region]
	local hot = app.region == "Frontier"
	local radius = if tall then math.min(286, (h - 118) / 2) else 245
	local scale = radius / 182
	local cx, cy = w * 0.5, h / 2 - 15
	local land = if hot then "633E43" else "215456"
	local coast = if hot then "985244" else "28717A"
	local function xy(point)
		local offset = point - region.center
		return cx + offset.X * scale, cy + offset.Z * scale
	end
	K.box(map, 0, 0, w, 5, region.accent)
	K.pill(map, cx - radius - 5, cy - radius - 5, (radius + 5) * 2, (radius + 5) * 2, coast)
	K.pill(map, cx - radius, cy - radius, radius * 2, radius * 2, land)
	for i = -3, 3 do
		local dx = i * radius / 4
		local reach = math.sqrt(radius * radius - dx * dx)
		K.box(map, cx + dx, cy - reach, 1.5, reach * 2, coast, 0.26)
		K.box(map, cx - reach, cy + dx, reach * 2, 1.5, coast, 0.26)
	end
	local stops = {}
	for _, id in Atlas.order do
		local site = Atlas.sites[id]
		if site.region ~= app.region then
			continue
		end
		table.insert(stops, site)
		local x, y = xy(site.at)
		road(map, cx, cy, x - cx, y - cy, if goal == site then K.gold else K.ice, if goal == site then 6 else 3)
	end
	K.pill(map, cx - 9, cy - 9, 18, 18, K.milk)
	for i, site in stops do
		local x, y = xy(site.at)
		local current = goal == site
		local b = K.button(map, x - 25, y - 25, 50, 50, tostring(i), function()
			locate(site.id)
		end, if current then "prime" elseif Atlas.available(app.p, site.id) then "light" else "dark")
		b.Name = "Pin_" .. site.id
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = b
	end
	local char = app.player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and (hrp.Position - region.center).Magnitude <= 196 then
		local x, y = xy(hrp.Position)
		-- Offset the marker when the player stands directly on a numbered stop.
		local closest, distance = Atlas.closest(hrp.Position, app.region)
		if distance < 29 then
			local bx, by = xy(closest.at)
			x, y = bx + 28, by - 24
		end
		K.pill(map, x - 12, y - 12, 24, 24, K.ink)
		K.pill(map, x - 8, y - 8, 16, 16, K.mint)
	end
	K.text(
		map,
		18,
		14,
		120,
		38,
		if hot then "02   /   РУБЕЖ" else "01   /   СТОЛИЦА",
		17,
		K.ice,
		K.code
	)
	K.text(map, w - 93, 14, 73, 36, "↑   С", 20, K.milk, K.bold, "center")
	K.pill(map, 26, h - 44, 15, 15, K.mint)
	K.text(map, 50, h - 53, 88, 32, "Ты", 19, K.milk, K.bold)
	K.text(map, 123, h - 54, w - 150, 34, "Цель    " .. goal.name, 19, K.gold, K.heavy, "right")
end
return AtlasMap
