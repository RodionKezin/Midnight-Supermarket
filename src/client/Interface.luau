local Shared = game.ReplicatedStorage.Shared
local Register = require(script.Parent.Register)
local Print = require(script.Parent.Print)
local frame, label = Print.frame, Print.label
local Keys = Enum.KeyCode
local center, right = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local bold, headline = Enum.Font.GothamBold, Enum.Font.GothamBlack
local Ledger = require(script.Parent.Ledger)
local Devices = require(script.Parent.Devices)
local Story = require(Shared.Story)
local Settings = require(script.Parent.Settings)
local Interface = {}

local function title(ui, app)
	local f = ui:block(440, 299, "black", 0, 1, if ui.w < 640 then 0.044 else 0.07, 0.908, 1)
	local banner = frame(f, 0, 0, 79, 87, "wine")
	Print.moon(banner, 12, 14, 53, "paper", "wine")
	frame(banner, 0, 76, 79, 3, "gold")
	frame(banner, 0, 81, 79, 2, "paper")
	label(f, 91, 0, 349, 62, "MIDNIGHT", 62, "white", headline)
	label(f, 94, 61, 344, 26, "S U P E R M A R K E T", 24, "paper", bold)
	label(f, 1, 103, 432, 22, "БИРЧ-ФОЛС, ОРЕГОН    •    6 НОЯБРЯ 1999", 14, "gold")
	local join = if app.count > 0
		then "Войти в смену    " .. app.count .. "/4"
		else "Заступить на смену"
	local start = ui:button(f, 0, 148, 320, 60, join, function()
		app:go("brief")
	end, "paper", Keys.Return)
	start.Caption.Position = UDim2.fromOffset(20, 0)
	start.Caption.Size = UDim2.fromOffset(247, 60)
	start.Caption.TextXAlignment = Enum.TextXAlignment.Left
	start.Caption:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 21
	frame(start, 274, 29, 23, 2, "white")
	for _, s in { -1, 1 } do
		frame(start, 286, 29 + s * 4, 12, 2, "white").Rotation = -s * 45
	end
	local prefs = ui:button(f, 0, 215, 320, 52, "Настройки", function()
		app:go("settings")
	end, "quiet", Keys.M)
	prefs.Caption.Position = UDim2.fromOffset(20, 0)
	prefs.Caption.Size = UDim2.fromOffset(250, 52)
	prefs.Caption.TextXAlignment = Enum.TextXAlignment.Left
	for i = 0, 2 do
		frame(prefs, 273, 18 + i * 7, 23, 2, "paper")
		frame(prefs, if i == 1 then 285 else 278, 16 + i * 7, 4, 6, "paper")
	end
	if app.marks > 0 then
		label(
			f,
			20,
			275,
			364,
			23,
			"Собрано штампов   " .. app.marks .. " из 4",
			15,
			"gold",
			bold
		)
	end
	if ui.entering then
		ui:reveal(f)
	end
end

local function brief(ui, app)
	local f = ui:block(440, 322, "paper")
	frame(f, 0, 0, 440, 6, "wine")
	Print.brand(f, 24, 22, "wine", "paper")
	label(f, 214, 20, 202, 26, "6 НОЯ  1999    23:47", 15, "pencil", nil, right)
	frame(f, 24, 57, 392, 1, "ink")
	label(f, 23, 69, 385, 48, "Ночная смена", 31, "ink", headline)
	local note = if app.count > 0
		then "Магазин уже открыт. Загляните в рацию, там есть список дел и журнал смены."
		else "Отметьтесь у табельных часов в комнате персонала. Если понадоблюсь, я на связи."
	app.advice = label(f, 24, 119, 391, 65, note, 19, "ink", Enum.Font.Gotham, nil, true)
	app.defaultAdvice = note
	label(f, 24, 186, 390, 26, "Мэй, управляющая", 16, "wine", bold, right)
	for n = 0, 38 do
		frame(f, 24 + n * 10, 229, 6, 1, "pencil")
	end
	ui:button(f, 23, 248, 110, 51, "Назад", function()
		app:go("title")
	end, "text", Keys.Q)
	ui.first = ui:button(f, 149, 248, 267, 51, "Принять смену", function()
		app:send("join")
	end, "paper", Keys.Return)
	if ui.entering then
		ui:reveal(f)
	end
