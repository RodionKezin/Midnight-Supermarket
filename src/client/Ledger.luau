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
local medium = Enum.Font.GothamMedium
local center, right = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local function leaveKeys(ui, app)
	local function back()
		close(app)
	end
	ui.keys[K.R], ui.keys[K.Q] = back, back
	return back
end

-- Receiver housing and speaker grille. The LCD is a separate surface from
-- the hard keys, leaving one contrasting key for time-critical decisions.
local function panel(ui, app, title, h)
	local f = Print.stroke(Print.corner(ui:block(410, h, "chassis"), 10), "black", 0.1, 2)
	Print.corner(frame(f, 17, 20, 8, 8, "gold"), 4)
	label(f, 34, 4, 166, 40, title, 19, "white", bold)
	for i = 0, 8 do
		Print.corner(frame(f, 212 + i * 7, 14, 3, 21, "black"), 2)
	end
	local back = ui:button(f, 283, 2, 116, 44, "Закрыть", leaveKeys(ui, app), "quiet")
	if Print.keycap(back, 4, 9, "Q", true) then
		back.Caption.Position = UDim2.fromOffset(37, 0)
		back.Caption.Size = UDim2.fromOffset(77, 44)
	end
	if ui.entering then
		ui:reveal(f)
	end
	return f
end

