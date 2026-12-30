local Shared = game.ReplicatedStorage.Shared
local Store = require(Shared.Store)
local Story = require(Shared.Story)
local Print = require(script.Parent.Print)
local label, frame = Print.label, Print.frame
local K = Enum.KeyCode
local numberKeys = { K.One, K.Two, K.Three, K.Four, K.Five, K.Six }
local center = Enum.TextXAlignment.Center
local bold = Enum.Font.GothamBold
local Devices = {}

local left, right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local function screen(ui, app, title, h, hint, paper)
	local f = ui:block(409, h, if paper then "paper" else "chassis")
	if paper then
		frame(f, 0, 0, 409, 6, "wine")
		Print.moon(f, 17, 22, 22, "wine", "paper")
	else
		Print.stroke(Print.corner(f, 8), "black", 0.3, 2)
		for _, x in { 20, 380 } do
			local screw = Print.corner(frame(f, x, 27, 10, 10, "line"), 6)
			frame(screw, 1, 4, 8, 2, "ink").Rotation = 35
		end
	end
	label(
		f,
		51,
		14,
		307,
		36,
		title,
		22,
		if paper then "ink" else "white",
		bold,
		if paper then left else center
	)
	app.advice = label(
		f,
		17,
		50,
		375,
		44,
		hint,
		16,
		if paper then "pencil" else "gold",
		Enum.Font.GothamMedium,
		if paper then left else center,
		true
	)
	app.defaultAdvice = hint
	local back = ui:button(f, 17, h - 59, 375, 46, "Отойти", function()
		app:go("play")
	end, if paper then "text" else "dark", K.Q)
	Print.keycap(back, 10, 10, "Q", not paper)
	if ui.entering then
		ui:reveal(f)
	end
	return f
end

function Devices.stock(ui, app)
	local s = app.state
	local first
	local f = screen(
		ui,
		app,
		"Выдача со склада",
		450,
		"Выберите отдел. Отнесите коробку к полке с такой же вывеской.",
		true
	)
	frame(f, 17, 98, 375, 1, "ink")
	for i, dept in Store.departments do
		local n = s.stock[i]
		local y = 100 + (i - 1) * 48
		local reserved = s.reserved[i]
		local available = n < 3 and not reserved
		local row
		if available then
			row = ui:button(f, 17, y, 375, 47, dept.name, function()
				app:send("take", "stock", tostring(i))
			end, "text", numberKeys[i])
			first = first or row
			local cap = row.Caption
			local x = if Print.keycap(row, 1, 11, tostring(i), false) then 39 else 1
			cap.Position = UDim2.fromOffset(x, 0)
			cap.Size = UDim2.fromOffset(193 - x, 47)
			cap.TextXAlignment = left
		else
			row = frame(f, 17, y, 375, 47, "paper")
			label(row, 1, 0, 192, 47, dept.name, 17, "pencil", Enum.Font.GothamMedium)
		end
		local tone = if not available then "pencil" elseif n == 0 then "wine" else "bottle"
		local status = if reserved
			then "У коллеги"
			elseif n == 3 then "Полная"
			elseif n == 0 then "Пусто"
			else n .. " из 3"
		label(row, 195, 0, 112, 47, status, 16, tone, bold, right)
		for k = 1, 3 do
			frame(row, 307 + k * 18, 17, 13, 13, if k <= n then tone else "rule")
		end
		frame(f, 17, y + 47, 375, 1, if i == 6 then "ink" else "rule")
	end
	ui.first = first or ui.first
end