end

local function play(ui, app)
	local small = ui.w < 640 * ui.scale
	local stacked = ui.w < 494 * ui.scale
	local f = ui:block(323, 80, "black", 0, 0, 0.018, 0.025, 0.18)
	Print.fade(f, { { 0, 0.01 }, { 0.65, 0.18 }, { 1, 1 } })
	local dial = Print.stroke(Print.corner(frame(f, 13, 12, 16, 16, "black", 1), 8), "gold", 0, 1.6)
	frame(dial, 7, 3, 2, 6, "gold")
	frame(dial, 8, 7, 5, 2, "gold")
	app.clock = label(f, 39, 3, 79, 34, "", 23, "white", bold)
	app.condition = label(f, 119, 5, 177, 30, "", 15, "gold", Enum.Font.GothamMedium)
	app.goal = label(f, 13, 35, 269, 41, "", 16, "white", Enum.Font.GothamMedium, nil, true)
	Print.stroke(app.goal, "black", 0.48, 1.3)
	app.reticle =
		Print.stroke(Print.corner(ui:block(4, 4, "white", 0.5, 0.5, 0.5, 0.5, 0.08), 3), "ink", 0.18, 1.2)
	local chip = ui:block(289, 47, "black", 0.5, 0.5, 0.5, if ui.h < 390 then 0.603 else 0.637, 0.12)
	app.chip = chip
	local act = ui:button(chip, 0, 0, 289, 47, "", function()
		app:use()
	end, "quiet", Keys.E)
	if Print.keycap(act, 11, 11, "E", true) then
		act.Caption.Position = UDim2.fromOffset(46, 0)
		act.Caption.Size = UDim2.fromOffset(235, 47)
	end
	frame(chip, 0, 45, 289, 2, "gold")
	app.actionButton = act
	chip.Visible = false
	local w, h = if small then 148 else 265, if small then 56 else 46
	local keys =
		ui:block(w, h, "black", 1, 0, 0.982, if stacked then 0.025 + 86 * ui.scale / ui.h else 0.025, 0.18)
	Print.fade(keys, { { 0, 0.39 }, { 0.51, 0.1 }, { 1, 0 } })
	local first = if small then 67 else 109
	local function command(x, width, ch, text, fn, key)
		local btn = ui:button(keys, x, 0, width, h, text, fn, "quiet", key)
		local caption = btn.Caption
		caption.Font = Enum.Font.GothamMedium
		if small then
			local u = width / 2
			if ch == "R" then
				Print.stroke(frame(btn, u - 7, 12, 14, 14, "night", 1), "white", 0, 1.4)
				frame(btn, u - 6, 7, 2, 6, "white")
				frame(btn, u - 4, 15, 8, 2, "white")
				frame(btn, u - 4, 20, 3, 3, "gold")
			else
				for i = 0, 2 do
					frame(btn, u - 9, 11 + i * 6, 18, 1, "white")
					frame(btn, u + (if i == 1 then 3 else -5), 9 + i * 6, 3, 5, "white")
				end
			end
			caption.Position = UDim2.fromOffset(3, 29)
			caption.Size = UDim2.fromOffset(width - 6, 21)
		elseif Print.keycap(btn, 10, 10, ch, true) then
			caption.Position = UDim2.fromOffset(42, 0)
			caption.Size = UDim2.fromOffset(width - 50, h)
		end
	end
	command(0, first, "R", "Рация", function()
		app:go("radio")
	end, Keys.R)
	frame(keys, first, 10, 1, h - 20, "line")
	command(first + 1, w - first - 1, "M", "Настройки", function()
		app:go("settings")
	end, Keys.M)
end

local function departure(ui, app)
	local story = Story.outcomes[app.state.outcome]
	local f = ui:block(509, 96, "black", 0.5, 1, 0.5, 0.94, 0.1)
	Print.fade(f, { { 0, 1 }, { 0.1, 0.06 }, { 0.9, 0.06 }, { 1, 1 } })
	label(f, 42, 7, 425, 25, "00:17     " .. story.title, 17, "gold", bold, center)
	app.lastWords = label(f, 42, 31, 425, 57, story.lead, 18, "white", Enum.Font.GothamMedium, center, true)
	ui:reveal(f)
