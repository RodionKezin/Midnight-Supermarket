local Z = game:GetService("ReplicatedStorage").Z
local K = require(script.Parent.Kit)
local Atlas = require(Z.Config.Atlas)
local AtlasMap = require(script.Parent.AtlasMap)
local Chapters = require(Z.Config.Chapters)
local Adventure = {}
local function where(d)
	if d < 16 then
		return "РЯДОМ"
	end
	return math.ceil(d) .. " м"
end
function Adventure.goal(app)
	local q = if app.state == "Story" then Chapters.current(app.p) else nil
	local id = app.pin or (q and Chapters.target(q, app.p)) or "Stadium"
	local target = Atlas.sites[id]
	if target.region ~= app.region then
		target = Atlas.sites[if app.region == "Capital" then "Station" else "Landing"]
	end
	return target, q
end
local function active(q, loc, p)
	if not q or not loc then
		return false
	end
	if q.kind == "gather" then
		return table.find(q.stops, loc.id) and not p.story.flags[q.id .. "_" .. loc.id]
	end
	return Chapters.target(q, p) == loc.id
end
local function visit(app)
	local loc = app.nearby
	if not loc then
		app.open(if app.state == "Story" then "Journal" else "League")
		return
	end
	local q = if app.state == "Story" then Chapters.current(app.p) else nil
	if active(q, loc, app.p) then
		app.sceneSite = loc
		app.line = 1
		app.open("Dialogue")
	elseif loc.kind == "station" then
		app.send("Travel", if loc.id == "Station" then "Landing" else "Station")
	elseif loc.kind == "arena" then
		app.open(if app.state == "Online" then "League" else "Courses")
	elseif loc.kind == "garage" or loc.kind == "shop" then
		app.open("Garage")
	else
		app.send("Interact", loc.id)
	end
end
function Adventure.Home(app, root)
	local w, h = app.w, app.h
	local loc, q = Adventure.goal(app)
	local card = K.box(root, 8, 7, if app.vertical then 473 else 510, 139, K.ink, 0.08)
	K.stripe(card, 21, 15, 21, K.gold)
	K.text(
		card,
		54,
		7,
		392,
		39,
		if q then "ГЛАВА   0" .. q.chapter .. "    /    " .. q.name else Atlas.regions[app.region].name,
		22,
		K.gold,
		K.heavy
	)
	K.text(
		card,
		18,
		45,
		440,
		56,
		if q
			then q.goal
			elseif app.state == "Online" then "Жми «Лига», чтобы подобрать заезд."
			else "Академия окончена. Выбери испытание Z.",
		19,
		K.milk,
		K.body,
		nil,
		true
	)
	local arrow = K.box(card, 15, 102, 29, 29)
	arrow.Name = "Bearing"
	K.box(arrow, 5, 8, 13, 4, K.mint, 0, -43)
	K.box(arrow, 12, 8, 13, 4, K.mint, 0, 43)
	K.box(arrow, 13, 7, 4, 17, K.mint)
	local direction = K.text(card, 52, 101, 412, 32, loc.name, 18, K.mint, K.bold)
	local links = if app.state == "Online"
		then { { "Лига", "League" }, { "Атлас", "Map" }, { "Снаряжение", "HubMenu" } }
		else {
			{ "Журнал", "Journal" },
			{ "Заезды", "Courses" },
			{ "Карта", "Map" },
			{ "Ещё", "HubMenu" },
		}
	for i, link in links do
		K.button(root, w - 204, 8 + (i - 1) * 62, 196, 56, link[1], function()
			app.open(link[2])
		end, if i == 1 then "prime" else "dark")
	end
	K.button(root, 8, 157, 215, 53, "Позвать", function()
		app.send("Bond")
	end, "dark")
	K.button(root, 8, 217, 215, 53, "Фото", function()
		app.open("Photo")
	end, "line")
	local button = K.button(root, w / 2 - 168, h - 152, 336, 72, "Действие", function()
		visit(app)
	end, "prime")
	button.Visible = false
	local caption = button:FindFirstChildOfClass("TextLabel")
	app.hubUpdate = function(near, distance, bearing)
		arrow.Rotation = bearing or 0
		arrow.Visible = distance >= 16
		button.Visible = near ~= nil
		if near then
			local station = near.kind == "station"
			caption.Text = (if app.touchScreen then "" elseif app.padActive then "[X]   " else "[E]   ")
				.. (
					if active(q, near, app.p)
						then "К заданию"
						elseif station then "Сменить регион"
						else near.name
				)
		end
		direction.Text = loc.name .. "    /    " .. where(distance)
	end
