local Shared = game.ReplicatedStorage.Shared
local Store = require(Shared.Store)
local Visitors = require(Shared.Visitors)
local Print = require(script.Parent.Print)
local frame, label = Print.frame, Print.label
local Keys = Enum.KeyCode
local center, right = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local bold, headline = Enum.Font.GothamBold, Enum.Font.GothamBlack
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
	label(f, 30, 157, 326, 24, "КАССОВАЯ СМЕНА    /    23:47", 16, "faded")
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
	local f = ui:block(436, 364, "night")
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
	ui:button(f, 20, 295, 395, 48, "Назад", function()
		app:go(if app.state then "play" else "title")
	end, "on", Keys.Q)
end

local function play(ui, app)
	local f = ui:block(310, 78, "night", 0, 0, 0.02, 0.02, 0.16)
	frame(f, 0, 0, 3, 78, "gold")
	app.clock = label(f, 13, 5, 285, 21, "", 16, "gold")
	app.goal = label(f, 13, 26, 286, 46, "", 15, "white", bold, nil, true)
	app.reticle = ui:block(4, 4, "paper", 0.5, 0.5, 0.5, 0.5, 0.12)
	local chip = ui:block(295, 46, "night", 0.5, 0.5, 0.5, 0.638, 0.12)
	app.chip = chip
	app.actionButton = ui:button(chip, 1, 1, 293, 44, "", function()
		app:use()
	end, "on", Keys.E)
	chip.Visible = false
	local small = ui.w < 440
	local keys = ui:block(74, 43, "night", 1, 0, 0.98, if small then 0.15 else 0.02)
	ui:button(keys, 0, 0, 74, 43, "Опции", function()
		app:go("settings")
	end, nil, Keys.M)
end

local function cash(ui, app)
	local c = app.customer
	local f = ui:block(316, 336, "night", 1, 0.5, 0.98, 0.48, 0.025)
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
			"На ленте: " .. Store.products[c.items[c.scanned + 1]][2],
			17,
			"gold"
		)
		ui:button(f, 14, 226, 288, 47, "Сканировать   [E]", function()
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
	ui:button(f, 14, 282, 288, 40, "Оставить кассу   [Q]", function()
		app:send("cancel")
	end, nil, Keys.Q)
end

local function receipt(ui, app)
	local r = app.slip
	local f = ui:block(288, 304, "paper", 1, 0.5, 0.965, 0.46)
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
	ui:button(f, 18, 242, 252, 44, "Отдать чек   [E]", function()
		app:go("play")
	end, "paper", Keys.E)
	ui:reveal(f)
end
local function result(ui, app)
	local f = ui:block(412, 232, "paper")
	label(f, 18, 18, 370, 35, "Смена закрыта", 24, "ink", headline)
	label(
		f,
		18,
		72,
		365,
		54,
		"Покупок: " .. app.state.served .. "   /   Ушли: " .. app.state.lost,
		19,
		"ink"
	)
	ui:button(f, 16, 158, 380, 53, "Ещё одна смена", function()
		app:send("join")
	end, "paper")
end
local screens =
	{ title = title, brief = brief, play = play, settings = settings, cash = cash, receipt = receipt, result = result }
function Interface.draw(app)
	local ui = app.ui
	ui:reset()
	screens[app.mode](ui, app)
	if app.mode ~= "play" then
		ui:select()
	end
	local w = if ui.w < 550 then 352 else 492
	local toast = ui:block(w, 68, "night", 0.5, 1, 0.5, 0.97, 0.07)
	app.toast = toast
	app.speaker = label(toast, 12, 2, w - 24, 20, "", 14, "gold")
	app.message = label(toast, 12, 21, w - 24, 45, "", 16, "white", Enum.Font.Gotham, nil, true)
	toast.Visible = false
end
return Interface
