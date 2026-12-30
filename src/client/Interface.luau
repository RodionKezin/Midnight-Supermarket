local Shared = game.ReplicatedStorage.Shared
local Store = require(Shared.Store)
local Visitors = require(Shared.Visitors)
local Print = require(script.Parent.Print)
local frame, label = Print.frame, Print.label
local Keys = Enum.KeyCode
local center, right = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local bold, headline = Enum.Font.GothamBold, Enum.Font.GothamBlack
local Ledger = require(script.Parent.Ledger)
local Devices = require(script.Parent.Devices)
local Story = require(Shared.Story)
local Interface = {}

local function title(ui, app)
	local narrow = ui.w < 600
	local f = ui:block(385, 315, "night", 0, 1, if narrow then 0.025 else 0.06, 0.92, 0.12)
	frame(f, 0, 0, 6, 315, "wine")
	frame(f, 6, 0, 3, 315, "gold")
	label(f, 30, 18, 315, 22, "BIRCH FALLS    /    OR    •    1999", 16, "gold")
	label(f, 26, 45, 339, 57, "MIDNIGHT", 55, "paper", headline)
	label(f, 30, 104, 332, 27, "S U P E R M A R K E T", 23, "white", bold)
	frame(f, 30, 149, 324, 1, "line")
	label(
		f,
		30,
		157,
		326,
		24,
		if app.marks > 0
			then "ШТАМПЫ ЗА СЕАНС    " .. app.marks .. " / 4"
			else "НОЧНАЯ СМЕНА    /    23:47",
		16,
		"faded"
	)
	ui:button(
		f,
		30,
		192,
		324,
		48,
		if app.count > 0
			then "Войти в смену   ·   " .. app.count .. "/4"
			else "Заступить на смену",
		function()
			app:go("brief")
		end,
		"on",
		Keys.Return
	)
	ui:button(f, 30, 249, 324, 43, "Настройки", function()
		app:go("settings")
	end)
	ui:reveal(f)
end

local function brief(ui, app)
	local f = ui:block(434, 289, "paper")
	frame(f, 0, 0, 434, 9, "wine")
	label(f, 23, 24, 380, 23, "MIDNIGHT    /    ОТДЕЛ КАДРОВ", 16, "wine")
	label(f, 23, 57, 385, 42, "Лист дежурства", 30, "ink", headline)
	label(
		f,
		23,
		106,
		383,
		68,
		if app.count > 0
			then "Ночь уже началась. Догоняйте смену. Рация подскажет, где нужны руки."
			else "Сначала отметьтесь у часов в комнате персонала. Я на связи по рации.\n                                      — Мэй",
		18,
		"ink",
		Enum.Font.Gotham,
		nil,
		true
	)
	frame(f, 23, 187, 388, 1, "faded")
	ui:button(f, 23, 209, 110, 52, "Назад", function()
		app:go("title")
	end, nil, Keys.Q)
	ui:button(f, 141, 209, 269, 52, "Принять смену", function()
		app:send("join")
	end, "paper", Keys.Return)
	ui:reveal(f)
end