end
function Adventure.Journal(app, root)
	local target, q = Adventure.goal(app)
	local panel, w = app.sheet(
		root,
		if q then q.name else "Голос башни",
		if q
			then "АКТ   " .. q.chapter .. "    /    " .. Chapters.names[q.chapter]
			else "ИТОГИ АКАДЕМИИ",
		633
	)
	K.text(
		panel,
		26,
		133,
		w - 52,
		85,
		if q
			then q.goal
			else "Две главы пройдены. Личные испытания и гонки по-прежнему доступны.",
		22,
		K.milk,
		K.body,
		nil,
		true
	)
	local step = app.p.story.step
	K.meter(panel, 28, 230, w - 56, 9, (step - 1) / #Chapters.list, K.mint)
	K.text(panel, 28, 246, w - 56, 38, "Пройдено   " .. (step - 1) .. " / " .. #Chapters.list, 18, K.ice)
	for j = 1, 4 do
		local i = math.min(step, #Chapters.list) - j + 1
		local chapter = Chapters.list[i]
		if chapter then
			K.text(
				panel,
				30,
				286 + (j - 1) * 41,
				w - 60,
				39,
				string.format("%02d    ", i) .. chapter.name .. (if i < step then "   ✓" else ""),
				21,
				if i == step then K.gold else K.grey
			)
		end
	end
	K.button(panel, 26, 478, w - 52, 68, "Цель    /    " .. target.name, function()
		app.pin = nil
		app.back()
	end, "prime")
	K.button(panel, 26, 557, w - 52, 66, "Закрыть", app.back, "line")
end
function Adventure.Map(app, root)
	local function locate(id)
		app.pin = id
		app.back()
	end
	local panel, w =
		app.sheet(root, Atlas.regions[app.region].name, "АТЛАС    /    ПУТЕВАЯ МЕТКА", 687)
	local i = 0
	for _, id in Atlas.order do
		local site = Atlas.sites[id]
		if site.region ~= app.region then
			continue
		end
		local y = 119 + i * 43
		local visited = Atlas.available(app.p, id)
		K.button(panel, 23, y, w - 188, 41, site.name, function()
			locate(id)
		end, "line", if app.pin == id then "◆" else tostring(i + 1))
		if visited then
			K.button(panel, w - 155, y, 133, 41, "Перейти", function()
				app.send("Travel", id)
			end, "dark").Name = "Travel_"
				.. id
		else
			K.text(panel, w - 155, y, 133, 41, "пешком", 17, K.grey, K.body, "center")
		end
		i += 1
	end
	AtlasMap.draw(app, root, locate, Adventure.goal(app))
	local hints = {}
	for _, item in Atlas.runes do
		if app.region == item.region and not app.p.stats["rune_" .. item.id] then
			table.insert(hints, item.hint)
		end
	end
	if app.region == "Capital" and not app.p.stats.rune_Comet then
		table.insert(hints, "Пять колец у Академии")
	end
	K.text(
		panel,
		23,
		509,
		w - 46,
		40,
		"Руны  " .. (app.p.stats.runes or 0) .. "/4     " .. table.concat(hints, "   ·   "),
		16,
		K.gold,
		K.body,
		"center"
	)
	K.button(panel, 24, 552, w / 2 - 30, 68, "Снять метку", function()
		app.pin = nil
		app.back()
	end, "line")
	K.button(panel, w / 2 + 7, 552, w / 2 - 31, 68, "Закрыть", app.back, "prime")
end
function Adventure.HubMenu(app, root)
	local panel, w = app.sheet(root, "Пит-лейн", "СВОБОДНЫЙ МИР")
	local links = {
		{ "Гараж", "Garage" },
		{ "Коллекция", "Collection" },
		{ "Профиль", "Profile" },
		{ "Настройки", "Settings" },
	}
	for i, v in links do
		K.button(panel, 26, 137 + (i - 1) * 67, w - 52, 62, v[1], function()
			app.open(v[2])
		end, "line", "0" .. i)
	end
	K.button(
		panel,
		26,
		418,
		w - 52,
		61,
		if app.state == "Online" then "В сюжет" else "В онлайн",
		function()
			app.send("Mode", if app.state == "Online" then "Story" else "Online")
		end
	)
	K.button(panel, 26, 488, w - 52, 61, "Главное меню", function()
		app.send("Mode", "Menu")
	end, "line")
	K.button(panel, 26, 559, w - 52, 65, "Назад", app.back, "prime")
end
function Adventure.Dialogue(app, root)
	local q = Chapters.current(app.p)
	if not q or not app.sceneSite or not active(q, app.sceneSite, app.p) then
		return
	end
	local who = Atlas.people[app.sceneSite.npc or q.npc]
	local w = math.min(917, app.w - 28)
	local panel = K.box(root, (app.w - w) / 2, app.h - 292, w, 277, K.ink, 0.032)
	local index = math.min(app.line, #q.lines)
	local function answer(id)
		app.send("Talk", q.id, id)
	end
	K.box(panel, 0, 0, 6, 277, who.trim)
	K.text(panel, 23, 10, w - 218, 39, who.name .. "    /    " .. who.job, 22, K.gold, K.heavy)
	K.button(panel, w - 163, 10, 150, 43, "Выйти", app.back, "line")
	local say = q.lines[index]
	if q.id == "Cup" and app.p.story.flags.Tell then
		say =
			"Дед о втором пилоте никогда не рассказывал. Спасибо за снимок. На отборе проверим его тайну."
	end
	if q.id == "Signal" and app.p.story.progress == 1 then
		say =
			"На платформе осталась обрывочная надпись «Арка». Ниль был здесь."
	end
	if q.id == "Mail" and app.p.story.progress == 1 then
		say =
			"У стойки лежит журнал рейсов. Рядом выжжена стрелка, указывающая на кузницу."
	end
	if q.kind == "puzzle" then
		say ..= "   " .. app.p.story.puzzle .. "/" .. #q.code
	end
	K.text(panel, 25, 53, w - 50, 115, say, 23, K.milk, K.body, nil, true)
	if index < #q.lines then
		K.button(panel, 25, 189, 232, 65, "Пропустить", function()
			app.line = #q.lines
			app.draw()
		end, "line")
		K.button(panel, w - 261, 189, 236, 65, "Далее", function()
			app.line += 1
			app.cue("line")
			app.draw()
		end, "prime")
	elseif q.options or q.buttons then
		local list = q.options or q.buttons
		local bw = (w - 50 - (#list - 1) * 10) / #list
		for i, pair in list do
			K.button(panel, 25 + (i - 1) * (bw + 10), 189, bw, 66, pair[2], function()
				answer(pair[1])
			end, if i == 1 then "light" else "dark")
		end
	else
		local title = if q.kind == "race"
			then "На старт"
			elseif q.scripts then q.scripts[app.p.story.progress + 1]
			else "Взять шайбу"
		K.button(panel, 25, 189, w - 50, 66, title, function()
			answer(if q.kind == "race" then "Start" else "Take")
		end, "prime")
	end
end
function Adventure.After(app, root)
	local a = app.after
	local w = math.min(732, app.w - 26)
	local card = K.box(root, (app.w - w) / 2, app.h - 310, w, 294, K.ink, 0.043)
	K.text(card, 27, 13, w - 54, 40, a.title, 28, K.gold, K.heavy)
	K.text(
		card,
		27,
		49,
		w - 54,
		123,
		a.text .. (if a.tail then " " .. a.tail else ""),
		21,
		K.milk,
		K.body,
		nil,
		true
	)
	if a.finished then
		K.text(
			card,
			27,
			168,
			w - 54,
			34,
			"+" .. a.xp .. " опыта      +" .. a.coins .. " монет",
			19,
			K.mint
		)
	end
	K.button(card, 24, 211, w - 48, 60, "Продолжить", app.back, "prime")
end
function Adventure.Photo(app, root)
	local w = app.w
	K.button(root, w - 185, 12, 171, 54, "Закрыть", app.back, "line")
	K.button(root, 15, 12, 67, 54, "‹", function()
		app.photoyaw = (app.photoyaw or 0) - 0.45
	end, "bare")
	K.button(root, 94, 12, 67, 54, "›", function()
		app.photoyaw = (app.photoyaw or 0) + 0.45
	end, "bare")
end
function Adventure.install(app, pages)
	pages.Photo = Adventure.Photo
	app.region = "Capital"
	pages.Story, pages.Online = Adventure.Home, Adventure.Home
	for _, k in { "Map", "Journal", "HubMenu", "Dialogue", "After" } do
		pages[k] = Adventure[k]
	end
	function app.events.Story(reply)
		if reply.finished then
			app.pin = nil
			app.cue("finish")
			app.after = reply
			app.open("After")
		elseif reply.note then
			if reply.route then
				app.pin = nil
				app.back()
			end
			app.events.Notice(reply.note)
			app.cue("line")
		end
	end
	function app.events.Region(name, id)
		app.region = name
		app.pin = nil
		app.pivot = true
		if app.state == "Story" or app.state == "Online" then
			app.back()
		end
	end
	function app.shortcut(io)
		local key = io.KeyCode.Name
		if app.rebind then
			return
		end
		if app.page then
			if key == "ButtonB" or key == "Backspace" then
				app.back()
			end
		elseif app.state == "Story" or app.state == "Online" then
			if key == "B" then
				app.send("Bond")
			elseif key == "P" then
				app.open("Photo")
			elseif key == "E" or key == "ButtonX" then
				visit(app)
			elseif key == "J" and app.state == "Story" then
				app.open("Journal")
			elseif key == "M" then
				app.open("Map")
			elseif key == "R" then
				app.open(if app.state == "Online" then "League" else "Courses")
			end
		end
	end
end
return Adventure
