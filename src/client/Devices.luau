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

local function screen(ui, app, title, h, hint)
	local f = ui:block(387, h, "night")
	frame(f, 0, 0, 387, 7, "line")
	label(f, 17, 13, 354, 34, title, 21, "mint", bold)
	app.advice = label(f, 17, 51, 354, 43, hint, 16, "gold", Enum.Font.Gotham, nil, true)
	app.defaultAdvice = hint
	ui:button(f, 16, h - 61, 355, 46, "Отойти", function()
		app:go("play")
	end, nil, K.Q)
	return f
end

function Devices.stock(ui, app)
	local s = app.state
	local f = screen(
		ui,
		app,
		"STOCK   /   Отбор товара",
		374,
		"Заберите коробку и отнесите её на полку с этой же вывеской."
	)
	for i, dept in Store.departments do
		local n = s.stock[i]
		local x, y = 16 + ((i - 1) % 2) * 181, 108 + math.floor((i - 1) / 2) * 65
		local full = n >= 3
		if full or s.reserved[i] then
			frame(f, x, y, 174, 58, "ink")
			label(f, x + 3, y + 4, 168, 23, dept.name, 16, "faded", bold, center)
			label(
				f,
				x + 3,
				y + 27,
				168,
				23,
				if full then "Полная" else "У коллеги",
				15,
				"faded",
				nil,
				center
			)
		else
			ui:button(f, x, y, 174, 58, dept.name .. "   " .. n .. "/3", function()
				app:send("take", "stock", tostring(i))
			end, if n == 0 then "on" else nil, numberKeys[i])
		end
	end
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
		"POWER   /   Резерв",
		295,
		"Порядок пуска по табличке на дверце"
	)
	label(f, 15, 94, 355, 34, table.concat(seq, "   →   "), 19, "white", bold, center)
	for i, name in Story.circuits do
		local x = 16 + (i - 1) * 121
		if table.find(power.order, i) < power.step then
			frame(f, x, 143, 113, 76, "verdigris")
			label(f, x, 143, 113, 76, name .. "  •  ON", 16, "mint", bold, center)
		else
			ui:button(f, x, 143, 113, 76, name, function()
				app:send("switch", "breaker", tostring(i))
			end, nil, numberKeys[i])
		end
	end
end

function Devices.chiller(ui, app)
	local f = screen(
		ui,
		app,
		"ICE   /   Термостат",
		268,
		"Выставьте 38 °F. Шаг регулятора — один градус."
	)
	label(f, 102, 106, 183, 73, app.state.temp .. " °F", 43, "mint", nil, center)
	ui:button(f, 16, 112, 81, 64, "−", function()
		app:send("adjust", "chiller", "down")
	end, "on", K.Left)
	ui:button(f, 290, 112, 81, 64, "+", function()
		app:send("adjust", "chiller", "up")
	end, "on", K.Right)
end
function Devices.dock(ui, app)
	local f = screen(
		ui,
		app,
		"BAY   /   Приёмка",
		260,
		"В накладной   BF–"
			.. app.state.bill
			.. "  •  отметьте партию и занесите её в STOCK."
	)
	for i, id in { "071", "017", "107" } do
		ui:button(f, 16 + (i - 1) * 121, 114, 113, 63, id, function()
			app:send("manifest", "dock", id)
		end, nil, numberKeys[i])
	end
end
function Devices.video(ui, app)
	local s = app.state
	local channel = app.me.feed
	local old = channel == 4 and s.trace
	local top = ui:block(306, 59, "night", 0, 0, 0.02, 0.024, 0.22)
	label(top, 11, 3, 286, 26, Store.cameras[channel].title, 19, "mint", bold)
	app.stamp = label(top, 11, 28, 286, 24, "", 17, if old then "gold" else "white")
	local bar = ui:block(392, 108, "night", 0.5, 1, 0.5, 0.97, 0.1)
	for i = 1, 4 do
		if i == channel then
			frame(bar, 5 + (i - 1) * 96, 5, 94, 45, "verdigris")
			label(bar, 5 + (i - 1) * 96, 5, 94, 45, "CH 0" .. i, 18, "mint", nil, center)
		else
			ui:button(bar, 5 + (i - 1) * 96, 5, 94, 45, "CH 0" .. i, function()
				app:send("watch", "cctv", tostring(i))
			end, nil, numberKeys[i])
		end
	end
	if s.power then
		local lost = ui:block(268, 57, "night", 0.5, 0.5, 0.5, 0.45)
		label(lost, 6, 6, 256, 45, "НЕТ СИГНАЛА", 19, "gold", bold, center)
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