function Ledger.radio(ui, app)
	local s, w = app.state, app.me
	local f = panel(ui, app, "Рация   0" .. w.slot, 366)
	local lcd = Print.stroke(Print.corner(frame(f, 15, 49, 380, 182, "D5D8AE"), 4), "black", 0, 3)
	local info = Story.weather[s.weather]
	for i = 1, 4 do
		frame(lcd, 7 + i * 5, 24 - i * 4, 3, i * 4, "ink")
	end
	label(lcd, 38, 4, 101, 24, "КАНАЛ 17", 16, "ink")
	label(lcd, 133, 4, 236, 24, info.title .. "   •   " .. s.team .. " из 4", 15, "bottle", medium, right)
	frame(lcd, 11, 30, 358, 1, "bottle")
	label(lcd, 11, 31, 358, 42, A.carry(w) or info.text, 16, "ink", medium, nil, true)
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
		local y = 76 + 23 * (i - 1)
		Print.stroke(frame(lcd, 13, y + 7, 9, 9, "ink", 1), "bottle", 0, 1.5)
		label(lcd, 31, y, 338, 23, todo[i], 16, "ink", medium)
	end
	local empty = {}
	local short = { "01", "02", "03", "Холод", "Хлеб", "Фрукты" }
	for i, n in s.stock do
		if n <= 1 then
			table.insert(empty, i)
		end
	end
	local low = {}
	for _, i in empty do
		table.insert(low, if #empty > 2 then short[i] else Store.departments[i].name)
	end
	frame(lcd, 11, 149, 358, 1, "bottle")
	label(
		lcd,
		11,
		151,
		358,
		27,
		if #low == 0
			then "Товар есть во всех отделах"
			else "На исходе   " .. table.concat(low, ", "),
		15,
		"bottle",
		bold
	)
	local e = s.incident
	ui:button(f, 16, 244, 185, 48, "Журнал", function()
		app.page = 1
		app:go("index")
	end, "letter")
	if w.carry then
		ui:button(f, 209, 244, 185, 48, "Вернуть груз", function()
			app:send("drop")
		end, "paper")
	elseif s.team > 1 and s.phase ~= "intro" then
		ui:button(f, 209, 244, 185, 48, "Вызвать коллег", function()
			app:go("call")
		end, "letter")
	else
		ui:button(f, 209, 244, 185, 48, "План магазина", function()
			app:go("plan")
		end, "letter")
	end
	if s.phase == "closing" then
		ui:button(f, 16, 301, 378, 48, "Последний рейс  ·  голосование", function()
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
		end, "dark")
	end
end
function Ledger.call(ui, app)
	local f = panel(ui, app, "Вызов группы", 325)
	for n, key in { "support", "video", "reserve", "stop" } do
		local btn = ui:button(f, 16, 57 + (n - 1) * 52, 378, 46, Story.chatter[key], function()
			app:send("ping", key)
			close(app)
		end, "letter")
		label(btn, 5, 3, 43, 40, "0" .. n, 16, "wine", nil, center)
		btn.Caption.TextXAlignment = Enum.TextXAlignment.Left
		btn.Caption.Position = UDim2.fromOffset(54, 0)
		btn.Caption.Size = UDim2.fromOffset(312, 46)
		btn.Caption.Font = medium
	end
	ui:button(f, 16, 266, 378, 44, "К рации", function()
		app:go("radio")
	end, "on")
end
-- Print the same signs that are mounted above the actual doors, in the
-- order seen from the car park. The highlight is a local snapshot only.
function Ledger.plan(ui, app)
	local f = ui:block(478, 396, "paper")
	frame(f, 0, 0, 478, 6, "wine")
	Print.brand(f, 17, 19, "wine", "paper")
	label(f, 153, 13, 308, 32, "План магазина", 24, "ink", bold, right)
	local function block(x, y, w, h, name, sub, active, color)
		local box = frame(f, x, y, w, h, if active then "wine" else color or "biscuit")
		local ink = if active then "white" else "ink"
		if sub then
			label(box, 2, 3, w - 4, h / 2, name, 15, ink, bold, center)
			label(box, 2, h / 2, w - 4, h / 2 - 2, sub, 14, ink, medium, center)
		else
			label(box, 2, 0, w - 4, h, name, 15, ink, bold, center)
		end
	end
	local here = app.planAt
	local x, z = if here then here.X else 0, if here then here.Z else 0
	local side = math.abs(x) > 38
	local stock = z >= -40 and z < -23 and not side
	local aisle = z >= -16 and z <= 8 and not side
	local front = z > 8 and z <= 26 and not side
	local start = -math.huge
	for i, room in
		{
			{ "POWER", "Щит", -26 },
			{ "SUPPLY", "Уборка", -14 },
			{ "STOCK", "Склад", 4 },
			{ "STAFF", "Табель", 16 },
			{ "OFFICE", "Архив", 27 },
			{ "CCTV", "Камеры", math.huge },
		}
	do
		block(17 + 74 * (i - 1), 86, 73, 51, room[1], room[2], stock and x >= start and x < room[3])
		start = room[3]
	end
	block(17, 53, 443, 30, "Служебный двор    •    Приёмка", nil, z < -40, "D6DECE")
	block(17, 140, 443, 26, "Коридор", nil, z >= -23 and z < -16 and not side, "D6DECE")
	start = -math.huge
	for i, row in
		{
			{ "Холод", "Напитки", -26 },
			{ "01", "Завтраки", -12 },
			{ "02", "Бакалея", 1.5 },
			{ "03", "Для дома", 17 },
			{ "Фрукты", "Овощи", 31 },
			{ "Хлеб", "Пекарня", math.huge },
		}
	do
		block(19 + 74 * (i - 1), 179, 69, 56, row[1], row[2], aisle and x >= start and x < row[3])
		start = row[3]
	end
	for i, text in { "Телефон", "Касса 01", "Вход", "Касса 02" } do
		local area = if x < -23 then 1 elseif x < -4 then 2 elseif x < 13 then 3 else 4
		block(17 + 111 * (i - 1), 248, 110, 32, text, nil, front and area == i)
	end
	block(
		17,
		283,
		443,
		34,
		"Тележки      •      Парковка      •      Остановка 17",
		nil,
		z >= -40 and (z > 26 or side),
		"D6DECE"
	)
	frame(f, 18, 355, 12, 12, "wine")
	label(f, 40, 338, 157, 46, "Вы здесь", 16, "wine", medium)
	ui:button(f, 205, 338, 115, 46, "Закрыть", leaveKeys(ui, app), "text")
	ui:button(f, 325, 338, 135, 46, "К рации", function()
		app:go("radio")
	end, "paper")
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
		local prefix = if item.action == "keep" then "Копия" else "Мэй"
		table.insert(list, { "event:" .. item.key, prefix .. "   ·   " .. Story.events[item.key].title })
	end
	local pages = math.max(1, math.ceil(#list / 5))
	local page = math.clamp(app.page or 1, 1, pages)
	local f = ui:block(414, 411, "paper")
	frame(f, 0, 0, 414, 6, "wine")
	Print.brand(f, 18, 19, "wine", "paper")
	label(f, 19, 45, 275, 35, "Журнал смены", 26, "ink", bold)
	label(f, 295, 50, 101, 30, page .. " из " .. pages, 16, "pencil", nil, right)
	ui:button(f, 292, 6, 104, 44, "Закрыть", leaveKeys(ui, app), "text")
	frame(f, 18, 88, 378, 1, "ink")
	if #list == 0 then
		label(
			f,
			34,
			104,
			349,
			188,
			"Здесь появятся документы всей смены. Загляните на доску рядом с табельными часами.",
			18,
			"pencil",
			medium,
			nil,
			true
		)
	end
	for i = 1, 5 do
		local id = (page - 1) * 5 + i
		local y = 90 + (i - 1) * 49
		local row = list[id]
		frame(f, 18, y + 47, 378, 1, "rule")
		if row then
			local line = ui:button(f, 18, y, 378, 47, row[2], function()
				app.document = row[1]
				app.fromIndex = true
				app:go("note")
			end, "text")
			label(line, 1, 0, 38, 47, ("%02d"):format(id), 15, "pencil")
			line.Caption.Position = UDim2.fromOffset(43, 0)
			line.Caption.Size = UDim2.fromOffset(310, 47)
			line.Caption.TextXAlignment = Enum.TextXAlignment.Left
			line.Caption.Font = medium
			label(line, 354, 0, 22, 47, "›", 23, "wine", bold, right)
			if i == 1 then
				ui.first = line
			end
		end
	end
	ui:button(f, 18, 349, 117, 46, "К рации", function()
		app:go("radio")
	end, "paper")
	ui:button(f, 144, 349, 120, 46, "План", function()
		app:go("plan")
	end, "text")
	if pages > 1 then
		ui:button(f, 272, 349, 124, 46, "Далее  ›", function()
			app.page = page % pages + 1
			app:draw()
		end, "letter")
	end
	if ui.entering then
		ui:reveal(f)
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
	Print.brand(f, 20, 18, "wine", "paper")
	label(
		f,
		174,
		17,
		219,
		24,
		if key then "Запись по рации" else "Архив смены",
		16,
		"pencil",
		nil,
		right
	)
	label(f, 20, 46, 376, 36, doc.heading or doc.title, 24, "ink", bold)
	frame(f, 20, 88, 373, 1, "faded")
	label(f, 20, 94, 373, if canFile then 108 else 151, doc.text, 18, "ink", Enum.Font.Gotham, nil, true)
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
		end, "dark", K.Two)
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
		if canFile then "text" else "paper",
		K.Q
	)
	ui.keys[K.E] = ui.keys[K.Q]
	ui:reveal(f)
end
function Ledger.vote(ui, app)
	local s = app.state
	local f = panel(ui, app, "Последний рейс", 401)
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
				local chosen = frame(f, 15, y, 379, 57, "bottle")
				label(chosen, 16, 0, 285, 57, "✓  " .. title, 18, "mint", bold)
				label(chosen, 309, 0, 51, 57, tostring(s.votes[key]), 20, "mint", nil, right)
			else
				local choice = ui:button(f, 15, y, 379, 57, title, function()
					app:send("vote", key)
				end, "letter")
				choice.Caption.Position = UDim2.fromOffset(16, 0)
				choice.Caption.Size = UDim2.fromOffset(285, 57)
				choice.Caption.TextXAlignment = Enum.TextXAlignment.Left
				label(choice, 309, 0, 51, 57, tostring(s.votes[key]), 20, "ink", nil, right)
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
