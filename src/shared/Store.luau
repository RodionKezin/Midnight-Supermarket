-- Catalog prices are integer cents. Signs and tills use the same retail codes.
local Store = {
	maxStaff = 4,
	duration = 540,
	closing = 75,
	reach = 7.8,
	counters = { -13, 21 },
	printDelay = 0.36,
	spawn = { 10, -32.35 },
	rows = {
		{ x = -18, title = "BREAKFAST", color = "884D40" },
		{ x = -6, title = "PANTRY", color = "385456" },
		{ x = 9, title = "HOME", color = "53614B" },
	},
	-- Targets on the sales floor. The staff face and the shopper stop can differ.
	departments = {
		{ name = "01  Завтраки", stop = -22, shelf = -18, goods = { "brew", "oats", "tea" } },
		{ name = "02  Бакалея", stop = -10, shelf = -6, goods = { "beans", "tuna", "soup" } },
		{ name = "03  Для дома", stop = 13, shelf = 9, goods = { "cells", "soap", "towel" } },
		{ name = "Холодильники", stop = -30, shelf = -35, goods = { "milk", "soda", "ice" } },
		{ name = "Пекарня", stop = 31, shelf = 36, goods = { "bread", "bagel", "pie" } },
		{ name = "Фрукты", stop = 21.5, shelf = 26, goods = { "apple", "pear", "lemon" } },
	},
	products = {
		brew = { "Кофе", "NORTH", 349, "tin", "783E36" },
		oats = { "Овсянка", "SUN UP", 189, "box", "B58341" },
		tea = { "Чай", "CREEK", 215, "box", "3E6357" },
		beans = { "Фасоль", "BOB'S", 79, "tin", "864D3F" },
		tuna = { "Тунец", "BAY", 109, "can", "3F5C76" },
		soup = { "Суп", "HEN", 119, "tin", "AC843E" },
		cells = { "Батарейки", "DASH", 259, "box", "A46533" },
		soap = { "Мыло", "IRIS", 135, "bottle", "718C88" },
		towel = { "Салфетки", "MIST", 99, "wrap", "ACAA8B" },
		milk = { "Молоко", "GLEN", 149, "carton", "D1CBB8" },
		soda = { "Лимонад", "FIZZ", 95, "bottle", "854B36" },
		ice = { "Эскимо", "PEAK", 125, "wrap", "758DA1" },
		bread = { "Хлеб", "RIVER", 169, "loaf", "AE7542" },
		bagel = { "Бейгл", "LOOP", 69, "loaf", "C79050" },
		pie = { "Пирог", "MAY", 295, "tray", "B88455" },
		apple = { "Яблоки", "ORCHARD", 109, "fruit", "993E35" },
		pear = { "Груши", "HILLS", 139, "fruit", "8B9249" },
		lemon = { "Лимон", "GOLD", 49, "fruit", "CAB34B" },
	},
	cameras = {
		{ title = "01  ВХОД", eye = { 12.2, 8.65, 30.6 }, aim = { 4.8, 3.6, 26.6 } },
		{ title = "02  КАССЫ", eye = { -18.6, 9.5, 23.9 }, aim = { -10, 3.6, 14.3 } },
		{ title = "03  РЯДЫ", eye = { 1, 10, -13 }, aim = { -6, 3, 4 } },
		{ title = "04  ПРИЁМКА", eye = { 13, 9, -43 }, aim = { -4, 3, -47 } },
	},
}

export type Station = {
	x: number,
	y: number,
	z: number,
	label: string,
	reach: number?,
	lane: number?,
	dept: number?,
}
local sites: { [string]: Station } = {}
local function site(key, x, y, z, label, reach)
	sites[key] = { x = x, y = y, z = z, label = label, reach = reach }
end
site("punch", 10, 4.7, -38.5, "Отметить приход")
site("board", 6.4, 5, -39, "График смен")
site("archive", 21.5, 3.95, -35.8, "Служебная папка")
site("cctv", 32.5, 4.6, -35.7, "Видеонаблюдение")
site("breaker", -32, 4.5, -38.5, "Щит питания")
site("mop", -20, 3.6, -37.4, "Взять швабру")
site("stock", -7, 3.3, -34.3, "Получить коробку")
site("back", 3.54, 4.26, -39.19, "Дверь приёмки", 6)
site("outer", 3.54, 4.26, -40.78, "Дверь приёмки", 6)
site("dock", -6, 3.4, -46.5, "Проверить поставку")
site("phone", -31, 4.5, 24.22, "Телефон у окна")
site("stop", 17, 4.6, 42.64, "Расписание у дороги")
site("beacon", 12, 4.3, 24.8, "Вывеска остановки")
site("spill", 3, 0.25, 21, "Вытереть следы", 8)
site("cart", -10, 3, 35, "Забрать тележку")
site("bay", -21, 3, 29.8, "Вернуть тележку")
site("chiller", -33.75, 4, 1, "Термостат")
site("clock", -18, 7.25, -15.25, "Часы над витриной", 9)
site("flyer", 28, 5, 25, "Объявление")
site("stub", -9, 3.85, 17.5, "Копия чека", 5)
site("basket", -4.5, 3, 23.8, "Находки")
site("photo", 26, 5, -29, "Моментальный снимок")
for i, x in Store.counters do
	local key = "till" .. i
	site(key, x, 3.9, 17.75, "Касса 0" .. i, 6.5)
	sites[key].lane = i
end
for i, d in Store.departments do
	local key = "shelf" .. i
	if i <= 3 then
		site(key, d.shelf, 3.2, 5.95, d.name)
	elseif i == 4 then
		site(key, -33.8, 3.4, -6, d.name)
	elseif i == 5 then
		site(key, 33.9, 3.2, 0, d.name)
	else
		site(key, 26, 2.9, 5.3, d.name)
	end
	sites[key].dept = i
end
Store.sites = sites

function Store.money(cents: number): string
	return string.format("$%d.%02d", math.floor(cents / 100), cents % 100)
end

function Store.time(s, now)
	if s.outcome then
		return "00:17"
	end
	local minute = math.floor(math.clamp((now - s.start) / Store.duration, 0, 1) * 30)
	local value = (23 * 60 + 47 + minute) % 1440
	return string.format("%02d:%02d", math.floor(value / 60), value % 60)
end

function Store.zone(x, z)
	if math.abs(x) > 38 or z > 26 or z < -40 then
		return "outside"
	end
	if z < -23 then
		if x < -14 then
			return "utility"
		elseif x < 4 then
			return "stock"
		elseif x < 27 then
			return "staff"
		end
		return "cctv"
	end
	if z < -16 then
		return "hall"
	end
	if z > 8 then
		return "front"
	end
	return if x < -24 then "cold" else "aisle"
end

return Store