local function settings(ui, app)
	local f = ui:block(436, 418, "night")
	label(f, 20, 13, 390, 30, "НАСТРОЙКА  /  17-A", 18, "gold")
	local function option(labelText, y, key, step, lo, hi)
		local function adjust(n)
			app.options[key] = math.clamp(math.round(10 * (app.options[key] + n * step)) / 10, lo, hi)
			app:draw()
		end
		label(f, 20, y, 203, 43, labelText, 17, "white", bold)
		ui:button(f, 230, y, 53, 43, "−", function()
			adjust(-1)
		end)
		label(f, 284, y, 76, 43, tostring(app.options[key]), 18, "mint", nil, center)
		ui:button(f, 362, y, 53, 43, "+", function()
			adjust(1)
		end)
	end
	option("Поле зрения", 56, "fov", 5, 60, 90)
	option("Чувствительность", 108, "sensitivity", 0.2, 0.4, 2)
	ui:button(
		f,
		20,
		162,
		395,
		44,
		if app.options.motion
			then "Движение камеры  /  вкл"
			else "Движение камеры  /  выкл",
		function()
			app.options.motion = not app.options.motion
			app:draw()
		end
	)
	ui:button(
		f,
		20,
		214,
		395,
		44,
		if app.options.low then "Графика  /  экономная" else "Графика  /  полная",
		function()
			app.options.low = not app.options.low
			app:draw()
		end
	)
	ui:button(
		f,
		20,
		266,
		395,
		44,
		if app.options.effects
			then "Перепады света  /  вкл"
			else "Перепады света  /  выкл",
		function()
			app.options.effects = not app.options.effects
			app:draw()
		end
	)
	label(
		f,
		20,
		377,
		395,
		26,
		"Изменения действуют до выхода из игры",
		14,
		"faded",
		nil,
		center
	)
	ui:button(f, 20, 318, 191, 50, "Звук и титры", function()
		app:go("sound")
	end)
	ui:button(f, 220, 318, 195, 50, "Назад", function()
		app:go(if app.state then "play" else "title")
	end, "on", Keys.Q)
end

local function sound(ui, app)
	local f = ui:block(414, 373, "night")
	label(f, 18, 12, 376, 28, "АУДИО    /    МИКШЕР", 18, "gold")
	for n, item in
		{
			{ "ambience", "Пространство" },
			{ "foley", "Действия" },
			{ "radio", "Радио и приборы" },
		}
	do
		local k = item[1]
		local y = 47 + (n - 1) * 51
		local function adjust(d)
			app.options[k] = math.clamp(app.options[k] + d, 0, 10)
			app:draw()
		end
		label(f, 18, y, 185, 45, item[2], 17, "white", bold)
		ui:button(f, 220, y, 53, 45, "−", function()
			adjust(-1)
		end)
		label(f, 274, y, 68, 45, tostring(app.options[k]), 18, "mint", nil, center)
		ui:button(f, 343, y, 53, 45, "+", function()
			adjust(1)
		end)
	end
	ui:button(
		f,
		18,
		205,
		378,
		45,
		if app.options.captions
			then "Звуковые подсказки  /  вкл"
			else "Звуковые подсказки  /  выкл",
		function()
			app.options.captions = not app.options.captions
			app:draw()
		end
	)
	label(
		f,
		18,
		255,
		378,
		48,
		app.audioStatus or "Диалоги и поручения всегда видны.",
		15,
		"gold",
		Enum.Font.Gotham,
		nil,
		true
	)
	ui:button(f, 18, 311, 378, 46, "К настройкам", function()
		app:go("settings")
	end, "on", Keys.Q)
end
local function play(ui, app)
	local small = ui.w < 480 * ui.scale
	local f = ui:block(306, 76, "night", 0, 0, 0.02, 0.02, 0.16)
	frame(f, 0, 0, 3, 76, "gold")
	app.clock = label(f, 13, 5, 280, 21, "", 16, "gold")
	app.goal = label(f, 13, 26, 281, 45, "", 15, "white", bold, nil, true)
	app.progress = frame(f, 3, 74, 303, 2, "faded")
	-- Screen center differs from the inset UI center on phones and desktop.
	app.reticle = ui:block(4, 4, "paper", 0.5, 0.5, 0.5, 0.5, 0.1)
	local chip = ui:block(292, 50, "night", 0.5, 0.5, 0.5, if ui.h < 390 then 0.604 else 0.638, 0.12)
	app.chip = chip
	app.actionButton = ui:button(chip, 1, 1, 290, 48, "", function()
		app:use()
	end, "on", Keys.E)
	chip.Visible = false
	local keys = ui:block(164, 44, "night", 1, 0, 0.98, if small then 0.02 + 82 * ui.scale / ui.h else 0.02)
	ui:button(keys, 0, 0, 81, 44, Print.hint("Рация", "R"), function()
		app:go("radio")
	end, "paper", Keys.R)
	ui:button(keys, 83, 0, 81, 44, Print.hint("Опции", "M"), function()
		app:go("settings")
	end, nil, Keys.M)
end

