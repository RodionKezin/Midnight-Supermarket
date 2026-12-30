-- The radio and the shift log are two views of the same crew record.
-- Looking up a filed note is local. Bringing it into evidence is a server action.
local Shared = game.ReplicatedStorage.Shared
local Store = require(Shared.Store)
local Story = require(Shared.Story)
local A = require(Shared.Assignments)
local Print = require(script.Parent.Print)
local label, frame = Print.label, Print.frame
local K = Enum.KeyCode
local bold = Enum.Font.GothamBold

local Ledger = {}
local function close(app)
	app:go("play")
end
local function panel(ui, app, title, h)
	local f = ui:block(410, h, "night")
	frame(f, 0, 0, 410, 44, "verdigris")
	frame(f, 10, 15, 5, 14, "mint")
	label(f, 24, 1, 267, 42, title, 19, "mint", bold)
	ui:button(f, 303, 1, 104, 42, "Выйти", function()
		close(app)
	end, nil, K.Q)
	ui.keys[K.R] = function()
		close(app)
	end
	return f
end

function Ledger.radio(ui, app)
	local s, w = app.state, app.me
	local f = panel(ui, app, "Канал 17   /   0" .. w.slot, 366)
	local info = Story.weather[s.weather]
	label(
		f,
		16,
		50,
		374,
		22,
		info.title .. "    •    Сотрудников " .. s.team .. "/4",
		16,
		"gold"
	)
	local summary = A.carry(w) or info.text
	label(f, 16, 76, 378, 44, summary, 16, "white", Enum.Font.Gotham, nil, true)
	frame(f, 16, 127, 378, 1, "line")
	local todo = {}
	if s.power then
		table.insert(todo, "Вернуть питание в POWER")
	end
	if s.phase == "closing" then
		table.insert(todo, Story.path(s))
	end
	for _, key in s.jobs do
		table.insert(todo, A.notes[key])
	end
	if #todo == 0 then
		table.insert(
			todo,
			if s.phase == "intro"
				then "Отметьтесь у часов в STAFF"
				else "Проверьте кассы у витрины"
		)
	end
	for i = 1, math.min(3, #todo) do
		label(f, 16, 131 + 23 * (i - 1), 378, 23, "> " .. todo[i], 17, "white")
	end
	local empty = {}
	for i, n in s.stock do
		if n <= 1 then
			table.insert(empty, Store.departments[i].name)
		end
	end
	label(
		f,
		16,
		205,
		378,
		24,
		if #empty == 0
			then "Запас на полках есть"
			else "На исходе  /  " .. table.concat(empty, " · "),
		16,
		"gold"
	)
	local e = s.incident
	ui:button(f, 16, 244, 185, 48, "Журнал", function()
		app.page = 1
		app:go("index")
	end)
	if w.carry then
		ui:button(f, 209, 244, 185, 48, "Вернуть груз", function()
			app:send("drop")
		end, "paper")
	elseif s.team > 1 and s.phase ~= "intro" then
		ui:button(f, 209, 244, 185, 48, "Вызвать коллег", function()
			app:go("call")
		end)
	else
		ui:button(f, 209, 244, 185, 48, "Где что искать", function()
			app:go("plan")
		end)
	end
	if s.phase == "closing" then
		ui:button(f, 16, 301, 378, 48, "Последний рейс   /   голосование", function()
			app:go("vote")
		end, "on")
	elseif e and e.examined then
		ui:button(f, 16, 301, 378, 48, "Решить судьбу записи", function()
			app.document = "event:" .. e.key
			app.fromIndex = false
			app:go("note")
		end, "on")
	else
		ui:button(f, 16, 301, 378, 48, "Вернуться к работе", function()
			close(app)
		end, "on")
	end
end
function Ledger.call(ui, app)
	local f = panel(ui, app, "Передать группе", 325)
	for n, key in { "support", "video", "reserve", "stop" } do
		ui:button(f, 16, 57 + (n - 1) * 52, 378, 46, Story.chatter[key], function()
			app:send("ping", key)
			close(app)
		end)
	end
	ui:button(f, 16, 266, 378, 44, "К рации", function()
		app:go("radio")
	end, "on")
end
function Ledger.plan(ui, app)
	local f = panel(ui, app, "Служебный план", 312)
	label(f, 16, 53, 378, 22, "В ГЛУБИНЕ  /  слева направо от входа", 16, "gold")
	for i, text in
		{
			"POWER   •  щит        SUPPLY  •  уборка",
			"STOCK   •  склад      STAFF   •  табель",
			"OFFICE  •  архив      CCTV    •  камеры",
		}
	do
		label(f, 16, 82 + (i - 1) * 23, 378, 23, text, 17, "mint")
	end
	frame(f, 16, 160, 378, 1, "line")
	label(f, 16, 167, 378, 25, "Холод  /  01  /  02  /  03  /  Фрукты  /  Хлеб", 17, "white")
	label(
		f,
		16,
		195,
		378,
		27,
		"Телефон    •    Касса 01    ВХОД    Касса 02",
		17,
		"white"
	)
	label(f, 16, 221, 378, 23, "Парковка       CARTS       Остановка 17", 16, "gold")
	ui:button(f, 16, 252, 378, 44, "К рации", function()
		app:go("radio")
	end)
end
local order =
	{ "board", "stub", "list", "flyer", "archive", "photo", "phone", "basket", "stop", "footage", "ruth" }
function Ledger.index(ui, app)
	local list = {}
	local s = app.state
	for _, key in order do
		if s.clues[key] then
			table.insert(list, { key, Story.documents[key].heading })
		end
	end
	for _, item in s.journal do
		local prefix = if item.action == "keep" then "КОПИЯ" else "МЭЙ"
		table.insert(list, { "event:" .. item.key, prefix .. "   /   " .. Story.events[item.key].title })
	end
	local pages = math.max(1, math.ceil(#list / 5))
	local page = math.clamp(app.page or 1, 1, pages)
	local f = panel(ui, app, "Архив   /   " .. page .. " из " .. pages, 378)
	if #list == 0 then
		label(
			f,
			22,
			80,
			366,
			95,
			"Здесь появятся документы всей смены. Загляните на доску рядом с табельными часами.",
			18,
			"faded",
			Enum.Font.Gotham,
			nil,
			true
		)
	end
	for i = 1, 5 do
		local row = list[(page - 1) * 5 + i]
		if row then
			ui:button(f, 15, 55 + (i - 1) * 49, 380, 44, row[2], function()
				app.document = row[1]
				app.fromIndex = true
				app:go("note")
			end)
		end
	end
	ui:button(f, 15, 315, 117, 46, "К рации", function()
		app:go("radio")
	end, "on")
	ui:button(f, 138, 315, 130, 46, "План", function()
		app:go("plan")
	end)
	if pages > 1 then
		ui:button(f, 274, 315, 121, 46, "Далее  >", function()
			app.page = page % pages + 1
			app:draw()
		end)
	end
end
function Ledger.note(ui, app)
	local id = app.document
	local key = string.match(id, "^event:(.+)$")
	local doc = if key then Story.events[key] else Story.documents[id]
	local event = app.state.incident
	local canFile = key and event and event.key == key and event.examined
	local f = ui:block(414, if canFile then 373 else 321, "paper")
	frame(f, 0, 0, 414, 7, "wine")
	label(
		f,
		21,
		18,
		370,
		23,
		if key then "РЕГИСТРАЦИЯ   /   КАНАЛ 17" else "BIRCH FALLS    /    АРХИВ",
		16,
		"wine"
	)
	label(f, 20, 46, 376, 36, doc.heading or doc.title, 24, "ink", bold)
	frame(f, 20, 88, 373, 1, "faded")
	label(f, 20, 94, 373, if canFile then 116 else 151, doc.text, 18, "ink", Enum.Font.Gotham, nil, true)
	if canFile then
		label(
			f,
			20,
			206,
			373,
			40,
			"Мэй сотрёт оригинал. Копию можно передать в газету.",
			15,
			"wine",
			bold,
			nil,
			true
		)
		local function file(action)
			app:send("evidence", key, action)
			close(app)
		end
		ui:button(f, 20, 252, 184, 46, "Сохранить", function()
			file("keep")
		end, "paper", K.One)
		ui:button(f, 211, 252, 182, 46, "Сообщить Мэй", function()
			file("send")
		end, nil, K.Two)
	end
	ui:button(
		f,
		20,
		if canFile then 307 else 255,
		374,
		46,
		if app.fromIndex
			then "К журналу"
			elseif canFile then "Решить позже по рации"
			else "Убрать",
		function()
			if app.fromIndex then
				app:go("index")
			else
				close(app)
			end
		end,
		if canFile then nil else "paper",
		K.Q
	)
	ui.keys[K.E] = ui.keys[K.Q]
	ui:reveal(f)
end
function Ledger.vote(ui, app)
	local s = app.state
	local f = panel(ui, app, "00:17  /  Отчёт", 401)
	app.deadline = label(f, 15, 53, 380, 25, "", 17, "gold")
	label(
		f,
		15,
		78,
		380,
		43,
		"Решает большинство голосов. Ничья или молчание вернут вас к началу ночи.",
		16,
		"white",
		Enum.Font.Gotham,
		nil,
		true
	)
	local copy = if not s.clues.archive
		then "Найдите папку в OFFICE"
		elseif s.erased then "Мэй стёрла запись. Других копий нет."
		else "Сохраните улику или кадр 04 в CCTV"
	for i, option in
		{
			{ "ride", "Остановить рейс", Story.path(s) },
			{ "copy", "Отправить в газету", copy },
			{ "seal", "Стереть плёнку", "" },
		}
	do
		local key, title, hint = table.unpack(option)
		local y = 129 + (i - 1) * 68
		if Story.allowed(s, key) then
			if app.me.vote == key then
				frame(f, 15, y, 379, 57, "verdigris")
				label(f, 26, y, 356, 57, "✓  " .. title .. "   /   " .. s.votes[key], 18, "mint", bold)
			else
				ui:button(f, 15, y, 379, 57, title .. "    /    " .. s.votes[key], function()
					app:send("vote", key)
				end)
			end
		else
			label(f, 16, y, 355, 24, title, 17, "faded", bold)
			label(f, 16, y + 26, 376, 27, hint, 16, "gold")
		end
	end
	ui:button(f, 15, 339, 379, 46, "К рации", function()
		app:go("radio")
	end, "on")
end
return Ledger