function Devices.breaker(ui, app)
	local power = app.state.power
	local seq = {}
	for _, i in power.order do
		table.insert(seq, Story.circuits[i])
	end
	local f = screen(
		ui,
		app,
		"Резервное питание",
		311,
		"Поднимите рычаги по порядку."
	)
	local plate = frame(f, 17, 95, 375, 36, "biscuit")
	label(plate, 8, 0, 359, 36, table.concat(seq, "   →   "), 19, "ink", bold, center)
	for i, name in Story.circuits do
		local x = 17 + (i - 1) * 127
		local on = table.find(power.order, i) < power.step
		local box
		if on then
			box = frame(f, x, 144, 121, 93, "bottle")
			label(box, 4, 5, 113, 26, name, 16, "mint", bold, center)
		else
			box = ui:button(f, x, 144, 121, 93, name, function()
				app:send("switch", "breaker", tostring(i))
			end, "dark", numberKeys[i])
			box.Caption.Position = UDim2.fromOffset(4, 5)
			box.Caption.Size = UDim2.fromOffset(113, 26)
		end
		frame(box, 47, 35, 27, 49, "black")
		local grip = frame(box, 37, if on then 37 else 60, 47, 22, if on then "mint" else "gold")
		for j = 0, 2 do
			frame(grip, 9, 6 + j * 4, 29, 2, "ink", 0.48)
		end
	end
end

function Devices.chiller(ui, app)
	local f = screen(
		ui,
		app,
		"Термостат",
		268,
		"Выставьте 38 °F. Одно нажатие меняет температуру на градус."
	)
	local display = Print.stroke(frame(f, 108, 105, 193, 80, "readout"), "black", 0.1, 2)
	label(display, 0, 0, 193, 80, app.state.temp .. " °F", 43, "mint", nil, center)
	ui:button(f, 17, 105, 79, 80, "−", function()
		app:send("adjust", "chiller", "down")
	end, "letter", K.Left)
	ui:button(f, 313, 105, 79, 80, "+", function()
		app:send("adjust", "chiller", "up")
	end, "letter", K.Right)
end
function Devices.dock(ui, app)
	local f = screen(
		ui,
		app,
		"Приёмка",
		260,
		"В накладной указан номер BF–"
			.. app.state.bill
			.. ". Выберите партию и отнесите её в STOCK.",
		true
	)
	for i, id in { "071", "017", "107" } do
		local key = ui:button(f, 17 + (i - 1) * 127, 114, 121, 63, id, function()
			app:send("manifest", "dock", id)
		end, "letter", numberKeys[i])
		key.Caption.Font = Enum.Font.RobotoMono
		key.Caption:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 23
	end
	frame(f, 17, 192, 375, 1, "ink")
end
function Devices.video(ui, app)
	local s = app.state
	local channel = app.me.feed
	local old = channel == 4 and s.trace and not s.erased
	local top = ui:block(306, 59, "night", 0, 0, 0.02, 0.024, 0.22)
	Print.fade(top, { { 0, 0 }, { 0.66, 0.12 }, { 1, 1 } })
	Print.corner(frame(top, 12, 11, 9, 9, if s.power then "line" elseif old then "red" else "mint"), 5)
	label(top, 31, 3, 263, 26, Store.cameras[channel].title, 19, "white", bold)
	app.stamp = label(top, 11, 28, 286, 24, "", 17, if old then "gold" else "white")
	local bar = ui:block(392, 108, "black", 0.5, 1, 0.5, 0.97, 0.1)
	for i = 1, 4 do
		if i == channel then
			frame(bar, 5 + (i - 1) * 96, 5, 94, 45, "readout")
			frame(bar, 5 + (i - 1) * 96, 47, 94, 3, "mint")
			label(bar, 5 + (i - 1) * 96, 5, 94, 45, "CH 0" .. i, 18, "mint", nil, center)
		else
			ui:button(bar, 5 + (i - 1) * 96, 5, 94, 45, "CH 0" .. i, function()
				app:send("watch", "cctv", tostring(i))
			end, "quiet", numberKeys[i])
		end
	end
	if s.power then
		label(bar, 5, 56, 232, 47, "НЕТ СИГНАЛА", 19, "gold", bold, center)
	else
		ui:button(bar, 5, 56, 232, 47, "●   Записать кадр", function()
			app:send("record", "cctv")
		end, "paper", K.E)
	end
	ui:button(bar, 242, 56, 145, 47, "Отойти", function()
		app:send("cancel")
	end, nil, K.Q)
end
return Devices