local function side(ui, w, h, color)
	if ui.compact then
		local f = ui:block(w, h, color, 0.5, 1, 0.5, 0.98, 0.025)
		local scaler = f:FindFirstChildOfClass("UIScale")
		scaler.Scale = math.min(scaler.Scale, 0.55 * ui.h / h)
		return f
	end
	return ui:block(w, h, color, 1, 0.5, 0.98, 0.5, 0.025)
end
local function cash(ui, app)
	local c = app.customer
	local f = side(ui, 316, 336, "night")
	frame(f, 0, 0, 316, 34, "verdigris")
	label(f, 14, 2, 288, 30, "MID / 0" .. c.lane .. "     " .. Visitors[c.key].name, 18, "mint")
	for i, key in c.items do
		local product = Store.products[key]
		local scanned = i <= c.scanned
		local color = if scanned then "mint" elseif i == c.scanned + 1 then "gold" else "faded"
		local prefix = if scanned then "+ " elseif i == c.scanned + 1 then "> " else "  "
		label(f, 15, 40 + 24 * (i - 1), 192, 24, prefix .. product[1], 18, color)
		label(
			f,
			212,
			40 + 24 * (i - 1),
			86,
			24,
			if scanned then Store.money(product[3]) else "--.--",
			18,
			color,
			nil,
			right
		)
	end
	frame(f, 15, 143, 284, 1, "line")
	label(f, 15, 148, 125, 36, "ИТОГО", 20, "white", bold)
	label(f, 143, 148, 155, 36, Store.money(c.total), 25, "mint", nil, right)
	local lane = "till" .. c.lane
	if c.scanned < #c.items then
		label(
			f,
			15,
			190,
			287,
			29,
			"На ленте   /   " .. Store.products[c.items[c.scanned + 1]][2],
			17,
			"gold"
		)
		ui:button(f, 14, 226, 288, 47, Print.hint("Сканировать", "E"), function()
			app:send("scan", lane, c.id)
		end, "on", Keys.E)
	else
		label(
			f,
			15,
			190,
			286,
			28,
			if c.tender == "card" then "Подаёт карту" else "Протягивает купюру",
			17,
			"gold"
		)
		ui:button(f, 14, 226, 140, 47, "1  Наличные", function()
			app:send("cash", lane, c.id)
		end, "on", Keys.One)
		ui:button(f, 160, 226, 142, 47, "2  Карта", function()
			app:send("card", lane, c.id)
		end, "on", Keys.Two)
	end
	ui:button(f, 14, 282, 288, 40, Print.hint("Оставить кассу", "Q"), function()
		app:send("cancel")
	end, nil, Keys.Q)
end

local function receipt(ui, app)
	local r = app.slip
	local f = side(ui, 288, 304, "paper")
	label(f, 13, 12, 262, 30, "MIDNIGHT  •  17", 22, "ink", headline, center)
	label(
		f,
		19,
		42,
		255,
		21,
		string.format("ЧЕК   %04d     %s", r.number, Store.time(app.state, r.at)),
		16,
		"ink"
	)
	for i, k in r.items do
		local p = Store.products[k]
		label(f, 19, 52 + i * 23, 159, 23, p[1], 16, "ink")
		label(f, 178, 52 + i * 23, 90, 23, Store.money(p[3]), 16, "ink", nil, right)
	end
	label(f, 19, 173, 250, 29, "ОПЛАЧЕНО     " .. Store.money(r.total), 20, "wine", bold)
	for i = 1, 57 do
		frame(f, 17 + i * 4.32, 209, if i % 3 == 0 or i % 7 == 0 then 3 else 1, 19, "ink")
	end
	ui:button(f, 18, 242, 252, 44, Print.hint("Отдать чек", "E"), function()
		app:go("play")
	end, "paper", Keys.E)
	ui:reveal(f)
end
local function departure(ui, app)
	local story = Story.outcomes[app.state.outcome]
	local f = ui:block(469, 94, "night", 0.5, 1, 0.5, 0.94, 0.11)
	frame(f, 0, 0, 3, 94, "gold")
	label(f, 14, 6, 440, 25, "00:17    /    " .. story.title, 17, "gold")
	app.lastWords = label(f, 14, 31, 440, 59, story.lead, 18, "white", Enum.Font.Gotham, nil, true)
	ui:reveal(f)
