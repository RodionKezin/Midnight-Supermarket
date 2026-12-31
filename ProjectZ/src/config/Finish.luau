-- Visual components have sockets but never write to the dynamics model.
local sockets = {
	{
		"paint",
		"Кузов",
		{ { "Пион", "BC3055" }, { "Фарфор", "F1E7C9" }, {
			"Аквамарин",
			"15958B",
		} },
	},
	{
		"trim",
		"Аэропакет",
		{ { "Лимон", "F6DA51" }, { "Карбон", "243048" }, { "Кораллы", "F38763" } },
	},
	{
		"hub",
		"Диски",
		{ { "Медь", "E67E4D" }, { "Кобальт", "3978B6" }, {
			"Малахит",
			"5BCFAB",
		} },
	},
	{ "decal", "Знак", { { "Лига", "GP" }, { "Корона", "01" }, { "Старт", "GO" } } },
	{ "flame", "Нитро", { { "Закат", "FF6325" }, { "Полюс", "6BFAFF" }, { "Ион", "D07CFF" } } },
	{
		"trail",
		"След",
		{ { "Аврора", "40EFB2" }, { "Сирень", "B180D0" }, { "Искра", "FFB83D" } },
	},
	{
		"skin",
		"Напарник",
		{ { "Мята", "59BFA8" }, { "Черника", "7357B7" }, {
			"Золото",
			"E89B35",
		} },
	},
	{
		"floor",
		"Пол гаража",
		{ { "Клинкер", "915448" }, { "Акватория", "316879" }, { "Шахта", "35455F" } },
	},
	{
		"wall",
		"Панели",
		{ { "Зелёный чай", "457463" }, { "Слива", "78365A" }, { "Латунь", "BA8045" } },
	},
	{
		"lamp",
		"Свет",
		{ { "Тёплый", "FFD887" }, { "Лазурный", "86DCFC" }, {
			"Персик",
			"FFAA9A",
		} },
	},
	{ "emblem", "Герб", { { "Крыло", "AERO" }, { "Гроза", "VOLT" }, { "Страж", "GUARD" } } },
}
local byId, list, categories = {}, {}, {}
for i, socket in sockets do
	local def = { slot = socket[1], name = socket[2], items = {}, room = i >= 8 }
	table.insert(categories, def)
	for j, v in socket[3] do
		local currency = if i == 7 then "crystals" elseif j == 3 and i > 3 then "tokens" else "coins"
		local cost = if currency == "coins" then 90 + (j - 1) * 65 elseif currency == "tokens" then 2 else 3 + j
		local item = {
			id = def.slot .. j,
			slot = def.slot,
			name = v[1],
			value = v[2],
			currency = currency,
			cost = cost,
			room = def.room,
		}
		table.insert(def.items, item)
		table.insert(list, item)
		byId[item.id] = item
	end
end
local function resolve(look)
	local options = {}
	for slot, id in look do
		local item = byId[id]
		if item and item.slot == slot then
			options[slot] = item.value
		end
	end
	return options
end
local function key(look)
	local out = {}
	for _, category in categories do
		table.insert(out, look[category.slot] or "_")
	end
	return table.concat(out, "/")
end
return { categories = categories, byId = byId, list = list, resolve = resolve, key = key }
