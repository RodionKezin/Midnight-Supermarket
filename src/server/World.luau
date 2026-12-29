local shared = game.ReplicatedStorage.Shared
local Kit = require(shared.Kit)
local Route = require(shared.Route)
local Config = require(shared.Config)
local V, CF = Vector3.new, CFrame.new
local M, F = Enum.Material, Enum.NormalId
local ink, steel, cream, mint, red = "16283A", "526375", "D9DECC", "52F6CD", "EF5548"
local function build()
	local map = Instance.new("Model")
	map.Name = "Midnight"
	map.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local world = { map = map, doors = {}, prompts = {} }
	local function block(name, x, y, z, w, h, d, color, material, solid)
		return Kit.part(map, name, V(w, h, d), CF(x, y, z), color, material, solid)
	end
	local function wall(x, z, w, d)
		block("Partition", x, 7, z, w, 14, d, "829595", M.Concrete, true)
		block("Skirting", x, 0.6, z, w + 0.1, 1.2, d + 0.1, ink, M.Metal)
		block("Stripe", x, 9, z, w + 0.12, 0.36, d + 0.12, "198880")
	end
	local function board(text, x, y, z, w, h, color, face)
		local p = block("Sign", x, y, z, w, h, 0.25, color or ink)
		Kit.sign(p, text, face)
		return p
	end
	local function prompt(p, kind, index, label, verb)
		local q = Instance.new("ProximityPrompt")
		q.Name = "Work"
		q:SetAttribute("Kind", kind)
		q:SetAttribute("Index", index)
		q.ActionText = verb
		q.ObjectText = label
		q.HoldDuration = if kind == "cash" then 1.2 else 0.65
		q.MaxActivationDistance = 8
		q.RequiresLineOfSight = false
		q.Enabled = true
		q.Parent = p
		table.insert(world.prompts, q)
	end
	local function light(p, color, range, power)
		local l = Instance.new("PointLight")
		l.Color = Color3.fromHex(color)
		l.Range, l.Brightness = range, power
		l.Parent = p
	end
	-- Interior shell and staff passage
	block("Terrazzo", 0, -0.35, -9, 101, 0.7, 91, "A9B6B1", M.Marble, true)
	block("Roof", 0, 14, -9, 102, 1, 92, steel, M.Concrete, true)
	for i = -9, 9 do
		block("Grout", i * 5, 0.01, -9, 0.035, 0.02, 90, "718787")
	end
	for z = -53, 33, 5 do
		block("Grout", 0, 0.01, z, 100, 0.02, 0.035, "718787")
	end
	wall(0, -54, 100, 1)
	for _, s in { -1, 1 } do
		wall(s * 50, -9, 1, 90)
		wall(s * 27, -29, 46, 1)
		wall(s * 16.5, -46, 0.7, 16)
		block("Aisle guide", s * 3, 0.035, 1, 0.14, 0.035, 62, "E8BC4F")
	end
	board("СКЛАД   /   ПЕРСОНАЛ   /   ОХРАНА", 0, 10, -28.6, 26, 2)
	for i, title in { "ПЕРСОНАЛ", "СКЛАД", "ОХРАНА" } do
		local x = (i - 2) * 33
		wall(x - 10, -38, 13, 0.6)
		wall(x + 10, -38, 13, 0.6)
		board(title, x, 9, -38, 13, 2, "116961")
		block("Worktop", x, 3, -51, 19, 0.45, 4, "AB835B", M.Wood, true)
		for _, s in { -1, 1 } do
			block("Cabinet", x + 7 * s, 1.4, -51, 4, 2.8, 3.5, steel, M.Metal, true)
		end
	end
	for i = 1, 5 do
		local x = -48 + i * 2.4
		block("Locker", x, 4, -42, 2.3, 8, 3, "456D76", M.Metal, true)
		board("0" .. i, x, 6, -40.45, 1, 0.7)
		block("Handle", x + 0.7, 4, -40.4, 0.15, 1, 0.15, cream)
	end
	for i = 1, 3 do
		local cup = block("Cup", -35 + i, 3.8, -50, 0.95, 0.75, 0.75, red)
		cup.Shape = Enum.PartType.Cylinder
		cup.Orientation = V(0, 0, 90)
		if i == 2 then
			prompt(cup, "job", 3, "Кухня", "Вымыть кружки")
		end
	end
	for i = -1, 1 do
		Kit.sign(
			block("Monitor", 33 + i * 5, 5.4, -51, 4.8, 3, 0.5, ink),
			"CAM 0" .. (i + 2) .. "  •  REC",
			nil,
			mint
		)
		block("Feed", 33 + i * 5, 4.45, -50.7, 4, 0.07, 0.05, mint, M.Neon)
	end
	prompt(
		block("Console", 33, 3.5, -49.5, 4, 0.3, 1, steel),
		"job",
		2,
		"Охрана",
		"Перезапустить"
	)
	for i = -2, 2 do
		local x = i * 5
		block("Pallet", x, 0.28, -44, 4.7, 0.55, 4, "B58559", M.WoodPlanks, true)
		for j = 1, if i == 0 then 1 else 2 do
			local y = 2 + (j - 1) * 3
			local box = block("Freight", x, y, -44, 4.1, 2.9, 3.6, "B88148", M.Wood, true)
			block("Tape", x, y, -44, 0.55, 3, 3.7, "E4C68F")
			if i == 0 then
				prompt(box, "box", 1, "Склад", "Взять коробку")
			end
		end
	end
	prompt(
		board("НАКЛАДНАЯ", 0, 4, -50, 5, 1.4, red),
		"job",
		4,
		"Поставка",
		"Принять"
	)
	-- Product batches are tagged so the client can shift a whole row at once.
	local colors = { "F3C854", "DF5A54", "45BCAA", "8071C9", "E3833F" }
	for i, title in Config.shelves do
		local x = Route.shelfX(i)
		block("Rack", x, 3, -5, 0.45, 6, 26, steel, M.Metal, true)
		block("Plinth", x, 0.5, -5, 4, 1, 26, ink, M.Metal, true)
		for tier = 1, 3 do
			local y = tier * 1.75 - 1
			block("Tray", x, y, -5, 4, 0.22, 26, cream, M.Metal, true)
			for _, side in { -1, 1 } do
				block("Price rail", x + side * 2, y, -5, 0.07, 0.25, 26, "EBA642")
				for n = 1, 9 do
					local z = n * 2.8 - 19
					local pack =
						block("Pack", x + side, y + 0.85, z, 1.42, 1.4, 2.35, colors[(tier + n + i) % 5 + 1])
					if i % 2 == 0 then
						pack.Shape = Enum.PartType.Cylinder
						pack.Size = V(1.4, 1.35, 1.35)
						pack.Orientation = V(0, 0, 90)
					end
					local tag = block("Label", x + side * 1.69, y + 0.85, z, 0.08, 0.48, 1.15, cream)
					for _, obj in { pack, tag } do
						obj.Name = "Goods"
						obj:SetAttribute("Shelf", i)
						obj:SetAttribute("Batch", if n % 2 == 0 then 1 else 2)
					end
				end
			end
		end
		local header = board("0" .. i .. "   " .. title, x, 7, 8, 8, 1.6)
		Kit.sign(header, "0" .. i .. "   " .. title, F.Front)
		prompt(block("Restock", x, 3, 8, 4, 4, 0.3, "167D79"), "stock", i, title, "Пополнить")
	end
	for i = 1, 7 do
		local z = i * 6 - 27
		block("Chiller", -47.5, 4, z, 4, 8, 5.95, steel, M.Metal, true)
		block("Cold glass", -45.46, 4, z, 0.1, 6, 5.35, "305774", M.Glass)
		block("LED", -45.35, 7, z, 0.15, 0.14, 5, mint, M.Neon)
		block("Grip", -45.2, 4, z + 2, 0.2, 2, 0.18, cream, M.Metal)
		for h = 2, 6, 2 do
			block("Drinks", -45.37, h, z, 0.1, 0.65, 3.5, colors[(h + i) % 5 + 1])
		end
		if i == 4 then
			prompt(
				block("Thermostat", -45, 4, z, 1, 1, 1, ink),
				"job",
				1,
				"Холодильник",
				"Измерить"
			)
		end
	end
	for i = 1, 2 do
		local x = if i == 1 then -16 else 16
		block("Till", x, 1.5, 23, 11, 3, 3.8, "14746C", M.Metal, true)
		block("Belt", x, 3, 23, 11.3, 0.25, 4, ink, M.Metal, true)
		block("Scanner", x, 3.2, 23, 2, 0.12, 2, red, M.Neon)
		local screen = board("КАССА   0" .. i, x, 4.45, 24, 4, 1.8)
		Kit.sign(screen, "0" .. i, F.Front, mint)
		prompt(screen, "cash", i, "Касса 0" .. i, "Пробить товар")
		block("Printer", x + 3, 3.65, 23, 1.5, 1, 1.5, steel)
		block("Pole", x - 4, 5, 23, 0.2, 10, 0.2, ink, M.Metal)
		local flag = board("0" .. i, x - 4, 10, 23, 3, 2.5, red)
		Kit.sign(flag, "0" .. i, F.Front)
	end
	for i = 1, 6 do
		local b = block("Basket", 24, 1 + i * 0.35, 30, 3, 1.65, 2, "DF6838", M.DiamondPlate)
		block("Rim", 24, 1.8 + i * 0.35, 30, 3.15, 0.14, 2.15, ink)
		if i == 6 then
			prompt(b, "job", 5, "Корзины", "Собрать")
		end
	end
	-- Produce islands along the east wall, clear of the shopper routes.
	for row = 1, 3 do
		local z = row * 11 - 27
		local tint = ({ "E94E36", "91BC53", "FFB33C" })[row]
		local name = ({ "ЯБЛОКИ", "ЛАЙМЫ", "АПЕЛЬСИНЫ" })[row]
		block("Crate", 44, 1.35, z, 6, 2.7, 8, "946148", M.WoodPlanks, true)
		for _, side in { -1, 1 } do
			block("Rim", 44 + side * 3, 2.8, z, 0.2, 0.8, 8.3, "D5975C", M.Wood)
			block("Rim", 44, 2.8, z + side * 4, 6, 0.8, 0.25, "D5975C", M.Wood)
		end
		for a = -2, 2 do
			for b = -3, 3 do
				local h = 3.6 - (a * a + b * b) * 0.055
				block("Fruit", 44 + a, h, z + b, 1, 1, 1, tint).Shape = Enum.PartType.Ball
			end
		end
		block("Signpost", 47, 4, z, 0.22, 4, 0.22, ink)
		Kit.sign(block("Produce", 47, 6, z, 0.2, 1.6, 6, "105456"), name, F.Left)
	end
	for _, x in { -40, 40 } do
		local duct = block("Duct", x, 12.4, -4, 54, 1.2, 1.2, steel, M.Metal)
		duct.Shape = Enum.PartType.Cylinder
		duct.Orientation = V(0, 90, 0)
		for z = -28, 20, 8 do
			local ring = block("Clamp", x, 12.4, z, 0.3, 1.35, 1.35, ink, M.Metal)
			ring.Shape = Enum.PartType.Cylinder
			ring.Orientation = V(0, 90, 0)
		end
	end
	for _, x in { -25, -20 } do
		block("Stool", x, 1, -47, 0.4, 2, 0.4, steel, M.Metal, true)
		local seat = block("Seat", x, 2, -47, 0.45, 2.4, 2.4, "C06A44", M.Fabric, true)
		seat.Shape = Enum.PartType.Cylinder
		seat.Orientation = V(0, 0, 90)
	end
	for _, x in { -32, 32 } do
		block("CCTV", x, 11, 32, 1, 3, 1, ink, M.Metal)
		local camera = block("Camera", x, 9.6, 32, 1.4, 1.1, 2.4, cream, M.Metal)
		camera.Orientation = V(-24, x, 0)
		local lens = block("Lens", x, 9.6, 32, 1, 0.72, 0.72, ink)
		lens.Shape = Enum.PartType.Cylinder
		lens.CFrame = camera.CFrame * CF(0, 0, -1.1) * CFrame.Angles(0, math.pi / 2, 0)
	end
	-- Night-shift wayfinding, visible from either end of the corridor.
	for _, x in { -12, 12 } do
		local sign = block("Wayfinding", x, 7, -33, 0.25, 1.6, 6, ink)
		Kit.sign(
			sign,
			if x < 0 then "ПЕРСОНАЛ" else "ОХРАНА",
			if x < 0 then F.Right else F.Left,
			mint
		)
	end
	for _, x in { -38, 38 } do
		block("Column", x, 5.5, 41, 1.3, 11, 1.3, steel, M.Metal, true)
		for y = 1, 4, 1.5 do
			block("Safety", x, y, 41, 1.4, 0.5, 1.4, "FFC452")
		end
	end
	-- Glazed frontage and sliding leaves
	for _, s in { -1, 1 } do
		local window = block("Window", 28 * s, 6, 36, 44, 12, 0.4, "477F8E", M.Glass, true)
		window.Transparency = 0.63
		for x = 6, 50, 11 do
			block("Frame", s * x, 6, 36, 0.45, 12, 0.7, ink, M.Metal, true)
		end
		block("Frost", 28 * s, 3, 36, 44, 0.8, 0.5, "209988")
		local door = block("Door", s * 3, 5, 35.3, 6, 10, 0.38, "79B7BF", M.Glass, true)
		door.Transparency = 0.46
		for _, p in
			{
				door,
				block("DoorBand", s * 3, 3, 35.3, 6, 0.48, 0.45, mint, M.Neon),
				block("Edge", s * 0.15, 5, 35.3, 0.24, 10, 0.42, ink),
			}
		do
			table.insert(world.doors, { p = p, base = p.CFrame, offset = V(s * 6, 0, 0) })
		end
	end
	block("Header", 0, 12, 36, 101, 4, 1.5, ink, M.Metal, true)
	block("Canopy", 0, 11, 40, 80, 0.7, 8, "10736D", M.Metal, true)
	block("Trim", 0, 11, 44, 80, 0.2, 0.15, mint, M.Neon)
	board("M I D N I G H T    /    24", 0, 14, 41, 42, 5, ink)
	block("Mat", 0, 0.06, 32, 13, 0.1, 5, ink, M.Fabric)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "ClockIn"
	spawn.Anchored, spawn.Neutral, spawn.CanCollide = true, true, false
	spawn.Size, spawn.Position = V(7, 0.2, 4), V(0, 0.2, 26)
	spawn.Duration, spawn.Transparency = 0, 1
	spawn.Parent = map
	world.spawn = spawn
	for x = -36, 36, 18 do
		for z = -45, 27, 18 do
			local lamp = block("Strip", x, 12.7, z, 9, 0.22, 1.3, "DDFCF5", M.Neon)
			if (x + z + 9) % 36 == 0 then
				light(lamp, "DBFFF7", 29, 1.65)
			end
		end
	end
	-- Empty street
	block("Asphalt", 0, -0.1, 82, 180, 0.2, 90, "283543", M.Asphalt, true)
	for _, s in { -1, 1 } do
		for i = 1, 6 do
			block("Parking", s * i * 12, 0.04, 67, 0.18, 0.04, 22, "C6BE99")
			block("Stop", s * (i * 12 + 6), 0.35, 57, 6, 0.7, 1, "ABA292", M.Concrete, true)
		end
		for _, x in { 21, 65 } do
			block("Post", s * x, 9, 50, 0.48, 18, 0.48, ink, M.Metal, true)
			light(block("Sodium", s * x, 18, 50, 4, 0.4, 2, "FFC479", M.Neon), "FFA563", 38, 3)
		end
		local x = s * 42
		block("Car", x, 2, 66, 8, 2.6, 15, if s == 1 then "803D43" else "405E74", M.Metal, true)
		block("Cabin", x, 4, 66, 7, 2.7, 8, ink, M.Glass, true)
		for _, a in { -1, 1 } do
			block("Headlamp", x + a * 2.7, 2, 58.45, 2, 0.65, 0.2, cream)
			for _, z in { 61, 71 } do
				block("Tire", x + a * 3.9, 1.45, z, 1, 2.9, 2.9, "131A22", M.Rubber, true).Shape =
					Enum.PartType.Cylinder
			end
		end
	end
	for i = -5, 5 do
		local h = math.random(26, 70)
		block("City", i * 24, h / 2, 126, 23, h, 20, "1D283C", M.Concrete, true)
		for j = 1, 6 do
			block(
				"Apartment",
				i * 24 + math.random(-4, 4) * 2,
				math.random(2, math.floor(h / 4)) * 4,
				115.9,
				2,
				2,
				0.15,
				"C19A68",
				M.Neon
			)
		end
	end
	for _, v in { { 0, 114, 180, 1 }, { 0, -60, 180, 1 }, { -90, 27, 1, 174 }, { 90, 27, 1, 174 } } do
		block("Boundary", v[1], 18, v[2], v[3], 36, v[4], ink, nil, true).Transparency = 1
	end
	map.Parent = workspace
	return world
end
return build
