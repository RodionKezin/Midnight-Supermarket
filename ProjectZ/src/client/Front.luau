local Z = game:GetService("ReplicatedStorage").Z
local Rules = require(Z.Config.Rules)
local Bestiary = require(Z.Config.Bestiary)
local Forms = require(Z.Config.Forms)
local K = require(script.Parent.Kit)
local Front = {}
local function heading(root, x, y)
	local seal = K.box(root, x + 7, y + 8, 104, 94)
	K.box(seal, 1, 2, 99, 21, K.gold, 0, -6)
	K.box(seal, 36, 0, 28, 90, K.gold, 0, 42)
	K.box(seal, -3, 69, 101, 20, K.gold, 0, -6)
	K.box(seal, 11, 38, 83, 8, K.orange, 0, -6)
	K.text(root, x + 135, y, 331, 36, "M O N S T E R   K A R T", 21, K.paper, K.heavy)
	K.text(root, x + 126, y + 22, 342, 82, "LEGENDS", 66, K.milk, K.heavy)
	K.stripe(root, x + 463, y + 31, 48, K.orange)
end
function Front.Menu(app, root)
	local w = if app.vertical then 720 else 536
	local y = if app.vertical then app.h - 696 else 14
	local panel = K.box(root, 16, y, w, 686, K.ink, 0.035)
	K.box(panel, 0, 0, 6, 686, K.gold)
	heading(panel, 27, 19)
	K.box(panel, 32, 150, w - 65, 2, K.grey, 0.46)
	local function mode(which)
		if app.fly then
			return
		end
		app.fly = which
		app.cue("start")
		task.delay(if app.p.settings.cuts then 0.86 else 0, function()
			app.fly = nil
			if app.state == "Menu" then
				app.send("Mode", which)
			end
		end)
	end
	K.button(panel, 30, 170, w - 60, 80, "STORY MODE", function()
		mode("Story")
	end, "prime", "01")
	K.button(panel, 30, 257, w - 60, 76, "ONLINE MODE", function()
		mode("Online")
	end, "line", "02")
	local active = app.p.beast ~= ""
	local by = 346
	if active then
		K.button(panel, 30, by, w - 60, 57, "CONTINUE", function()
			mode(app.p.lastMode)
		end, "line", "03")
		by += 62
	end
	local options = {
		{ "MONSTER COLLECTION", "Collection" },
		{ "GARAGE", "Garage" },
		{ "PROFILE", "Profile" },
		{ "SETTINGS", "Settings" },
		{ "CREDITS", "Credits" },
	}
	for i, data in options do
		local offset = if active then 52 else 62
		K.button(
			panel,
			31,
			by + (i - 1) * offset,
			w - 63,
			offset - 3,
			data[1],
			function()
				if data[2] == "Garage" and not active then
					app.events.Notice(
						"Выбери напарника в Story или Online, чтобы получить гараж"
					)
				else
					app.open(data[2])
				end
			end,
			"bare",
			if i == 1 then "◆" elseif i == 2 then "▰" elseif i == 3 then "★" elseif i == 4 then "≡" else "+"
		)
	end
	if not app.vertical then
		local stamp = K.box(root, app.w - 349, app.h - 87, 333, 64, K.ink, 0.06)
		K.flag(stamp, 17, 18, 9, K.gold)
		K.text(
			stamp,
			81,
			8,
			234,
			47,
			if active then string.upper(app.p.beast) else "ЛИНИЯ ЗАРИ",
			24,
			K.milk,
			K.heavy
		)
	end
end
local beats = {
	{
		"01    Королевство",
		"Дороги столицы сходятся у башни рассвета. Раньше там встречались хранители ордена Z.",
	},
	{
		"02    Академия",
		"Ученики находят напарника и вместе выходят на старт. Сильнее всего связь в повороте.",
	},
	{
		"03    Лига",
		"Догони чемпионов. Восстанови четыре формы и узнай, почему замолчала башня.",
	},
}
function Front.Intro(app, root)
	local panel = K.box(root, (app.w - 702) / 2, app.h - 242, 702, 220, K.ink, 0.04)
	local lines = beats[app.intro]
	K.text(panel, 25, 11, 656, 41, lines[1], 26, K.gold, K.heavy)
	K.text(panel, 25, 52, 651, 77, lines[2], 22, K.milk, K.body, nil, true)
	local function advance(skip)
		app.intro = if skip or app.intro == #beats then nil else app.intro + 1
		app.cue("line")
		app.draw()
	end
	K.button(panel, 16, 142, 262, 62, "Пропустить", function()
		advance(true)
	end, "bare")
	K.button(panel, 358, 142, 324, 62, if app.intro == 3 then "К выбору" else "Далее", function()
		advance(false)
	end, "prime")
