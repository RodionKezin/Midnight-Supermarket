local Z = game:GetService("ReplicatedStorage").Z
local K = require(script.Parent.Kit)
local Courses = require(Z.Config.Courses)
local Book = require(Z.Config.Bestiary)
local Forms = require(Z.Config.Forms)
local Cars = require(Z.Config.Cars)
local Milestones = require(Z.Config.Milestones)
local D = require(Z.Shared.Development)
local Career = {}
local names = {
	coins = "монет",
	tokens = "жетонов",
	parts = "деталей",
	crystals = "крист.",
	seals = "печатей",
	xp = "опыта",
}
local function loot(amounts)
	local bits = {}
	for _, id in { "xp", "coins", "parts", "tokens", "crystals", "seals" } do
		if (amounts[id] or 0) > 0 then
			table.insert(bits, "+" .. amounts[id] .. " " .. names[id])
		end
	end
	return table.concat(bits, "    ")
end
local function tabs(app, panel, w, field, labels)
	local size = (w - 52) / #labels
	app[field] = app[field] or 1
	for i, name in labels do
		K.button(panel, 26 + (i - 1) * size, 131, size - 3, 49, name, function()
			app[field] = i
			app.draw()
		end, if i == app[field] then "light" else "line")
	end
	return app[field]
end
local function row(panel, y, w, label, value, color)
	K.text(panel, 28, y, w * 0.58, 41, label, 20, K.ice, K.body)
	K.text(panel, w * 0.61, y, w * 0.39 - 29, 41, value, 23, color or K.milk, K.code, "right")
end
local function xp(panel, y, w, value)
	local rank = D.level(value)
	local last = D.nextXp(rank - 1)
	local nextValue = D.nextXp(rank)
	K.text(panel, 27, y, w * 0.55, 37, "УР. " .. rank, 25, K.gold, K.heavy)
	K.text(
		panel,
		w * 0.48,
		y,
		w * 0.52 - 26,
		37,
		value .. " / " .. nextValue .. " XP",
		19,
		K.milk,
		K.code,
		"right"
	)
	K.meter(panel, 27, y + 40, w - 54, 6, (value - last) / (nextValue - last), K.gold)
end
local function stats(app, panel, w)
	local p = app.p
	xp(panel, 194, w, p.xp)
	local t = D.totals(p)
	local metrics = {
		{ "Финиши", t.races or 0 },
		{ "Победы", t.wins or 0 },
		{ "Рейтинг лиги", p.online.rating },
		{ "Репутация • Столица", p.reputation.Capital or 0 },
		{ "Репутация • Рубеж", p.reputation.Frontier or 0 },
		{ "Рейтинг коллекции", D.score(p) },
	}
	for i, v in metrics do
		local x = 26 + ((i - 1) % 3) * (w - 46) / 3
		local y = 261 + math.floor((i - 1) / 3) * 96
		local width = (w - 66) / 3
		K.text(panel, x, y, width, 29, v[1], 17, K.ice, K.body)
		K.text(panel, x, y + 29, width, 42, v[2], 33, K.milk, K.heavy)
		K.box(panel, x, y + 78, width, 1, K.grey, 0.5)
	end
	local n = D.count(p.achievements)
	K.flag(panel, 28, 470, 11, K.gold)
	K.text(
		panel,
		94,
		454,
		w - 122,
		57,
		"Достижения     " .. n .. " / " .. #Milestones.list,
		22,
		K.milk,
		K.bold
	)
	K.text(
		panel,
		26,
		507,
		w - 52,
		40,
		if app.mock
			then "Studio   /   профиль на время работы сервера"
			else "Персональная лицензия пилота",
		17,
		K.ice,
		K.body
	)