end

local function result(ui, app)
	local s = app.report
	local story = Story.outcomes[s.outcome]
	local f = ui:block(466, 440, "paper")
	frame(f, 0, 0, 466, 6, "wine")
	Print.brand(f, 22, 21, "wine", "paper")
	label(f, 22, 48, 179, 21, "Штампов   " .. app.marks .. " из 4", 14, "pencil")
	local stamp = Print.stroke(frame(f, 237, 20, 205, 45, "paper"), "wine", 0.12, 2)
	stamp.Rotation = -2.5
	Print.stroke(frame(stamp, 4, 4, 197, 37, "paper"), "wine", 0.3)
	label(stamp, 10, 5, 185, 35, story.stamp, 16, "wine", bold, center)
	label(f, 21, 73, 424, 41, story.title, 31, "ink", headline)
	label(f, 22, 117, 422, 96, story.close, 17, "ink", Enum.Font.Gotham, nil, true)
	frame(f, 22, 221, 422, 1, "ink")
	frame(f, 232, 230, 1, 75, "rule")
	frame(f, 22, 315, 422, 1, "ink")
	for i, item in
		{
			{ "Продажи", s.served },
			{ "Ушли без покупок", s.lost },
			{ "Помощь в зале", s.helped },
			{ "Поручения", s.work },
			{ "Сохранено копий", s.saved },
			{ "Передано Мэй", s.reported },
		}
	do
		local x, y = if i > 3 then 249 else 22, 228 + 26 * ((i - 1) % 3)
		label(f, x, y, 159, 26, item[1], 15, "pencil", Enum.Font.GothamMedium)
		label(f, x + 162, y, 33, 26, tostring(item[2]), 17, "ink", bold, right)
	end
	label(
		f,
		22,
		322,
		422,
		47,
		if s.outcome == "ride"
			then "В следующий раз загляните в папку управляющей."
			else "На обороте первой копии ищите билет. Проверьте камеру 04.",
		16,
		"wine",
		bold,
		nil,
		true
	)
	ui:button(f, 22, 376, 133, 48, "В меню", function()
		app:menu()
	end, "text", Keys.Q)
	ui.first = ui:button(
		f,
		165,
		376,
		279,
		48,
		if app.count > 0 then "Войти в новую смену" else "Ещё одна смена",
		function()
			app:send("join")
		end,
		"paper",
		Keys.Return
	)
	if ui.entering then
		ui:reveal(f)
	end
end
local screens = {
	title = title,
	brief = brief,
	play = play,
	settings = Settings.settings,
	sound = Settings.sound,
	cash = Register.cash,
	receipt = Register.receipt,
	departure = departure,
	result = result,
}
function Interface.draw(app)
	local ui = app.ui
	ui:reset()
	if app.backdrop then
		app.backdrop:update(app.mode, ui.compact)
	end
	local show = screens[app.mode] or Ledger[app.mode] or Devices[app.mode]
	show(ui, app)
	if app.mode ~= "play" then
		ui:select()
	end
	local sales = app.mode == "cash" or app.mode == "receipt"
	local video = app.mode == "video"
	local toast
	local w = if ui.w < 550 then 368 else 548
	if sales and not ui.compact then
		local size = if app.mode == "cash" then Register.cashSize else Register.slipSize
		w = math.min(442, (ui.w * 0.95 - size.X * math.min(ui.scale, (ui.h - 12) / size.Y)) / ui.scale - 8)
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
	toast.BackgroundColor3 = Print.rgb("black")
	Print.fade(toast, { { 0, 1 }, { 0.09, 0.08 }, { 0.5, 0 }, { 0.91, 0.08 }, { 1, 1 } })
	local inset = math.floor(w * 0.085)
	app.toast = toast
	app.speaker = label(toast, inset, 5, w - 2 * inset, 21, "", 15, "gold", bold, center)
	app.message =
		label(toast, inset, 23, w - 2 * inset, h - 28, "", 17, "white", Enum.Font.GothamMedium, center, true)
	Print.stroke(app.message, "black", 0.48, 1.2)
	toast.Visible = false
end
return Interface
