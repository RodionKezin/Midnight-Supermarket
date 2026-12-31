-- Individuals stand a few studs in front of their landmark. The pad is also the safe interaction point.
local V = Vector3.new
local Atlas = {
	regions = {
		Capital = {
			name = "Королевская столица",
			center = V(0, 0, 0),
			entry = "Academy",
			accent = "FFD46D",
		},
		Frontier = {
			name = "Огненный рубеж",
			center = V(865, 0, 0),
			entry = "Landing",
			accent = "FF9C58",
		},
	},
	people = {
		Veya = {
			name = "Вея",
			job = "Наставница",
			coat = "246C77",
			trim = "FCE5A6",
			hair = "ECE3D6",
			skin = "AC674A",
			hat = "plume",
		},
		Runo = {
			name = "Руно",
			job = "Соперник",
			coat = "D64242",
			trim = "FECE55",
			hair = "402C44",
			skin = "F5BC85",
			hat = "visor",
		},
		Kito = {
			name = "Кито",
			job = "Механик",
			coat = "D97936",
			trim = "352F4A",
			hair = "542E24",
			skin = "784C3A",
			hat = "goggles",
		},
		Iva = {
			name = "Ива",
			job = "Археолог",
			coat = "50427B",
			trim = "A8E0DD",
			hair = "3E3145",
			skin = "FFCE97",
			hat = "lens",
		},
		Nil = {
			name = "Ниль",
			job = "Курьер",
			coat = "167C8B",
			trim = "F7814B",
			hair = "CA622B",
			skin = "D48956",
			hat = "scarf",
		},
		Mist = {
			name = "Сумрак",
			job = "Неизвестный пилот",
			coat = "32314F",
			trim = "B6A5F2",
			hair = "151931",
			skin = "986950",
			hat = "mask",
		},
		Rei = {
			name = "Рэй",
			job = "Чемпион Рубежа",
			coat = "912639",
			trim = "FFCC68",
			hair = "192942",
			skin = "BB7051",
			hat = "crown",
		},
		Orr = {
			name = "Орр",
			job = "Хранитель измерения",
			coat = "255169",
			trim = "64E2EA",
			hair = "FBF1D7",
			skin = "678DA2",
			hat = "halo",
		},
	},
	order = {
		"Academy",
		"Workshop",
		"Fountain",
		"Archive",
		"Stadium",
		"Station",
		"Orchard",
		"Vault",
		"Garage",
		"Landing",
		"Forge",
		"Spring",
		"Crater",
		"Shrine",
		"Pit",
	},
	sites = {},
}
Atlas.gates = {}
for i = 1, 5 do
	Atlas.gates[i] = V(-37 - i * 12, 4.32, -9 + math.sin(i * 1.25) * 2.99)
end
Atlas.runes = {
	{
		id = "Dawn",
		region = "Capital",
		point = V(-41, 3.5, -111),
		name = "Рассвет",
		hint = "За дворцовой аркой",
	},
	{
		id = "Mine",
		region = "Frontier",
		point = V(-99, 3.5, 113),
		name = "Уголь",
		hint = "В пещере у шахты",
	},
	{
		id = "Steam",
		region = "Frontier",
		point = V(33, 3.5, 121),
		name = "Пар",
		hint = "В термальных купелях",
	},
}
local function site(id, region, name, x, z, npc, kind, yaw)
	local at = Atlas.regions[region].center + V(x, 0.5, z)
	local cf = CFrame.new(at) * CFrame.Angles(0, math.rad(yaw), 0)
	Atlas.sites[id] = {
		id = id,
		region = region,
		name = name,
		at = at,
		cf = cf,
		npc = npc,
		kind = kind,
		spawn = (cf * CFrame.new(0, 3.7, -9)) * CFrame.Angles(0, math.pi, 0),
	}
end
site("Academy", "Capital", "Академия", 0, -21, "Veya", "school", 180)
site("Workshop", "Capital", "Мастерская", -66, -53, "Kito", "shop", -135)
site("Fountain", "Capital", "Площадь чемпионов", 18, 40, "Nil", "square", 15)
site("Archive", "Capital", "Обсерватория", 84, -57, "Iva", "library", 125)
site("Stadium", "Capital", "Стадион", -114, 2, "Runo", "arena", -90)
site("Station", "Capital", "Вокзал", 123, 18, nil, "station", 90)
site("Orchard", "Capital", "Сад редукторов", -58, 78, nil, "park", -39)
site("Vault", "Capital", "Арка ордена", 64, 91, "Mist", "ruins", 28)
site("Garage", "Capital", "Депо", -7, 112, nil, "garage", 0)
site("Landing", "Frontier", "Перевал", -101, 4, nil, "station", -90)
site("Forge", "Frontier", "Древняя кузница", -42, -63, nil, "forge", -158)
site("Spring", "Frontier", "Тёплый источник", 27, 70, nil, "pool", 23)
site("Crater", "Frontier", "Кромка кратера", 88, -4, "Rei", "arena", 93)
site("Shrine", "Frontier", "Печать Z", 54, -86, "Orr", "ruins", 139)
site("Pit", "Frontier", "Лавовая шахта", -64, 74, nil, "mine", -43)
function Atlas.available(p, id)
	local site = Atlas.sites[id]
	return site ~= nil
		and (
			site.kind == "station"
			or id == "Stadium"
			or id == "Academy"
			or p.story.flags["visit_" .. id] == true
		)
end
function Atlas.closest(point, region)
	local near, dist = nil, math.huge
	for _, id in Atlas.order do
		local loc = Atlas.sites[id]
		if loc.region == region then
			local dx = (point - loc.at).Magnitude
			if dx < dist then
				near, dist = loc, dx
			end
		end
	end
	return near, dist
end
return Atlas