end
local function awards(app, panel, w)
	local p = app.p
	local totals = D.totals(p)
	local n = 5
	local pages = math.ceil(#Milestones.list / n)
	local page = app.medalPage or 1
	for offset = 1, n do
		local a = Milestones.list[(page - 1) * n + offset]
		if not a then
			break
		end
		local y = 186 + (offset - 1) * 63
		local earned = p.achievements[a.id]
		local selected = p.title == a.title
		K.text(panel, 28, y, w - 210, 28, a.title, 21, if earned then K.gold else K.milk, K.bold)
		K.text(panel, 28, y + 27, w - 214, 27, a.goal, 17, K.ice, K.body)
		if earned then
			K.button(panel, w - 167, y + 2, 141, 49, if selected then "Снять" else "Титул", function()
				app.send("Title", if selected then "Default" else a.id)
			end, if selected then "light" else "dark")
		else
			K.text(
				panel,
				w - 200,
				y,
				172,
				26,
				(totals[a.stat] or 0) .. " / " .. a.threshold,
				17,
				K.mint,
				K.code,
				"right"
			)
			K.text(panel, w - 200, y + 26, 172, 26, loot(a.reward), 15, K.ice, K.body, "right")
		end
	end
	K.button(panel, 26, 502, 83, 47, "‹", function()
		app.medalPage = (page - 2) % pages + 1
		app.draw()
	end)
	K.text(
		panel,
		119,
		502,
		w - 238,
		47,
		"Страница " .. page .. " из " .. pages,
		18,
		K.milk,
		K.code,
		"center"
	)
	K.button(panel, w - 109, 502, 83, 47, "›", function()
		app.medalPage = page % pages + 1
		app.draw()
	end)
end
function Career.Profile(app, root)
	local p = app.p
	local title = if p.title == "" then "ЛИЦЕНЗИЯ ПИЛОТА" else p.title
	local panel, w = app.sheet(root, app.player.DisplayName, title, 675)
	local tab =
		tabs(app, panel, w, "profileTab", { "Обзор", "Медали", "Запасы", "Рекорды" })
	if tab == 1 then
		stats(app, panel, w)
	elseif tab == 2 then
		awards(app, panel, w)
	elseif tab == 3 then
		for i, line in
			{
				{ "Монеты", p.wallet.coins },
				{ "Жетоны лиги", p.wallet.tokens },
				{ "Детали двигателя", p.wallet.parts },
				{ "Энергокристаллы", p.wallet.crystals },
				{ "Печати эволюции", p.wallet.seals },
				{ "Напарники", D.count(p.beasts) .. " / " .. #Book.list },
				{ "Машины", D.count(p.cars) .. " / " .. D.count(Cars) },
				{ "Предметы стиля", D.count(p.owned) },
			}
		do
			row(panel, 193 + (i - 1) * 44, w, line[1], line[2], if i < 6 then K.gold else K.milk)
		end
	else
		K.text(
			panel,
			26,
			197,
			w - 52,
			39,
			"Трасса                         Круг                 На время",
			18,
			K.ice,
			K.code
		)
		for i, track in Courses.list do
			local y = 239 + (i - 1) * 61
			local lap = p.records["lap_" .. track.id]
			local time = p.records[track.id]
			K.text(panel, 26, y, w * 0.4, 54, track.name, 20, K.milk)
			K.text(panel, w * 0.44, y, w * 0.23, 54, K.time(lap and lap / 1000), 21, K.mint, K.code, "right")
			K.text(
				panel,
				w * 0.69,
				y,
				w * 0.31 - 27,
				54,
				K.time(time and time / 1000),
				21,
				K.gold,
				K.code,
				"right"
			)
			K.box(panel, 26, y + 55, w - 52, 1, K.grey, 0.52)
		end
		row(panel, 494, w, "Пик рейтинга сезона", p.online.best, K.gold)
	end
	K.button(panel, 26, 568, w - 52, 60, "Назад", app.back, "line")
end
local function branch(app, panel, w, b)
	local free, used = D.points(b)
	K.text(
		panel,
		27,
		187,
		w - 54,
		38,
		"Свободно  "
			.. free
			.. "    ·    Кристаллы  "
			.. app.p.wallet.crystals
			.. "    ·    1 за узел",
		19,
		K.mint,
		K.bold
	)
	local width = (w - 70) / 2
	for i, info in D.talents do
		local key, title, desc, req = table.unpack(info)
		local value = b.skills[key] or 0
		local have = not req or b.skills[req]
		local x = 27 + (i - 1) % 2 * (width + 16)
		local y = 234 + math.floor((i - 1) / 2) * 91
		if req then
			K.box(panel, x + 10, y - 13, 3, 13, if have then K.mint else K.grey)
		end
		local btn = K.button(panel, x, y, width, 76, "", function()
			app.send("Skill", key)
		end, if value > 0 then "dark" else "line")
		btn.Name = key
		K.text(btn, 13, 3, width - 90, 31, title, 21, if have then K.milk else K.grey, K.heavy)
		K.text(
			btn,
			width - 74,
			3,
			59,
			31,
			value .. "/2",
			18,
			if value > 0 then K.gold else K.ice,
			K.code,
			"right"
		)
		K.text(
			btn,
			13,
			34,
			width - 23,
			39,
			if have then desc else "Нужно • " .. D.skills[req][2],
			16,
			K.ice,
			K.body,
			nil,
			true
		)
	end
	K.button(
		panel,
		26,
		512,
		w - 52,
		49,
		"Сбросить и вернуть кристаллы  (" .. used .. ")",
		function()
			app.send("Reset")
		end,
		"line"
	)
end
function Career.Skills(app, root)
	local p = app.p
	local b = p.beasts[p.beast]
	if not b then
		return
	end
	local info = Book.byId[p.beast]
	local panel, w = app.sheet(root, info.name, "НАПАРНИК     /     ДОВЕРИЕ   " .. b.trust, 636)
	local tab = tabs(app, panel, w, "skillTab", { "Формы", "Навыки" })
	if tab == 1 then
		xp(panel, 187, w, b.xp)
		for i, form in Forms do
			local y = 240 + 39 * (i - 1)
			K.text(panel, 28, y, 117, 37, form.name, 19, if b.form >= i then K.milk else K.grey, K.heavy)
			K.text(panel, 141, y, w - 288, 37, info.powers[i].name, 18, K.ice, K.body)
			K.text(
				panel,
				w - 143,
				y,
				116,
				37,
				if b.form < i then "закрыто" else b.mastery[i] .. " с",
				17,
				if b.form >= i then K.mint else K.grey,
				K.code,
				"right"
			)
		end
		K.text(panel, 27, 398, w - 54, 43, D.nextForm(b), 19, K.gold, K.bold)
		K.text(
			panel,
			27,
			439,
			w - 54,
			51,
			if b.form == 4 then info.tip else "Испытание   /   " .. info.task,
			18,
			K.ice,
			K.body,
			nil,
			true
		)
		if b.form == 3 and b.trust >= 5 then
			if b.trial then
				K.button(
					panel,
					26,
					499,
					w - 52,
					60,
					"Пробудить Z  •  2 печати и 2 кристалла",
					function()
						app.send("Awaken")
					end,
					"prime"
				)
			elseif app.state == "GarageWalk" then
				K.text(
					panel,
					27,
					499,
					w - 54,
					60,
					"Начни испытание из коллекции вне гаража",
					18,
					K.mint
				)
			else
				K.button(panel, 26, 499, w - 52, 60, "Испытание Z", function()
					app.send("Trial")
				end, "prime")
			end
		else
			K.text(panel, 27, 497, w - 54, 63, "Пассивный навык   /   " .. info.passive, 19, K.mint)
		end
	else
		branch(app, panel, w, b)
	end
	K.button(panel, 26, 571, w - 52, 57, "К коллекции", function()
		app.open("Collection")
	end, "line")
end
function Career.Motor(app, root)
	local p = app.p
	local tier, need, parts, coins = D.tune(p)
	local panel, w = app.sheet(root, Cars[p.car].name, "ДВИГАТЕЛЬ    /    МАСТЕРСКАЯ", 590)
	row(panel, 142, w, "Мастерство машины", p.cars[p.car])
	row(panel, 190, w, "Ступень двигателя", tier .. " / 3", K.gold)
	for i = 1, 3 do
		K.box(panel, 26 + (i - 1) * (w - 47) / 3, 246, (w - 63) / 3, 7, if i <= tier then K.gold else K.grey)
	end
	row(panel, 273, w, "Детали", p.wallet.parts)
	row(panel, 318, w, "Монеты", p.wallet.coins)
	K.text(
		panel,
		26,
		370,
		w - 52,
		62,
		"Ступень даёт +1,8% к разгону вне рейтинга. Для следующей нужно мастерство "
			.. need
			.. ".",
		20,
		K.ice,
		K.body,
		nil,
		true
	).Visible = tier
		< 3
	if tier < 3 then
		K.button(
			panel,
			26,
			455,
			w - 52,
			75,
			"Улучшить   /   " .. parts .. " дет.   " .. coins .. " мон.",
			function()
				app.send("Upgrade")
			end,
			"prime"
		)
	else
		K.text(
			panel,
			26,
			454,
			w - 52,
			73,
			"Предельная ступень   /   +5,4%",
			25,
			K.mint,
			K.bold,
			"center"
		)
	end
	K.button(panel, 26, 565, w - 52, 61, "К гаражу", app.back, "line")
end
function Career.Payout(app, root)
	local res = app.results
	local r = res.reward
	local panel, w =
		app.sheet(root, "За финиш", "ВЕДОМОСТЬ    /    " .. Courses.byId[res.course].name, 683)
	local y = 135
	for _, key in { "xp", "coins", "tokens", "parts", "crystals", "seals" } do
		if (r.earned[key] or 0) > 0 then
			row(panel, y, w, names[key], "+" .. r.earned[key], K.gold)
			y += 40
		end
	end
	local entries = {}
	if r.mastery then
		table.insert(entries, "Мастерство +" .. r.mastery .. "   ·   Доверие +1")
	end
	if r.bestLap then
		table.insert(entries, "Рекорд круга   " .. K.time(r.bestLap / 1000))
	end
	if r.pb then
		table.insert(entries, "Личный рекорд   " .. K.time(r.pb / 1000))
	end
	if r.attempt then
		table.insert(
			entries,
			(if r.passed then "Испытание пройдено   " else "Испытание   ") .. r.attempt
		)
	end
	if #r.unlocked > 0 then
		table.insert(entries, "Открыто   " .. table.concat(r.unlocked, ", "))
	end
	if #r.badges > 0 then
		table.insert(entries, "Титулы   " .. table.concat(r.badges, ", "))
	end
	K.text(panel, 28, y + 6, w - 56, 548 - y, table.concat(entries, "\n"), 18, K.mint, K.body, nil, true)
	K.button(panel, 26, 568, w - 52, 60, "К результатам", app.back, "prime")
end
function Career.install(_, pages)
	pages.Profile, pages.Skills, pages.Motor, pages.Payout =
		Career.Profile, Career.Skills, Career.Motor, Career.Payout
end
return Career