end

local function result(ui, app)
	local s = app.report
	local story = Story.outcomes[s.outcome]
	local f = ui:block(447, 429, "paper")
	frame(f, 0, 0, 447, 8, "wine")
	label(
		f,
		20,
		17,
		405,
		24,
		"ШТАМП     /    " .. story.stamp .. "    •    " .. app.marks .. " из 4",
		16,
		"wine"
	)
	label(f, 19, 43, 409, 45, story.title, 32, "ink", headline)
	label(f, 20, 91, 404, 113, story.close, 17, "ink", Enum.Font.Gotham, nil, true)
	frame(f, 20, 212, 407, 1, "faded")
	label(
		f,
		20,
		220,
		404,
		27,
		"Покупки  " .. s.served .. "    Ушли  " .. s.lost .. "    Помощь  " .. s.helped,
		17,
		"ink"
	)
	label(
		f,
		20,
		247,
		404,
		27,
		"Работа  " .. s.work .. "    Копии  " .. s.saved .. "    Мэй  " .. s.reported,
		17,
		"ink"
	)
	label(
		f,
		20,
		281,
		403,
		53,
		if s.outcome == "ride"
			then "В следующий раз загляните в папку управляющей."
			else "На обороте первой копии — билет. В кадре 04 — пассажир.",
		16,
		"wine",
		bold,
		nil,
		true
	)
	ui:button(f, 20, 349, 131, 53, "В меню", function()
		app:menu()
	end, nil, Keys.Q)
	ui:button(
		f,
		158,
		349,
		268,
		53,
		if app.count > 0 then "Войти в новую смену" else "Ещё одна смена",
		function()
			app:send("join")
		end,
		"paper",
		Keys.Return
	)
	ui:reveal(f)
end
local screens = {
	title = title,
	brief = brief,
	play = play,
	settings = settings,
	sound = sound,
	cash = cash,
	receipt = receipt,
	departure = departure,
	result = result,
}
function Interface.draw(app)
	local ui = app.ui
	ui:reset()
	local show = screens[app.mode] or Ledger[app.mode] or Devices[app.mode]
	show(ui, app)
	if app.mode ~= "play" then
		ui:select()
	end
	local sales = app.mode == "cash" or app.mode == "receipt"
	local video = app.mode == "video"
	local toast
	local w = if ui.w < 550 then 352 else 482
	if sales and not ui.compact then
		local width = if app.mode == "cash" then 316 else 288
		local height = if app.mode == "cash" then 336 else 304
		w = math.min(442, (ui.w * 0.95 - width * math.min(ui.scale, (ui.h - 12) / height)) / ui.scale - 8)
		toast = ui:block(w, if w < 270 then 105 else 83, "night", 0, 1, 0.02, 0.98, 0.07)
	elseif sales then
		toast = ui:block(w, 78, "night", 0.5, 0, 0.5, 0.013, 0.07)
	elseif video then
		local top = math.max(68 * ui.scale, ui.h * 0.025 + 62 * ui.scale)
		local bottom = ui.h * 0.97 - 112 * ui.scale
		local y = math.max(top, bottom - math.min(ui.h * 0.19, 81 * ui.scale))
		toast = ui:block(
			w,
			70,
			"night",
			0.5,
			1,
			0.5,
			math.clamp((y + 70 * ui.scale) / ui.h, 0.02, bottom / ui.h),
			0.13
		)
	else
		toast = ui:block(w, 72, "night", 0.5, 1, 0.5, 0.97, 0.07)
	end
	local h = toast.Size.Y.Offset
	app.toast = toast
	app.speaker = label(toast, 12, 2, w - 24, 20, "", 14, "gold")
	app.message = label(toast, 12, 21, w - 24, h - 24, "", 16, "white", Enum.Font.Gotham, nil, true)
	toast.Visible = false
end
return Interface