end
function Front.preview(app)
	local p = app.p
	local id = if p.beast ~= "" then p.beast else "Ignis"
	local car = if p.car ~= "" then p.car else Rules.Starters.Ignis
	local look = p.look
	local form = 1
	if app.state == "Starter" or app.page == "Collection" then
		local b = Bestiary.list[app.pick or 1]
		id, car, form = b.id, Rules.Starters[b.id] or b.car, app.form or 1
	elseif app.page == "Garage" then
		car = app.previewCar or car
		look = app.previewLook or look
	end
	local entry = { id = app.player.UserId, car = car, beast = id, look = look }
	return entry, form
end
local function selectScreen(app, root)
	local start = app.state == "Starter"
	local n = if start then 3 else #Bestiary.list
	app.pick = math.clamp(app.pick or 1, 1, n)
	local b = Bestiary.list[app.pick]
	local bond = app.p.beasts[b.id]
	local panel, w = app.sheet(
		root,
		string.upper(b.id),
		if start
			then "ПЕРВАЯ СВЯЗЬ     /     " .. app.pick .. " ИЗ 3"
			else "АТЛАС     /     " .. app.pick .. " ИЗ " .. n,
		559
	)
	local form = app.form or 1
	local function pick(d)
		app.pick = (app.pick - 1 + d) % n + 1
		app.cue("beast")
		app.draw()
	end
	K.button(panel, w - 158, 35, 59, 63, "‹", function()
		pick(-1)
	end, "line")
	K.button(panel, w - 88, 35, 60, 63, "›", function()
		pick(1)
	end, "line")
	K.text(panel, 28, 130, w - 56, 37, b.element .. "    /    " .. b.class, 23, K.gold, K.heavy)
	K.text(
		panel,
		28,
		168,
		w - 58,
		85,
		if start then "«" .. b.line .. "»" else b.lore,
		21,
		K.milk,
		K.body,
		nil,
		true
	)
	for i, data in
		{ { "Скорость", b.speed }, { "Разгон", b.accel }, { "Сцепление", b.grip } }
	do
		local x = 28 + (i - 1) * (w - 49) / 3
		K.text(panel, x, 266, 140, 26, data[1], 16, K.ice, K.bold)
		K.meter(panel, x, 300, (w - 102) / 3, 7, 0.55 + (data[2] - 1) * 2.7, b.light)
	end
	local bw = (w - 70) / 4
	for i, f in Forms do
		K.button(panel, 26 + (i - 1) * (bw + 6), 334, bw, 56, f.name, function()
			app.form = i
			app.cue("shift")
			app.draw()
		end, if i == form then "prime" else "dark")
	end
	local power = b.powers[form]
	K.text(panel, 28, 402, w - 56, 36, power.name, 24, K.milk, K.heavy)
	K.text(panel, 28, 440, w - 56, 62, power.desc, 19, K.ice, K.body, nil, true)
	K.text(
		panel,
		28,
		508,
		w - 55,
		40,
		if start
			then b.tip
			elseif bond then "Доверие "
				.. bond.trust
				.. "    /    Открыто "
				.. bond.form
				.. " из 4    /    "
				.. b.passive
			else b.unlock
				or "Стартовая тройка. Получи на фестивале в гараже.",
		17,
		K.mint,
		K.bold,
		nil,
		true
	)
	if start then
		K.button(panel, 26, 563, w - 52, 64, "Выбрать   /   " .. b.name, function()
			app.send("Starter", b.id)
		end, "prime")
	else
		K.button(panel, 25, 564, 148, 64, "Назад", app.back, "line")
		if bond then
			K.button(
				panel,
				181,
				564,
				w - 206,
				64,
				if app.p.beast == b.id then "О своём напарнике" else "Выбрать",
				function()
					if app.p.beast ~= b.id then
						app.send("Equip", "beast", b.id)
					else
						app.events.Notice(b.task)
					end
				end,
				"prime"
			)
		else
			K.button(panel, 181, 564, w - 206, 64, "Испытание Z", function()
				app.events.Notice(b.task)
			end, "line")
		end
	end
	local top = if app.vertical then 21 else app.h - 79
	K.button(root, app.w - 158, top, 63, 63, "−", function()
		app.zoom(0.11)
	end)
	K.button(root, app.w - 87, top, 63, 63, "+", function()
		app.zoom(-0.11)
	end)
