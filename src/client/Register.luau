-- Keep the tape and shopper visible. The glass, keys and carbon copy all read
-- a server snapshot. A tap alone must never mark an item as scanned.
local Store = require(game.ReplicatedStorage.Shared.Store)
local Visitors = require(game.ReplicatedStorage.Shared.Visitors)
local Print = require(script.Parent.Print)
local frame, label = Print.frame, Print.label
local bold, medium = Enum.Font.GothamBold, Enum.Font.GothamMedium
local right = Enum.TextXAlignment.Right
local K = Enum.KeyCode
local Register = { cashSize = Vector2.new(316, 336), slipSize = Vector2.new(288, 304) }

local function side(ui, size, color)
	if ui.compact then
		local f = ui:block(size.X, size.Y, color, 0.5, 1, 0.5, 0.98)
		local scaler = f:FindFirstChildOfClass("UIScale")
		scaler.Scale = math.min(scaler.Scale, 0.55 * ui.h / size.Y)
		return f
	end
	return ui:block(size.X, size.Y, color, 1, 0.5, 0.98, 0.5)
end

local function key(ui, f, x, y, width, title, ch, hotkey, style, fn)
	local btn = ui:button(f, x, y, width, 46, title, fn, style, hotkey)
	if Print.keycap(btn, 9, 10, ch, style ~= "text") then
		btn.Caption.Position = UDim2.fromOffset(41, 0)
		btn.Caption.Size = UDim2.fromOffset(width - 47, 46)
	end
	return btn
end

function Register.cash(ui, app)
	local c = app.customer
	local lane = "till" .. c.lane
	local f = Print.stroke(Print.corner(side(ui, Register.cashSize, "biscuit"), 9), "ink", 0.4, 2)
	Print.moon(f, 13, 9, 18, "wine", "biscuit")
	label(f, 38, 4, 108, 27, "КАССА 0" .. c.lane, 16, "ink", bold)
	label(f, 146, 4, 155, 27, Visitors[c.key].name, 16, "ink", medium, right)
	local glass = Print.corner(frame(f, 11, 36, 294, 151, "readout"), 5)
	Print.stroke(glass, "chassis", 0, 2)
	for i, item in c.items do
		local product = Store.products[item]
		local scanned = i <= c.scanned
		local selected = i == c.scanned + 1
		local tone = if scanned then "mint" elseif selected then "gold" else "faded"
		local y = 6 + (i - 1) * 24
		if selected then
			frame(glass, 5, y, 284, 24, "gold", 0.89)
			frame(glass, 5, y, 3, 24, "gold")
		end
		label(glass, 14, y, 24, 24, ("0%d"):format(i), 14, tone)
		label(glass, 46, y, 150, 24, product[1], 17, tone)
		label(glass, 196, y, 84, 24, if scanned then Store.money(product[3]) else "—", 17, tone, nil, right)
	end
	frame(glass, 13, 107, 268, 1, "line")
	label(glass, 13, 110, 139, 36, "ИТОГО", 17, "mint")
	label(glass, 152, 110, 129, 36, Store.money(c.total), 27, "mint", nil, right)
	local nextItem = c.items[c.scanned + 1]
	local prompt = if nextItem
		then "На ленте   " .. Store.products[nextItem][2]
		elseif c.tender == "card" then "Подаёт карту"
		else "Протягивает купюру"
	label(f, 14, 191, 222, 33, prompt, 16, "ink", medium)
	label(f, 238, 191, 64, 33, c.scanned .. " из " .. #c.items, 14, "pencil", nil, right)
	if nextItem then
		key(ui, f, 12, 226, 292, "Сканировать", "E", K.E, "paper", function()
			app:send("scan", lane, c.id)
		end)
	else
		key(ui, f, 12, 226, 145, "Наличные", "1", K.One, "dark", function()
			app:send("cash", lane, c.id)
		end)
		key(ui, f, 163, 226, 141, "Карта", "2", K.Two, "dark", function()
			app:send("card", lane, c.id)
		end)
	end
	key(ui, f, 12, 279, 292, "Оставить кассу", "Q", K.Q, "text", function()
		app:send("cancel")
	end)
end

function Register.receipt(ui, app)
	local r = app.slip
	local f = side(ui, Register.slipSize, "paper")
	Print.brand(f, 17, 14, "ink", "paper")
	label(f, 169, 12, 101, 25, "№ " .. ("%04d"):format(r.number), 17, "ink", nil, right)
	label(f, 18, 40, 153, 21, "BIRCH FALLS   17", 14, "pencil")
	label(f, 175, 40, 95, 21, Store.time(app.state, r.at), 15, "ink", nil, right)
	for _, y in { 66, 169 } do
		frame(f, 18, y, 252, 1, "pencil")
	end
	for i, k in r.items do
		local p = Store.products[k]
		local y = 70 + (i - 1) * 24
		label(f, 18, y, 162, 24, p[1], 16, "ink")
		label(f, 181, y, 89, 24, Store.money(p[3]), 16, "ink", nil, right)
	end
	label(f, 18, 174, 150, 30, "ОПЛАЧЕНО", 17, "ink", bold)
	label(f, 172, 174, 98, 30, Store.money(r.total), 20, "ink", nil, right)
	-- Thermal bars vary with the ticket number, independent of the game RNG.
	local x = 18
	while x < 268 do
		local width = 1 + (x * 7 + r.number) % 3
		frame(f, x, 212, width, 19, "ink")
		x += width + 1 + (x + r.number) % 4
	end
	key(ui, f, 18, 243, 252, "Убрать чек", "E", K.E, "paper", function()
		app:go("play")
	end)
	ui:reveal(f)
end
return Register