end
Front.Starter = selectScreen
Front.Collection = selectScreen
local tabs = {
	{
		{ "Музыка", "music", 0, 10 },
		{ "Звуки", "sound", 0, 10 },
		{ "Детали мира", "quality", 1, 3 },
		{ "Камера в движении", "shake" },
		{ "Вспышки", "flash" },
		{ "Кат-сцены", "cuts" },
	},
	{
		{ "Помощь на трассе", "assist" },
		{ "Автоматический газ", "auto" },
		{ "Чувствительность", "sensitivity", 5, 20 },
		{ "Размер кнопок", "buttons", 8, 14 },
		{ "Визиты друзей", "guests" },
	},
}
local bindings = {
	{ "Газ", "Throttle" },
	{ "Тормоз", "Brake" },
	{ "Влево", "Left" },
	{ "Вправо", "Right" },
	{ "Дрифт", "Drift" },
	{ "Нитро", "Boost" },
	{ "Приём", "Power" },
	{ "Форма", "Evolve" },
	{ "Вид", "Camera" },
	{ "Трюк", "Trick" },
}
function Front.Settings(app, root)
	local panel, w = app.sheet(root, "Настройки", "ПИТ-ЛЕЙН", 652)
	local tab = app.settingsTab or 1
	for i, title in { "Мир и звук", "Пилот", "Клавиши" } do
		local width = (w - 72) / 3
		K.button(panel, 26 + (i - 1) * (width + 9), 132, width, 55, title, function()
			app.settingsTab = i
			app.rebind = nil
			app.draw()
		end, if i == tab then "prime" else "line")
	end
	if tab < 3 then
		for i, row in tabs[tab] do
			local y = 195 + (i - 1) * 60
			local key = row[2]
			local value = app.p.settings[key]
			local function set(nextValue)
				app.send("Setting", key, nextValue)
			end
			K.text(panel, 27, y, w - 275, 54, row[1], 21, K.milk, K.bold)
			if row[3] then
				K.button(panel, w - 224, y, 60, 53, "−", function()
					set(math.max(row[3], value - 1))
				end)
				K.text(panel, w - 155, y, 60, 53, value, 23, K.gold, K.code, "center")
				K.button(panel, w - 85, y, 60, 53, "+", function()
					set(math.min(row[4], value + 1))
				end)
			else
				K.button(panel, w - 179, y, 154, 53, if value then "Вкл" else "Выкл", function()
					set(not value)
				end, if value then "light" else "dark")
			end
		end
	else
		for i, item in bindings do
			local x, y = 25 + (i - 1) % 2 * (w - 38) / 2, 205 + math.floor((i - 1) / 2) * 65
			K.button(
				panel,
				x,
				y,
				(w - 65) / 2,
				58,
				item[1] .. "    " .. (if app.rebind == item[2] then "…" else app.p.keys[item[2]]),
				function()
					app.rebind = item[2]
					app.draw()
				end,
				"line"
			)
		end
		K.text(
			panel,
			28,
			521,
			w - 55,
			30,
			"Выбери действие и нажми A–Z, пробел или левый Shift.",
			16,
			K.ice
		)
	end
	K.button(panel, 26, 570, w - 52, 57, "Назад", app.back, "prime")
end
function Front.Profile(app, root)
	local panel, w = app.sheet(root, app.player.DisplayName, "ЛИЦЕНЗИЯ ПИЛОТА")
	local p = app.p
	for i, v in
		{
			{ "Опыт пилота", p.xp },
			{ "Победы", p.stats.wins or 0 },
			{ "Рейтинг лиги", p.online.rating },
			{ "Монеты", p.wallet.coins },
			{ "Жетоны чемпионов", p.wallet.tokens },
		}
	do
		K.text(panel, 27, 140 + (i - 1) * 63, 310, 52, v[1], 22, K.ice)
		K.text(panel, w - 185, 140 + (i - 1) * 63, 152, 52, v[2], 29, K.gold, K.code, "right")
	end
	K.text(
		panel,
		27,
		483,
		w - 55,
		47,
		if app.mock
			then "Studio • Профиль до закрытия сервера"
			else "Профиль синхронизируется с сервером",
		16,
		K.ice
	)
	K.button(panel, 27, 566, w - 54, 61, "Назад", app.back, "prime")
end
function Front.Credits(app, root)
	local panel, w = app.sheet(root, "Линия Зари", "MONSTER KART     /     Z LEGENDS")
	K.text(
		panel,
		28,
		140,
		w - 56,
		331,
		"PROJECT Z\n\nТрибуны, королевство и машины построены из геометрии Roblox.\n\nМузыка — «Колокол Зари», «Лавовый перевал», «Стадион», «Рывок» и «Финальная прямая».\n\nТехнологии     Luau   /   Rojo   /   Blender",
		22,
		K.milk,
		K.body,
		nil,
		true
	)
	K.flag(panel, 36, 481, 14, K.gold)
	K.button(panel, 27, 566, w - 54, 61, "Назад", app.back, "prime")
end
function Front.Garage(app, root)
	local Cars = require(Z.Config.Cars)
	local id = app.previewCar or app.p.car
	local spec = Cars[id]
	local panel, w = app.sheet(root, spec.name, "МАСТЕРСКАЯ   /   ШАССИ")
	for i, info in
		{
			{ "Мощность", spec.drive },
			{ "Скорость", spec.speed },
			{ "Управляемость", spec.turn },
			{ "Сцепление", spec.grip },
		}
	do
		K.text(panel, 28, 153 + (i - 1) * 61, 290, 54, info[1], 24, K.milk)
		K.text(panel, w - 152, 153 + (i - 1) * 61, 121, 54, info[2], 24, K.gold, K.code, "right")
	end
	K.text(
		panel,
		28,
		417,
		w - 54,
		51,
		"Перетащи модель, чтобы осмотреть её.",
		17,
		K.ice
	)
	K.button(panel, 28, 561, w - 56, 64, "Назад", app.back, "prime")
end
return Front
