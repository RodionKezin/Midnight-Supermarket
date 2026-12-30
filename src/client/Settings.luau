-- Two pages of the store handbook. The sliders update their own controls:
-- a drag must not rebuild the screen or take focus from the other controls.
local Input = game:GetService("UserInputService")
local Print = require(script.Parent.Print)
local label, frame = Print.label, Print.frame
local medium, bold, heavy = Enum.Font.GothamMedium, Enum.Font.GothamBold, Enum.Font.GothamBlack
local right, center = Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local mode = Enum.UserInputType
local Settings = {}

function Settings.connect(ui)
	Input.WindowFocusReleased:Connect(function()
		ui.drag = nil
	end)
	Input.InputChanged:Connect(function(input)
		local drag = ui.drag
		if drag and (input == drag.input or (drag.mouse and input.UserInputType == mode.MouseMovement)) then
			drag.update(input.Position.X)
		end
	end)
	Input.InputEnded:Connect(function(input)
		local drag = ui.drag
		if drag and (input == drag.input or (drag.mouse and input.UserInputType == mode.MouseButton1)) then
			ui.drag = nil
		end
	end)
end

local function page(ui, app, sound)
	local narrow = ui.w < 480
	local w, h = if narrow then 398 else 552, 450
	local m = if narrow then 15 else 26
	local f = ui:block(w, h, "paper")
	frame(f, 0, 0, w, 6, "wine")
	Print.brand(f, m, 20, "wine", "paper")
	label(
		f,
		m,
		43,
		if narrow then 185 else 255,
		45,
		"Настройки",
		if narrow then 26 else 32,
		"ink",
		heavy
	)
	local function tab(x, width, title, active, target)
		if active then
			label(f, x, 42, width, 47, title, 16, "wine", bold, center)
			frame(f, x, 88, width, 4, "wine")
		else
			ui:button(f, x, 42, width, 47, title, function()
				app:go(target)
			end, "text")
		end
	end
	local split = w - m - 78
	frame(f, m, 90, w - m * 2, 1, "rule")
	local tabWidth = if narrow then 89 else 145
	tab(
		split - tabWidth,
		tabWidth,
		if narrow then "Экран" else "Изображение",
		not sound,
		"settings"
	)
	tab(split, 78, "Звук", sound, "sound")
	local rowH = if sound then 48 else 56
	local function row(i)
		local y = 95 + (i - 1) * rowH
		if i > 1 then
			frame(f, m, y, w - 2 * m, 1, "rule", 0.48)
		end
		return y + math.floor((rowH - 46) / 2)
	end

	local function slider(i, title, key, increment, lo, hi, unit)
		local y = row(i)
		local first = if narrow then 135 else 206
		local last = w - m - 56 - (if narrow then 48 else 65)
		label(f, m, y, first - m, 46, title, 17, "ink", medium, nil, true)
		local value = label(f, last + 56, y, w - m - last - 56, 46, "", 17, "wine", bold, right)
		local track = frame(f, first + 56, y, last - first - 56, 46, "paper", 1)
		track.Name, track.Active = key, true
		local width = last - first - 56 - 18
		frame(track, 9, 22, width, 3, "rule")
		local fill = frame(track, 9, 22, width, 3, "wine")
		local thumb = Print.corner(frame(track, 0, 14, 18, 18, "wine"), 12)
		Print.corner(frame(thumb, 6, 6, 6, 6, "paper"), 3)
		local function set(n)
			local k = math.clamp(math.round((n - lo) / increment) * increment + lo, lo, hi)
			k = math.round(k * 10) / 10
			app.options[key] = k
			value.Text = if unit == "%"
				then k * 10 .. "%"
				elseif unit == "×" then ("%.1f×"):format(k)
				else k .. unit
			local dx = math.round(width * (k - lo) / (hi - lo))
			fill.Size = UDim2.fromOffset(dx, 3)
			thumb.Position = UDim2.fromOffset(dx, 14)
		end
		set(app.options[key])
		track.InputBegan:Connect(function(input)
			local mouse = input.UserInputType == mode.MouseButton1
			if not mouse and (input.UserInputType ~= mode.Touch or ui.drag) then
				return
			end
			local function update(px)
				local ratio = (px - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X)
				set(lo + (hi - lo) * math.clamp((ratio * (width + 18) - 9) / width, 0, 1))
			end
			ui.drag = { input = input, mouse = mouse, update = update }
			update(input.Position.X)
		end)
		for _, side in { -1, 1 } do
			ui:button(
				f,
				if side < 0 then first else last,
				y,
				56,
				46,
				if side < 0 then "−" else "+",
				function()
					set(app.options[key] + increment * side)
				end,
				"text"
			)
		end
	end

	local function toggle(i, title, key, yes, no)
		local y = row(i)
		local on = app.options[key]
		local button = ui:button(f, m, y, w - 2 * m, 46, title, function()
			app.options[key] = not app.options[key]
			app:draw()
		end, "text")
		local cap = button.Caption
		cap.Position = UDim2.fromOffset(0, 0)
		cap.Size = UDim2.fromOffset(w - 2 * m - 167, 46)
		cap.Font = medium
		cap.TextXAlignment = Enum.TextXAlignment.Left
		label(
			button,
			w - 2 * m - 160,
			0,
			99,
			46,
			if on then yes else no,
			15,
			if on then "bottle" else "pencil",
			bold,
			right
		)
		local switch =
			Print.corner(frame(button, w - 2 * m - 47, 11, 47, 24, if on then "verdigris" else "rule"), 12)
		Print.corner(frame(switch, if on then 26 else 3, 3, 18, 18, "white"), 9)
	end

	if sound then
		slider(1, "Музыка", "music", 1, 0, 10, "%")
		slider(2, "Окружение", "ambience", 1, 0, 10, "%")
		slider(3, "Действия", "foley", 1, 0, 10, "%")
		slider(4, "Рация", "radio", 1, 0, 10, "%")
		toggle(5, "Подписи звуков", "captions", "Вкл.", "Выкл.")
		local y = row(6)
		label(f, m, y, 120, 46, "Источник", 17, "ink", medium)
		local source = ui:button(
			f,
			m + 120,
			y,
			w - 2 * m - 120,
			46,
			if app.options.basic then "Встроенные звуки   ↔" else "Автовыбор",
			function()
				app.options.basic = not app.options.basic
				app:draw()
			end,
			"text"
		)
		source.Caption.TextXAlignment = right
		source.Caption.TextColor3 = Print.rgb("wine")
		if not app.options.basic then
			app.audioInfo = source.Caption
		end
	else
		slider(1, "Поле зрения", "fov", 5, 60, 90, "°")
		slider(
			2,
			if narrow then "Скорость\nобзора" else "Чувствительность",
			"sensitivity",
			0.2,
			0.4,
			2,
			"×"
		)
		toggle(3, "Покачивание камеры", "motion", "Вкл.", "Выкл.")
		toggle(4, "Пульсация света", "effects", "Вкл.", "Выкл.")
		toggle(5, "Экономная графика", "low", "Вкл.", "Выкл.")
	end
	frame(f, m, 385, w - 2 * m, 1, "ink")
	local close = ui:button(f, m, 393, 133, 47, if sound then "Назад" else "Готово", function()
		if sound then
			app:go("settings")
		else
			app:go(if app.state then "play" else "title")
		end
	end, "paper", Enum.KeyCode.Q)
	ui.first = close
	ui.keys[Enum.KeyCode.M] = function()
		app:go(if app.state then "play" else "title")
	end
	if sound then
		local test = ui:button(f, w - m - 211, 393, 211, 47, "Проверить звук", function()
			if app.options.foley == 0 then
				app.options.foley = 5
				app:draw()
			end
			app.sound:test()
		end, "text")
		test.Caption.TextXAlignment = right
		app.testLabel = test.Caption
	else
		local restore = ui:button(f, w - m - 198, 393, 198, 47, "По умолчанию", function()
			local o = app.options
			o.motion, o.effects, o.low = not game:GetService("GuiService").ReducedMotionEnabled, true, false
			o.fov, o.sensitivity = 75, 1
			app:draw()
		end, "text")
		restore.Caption.TextXAlignment = right
	end
	if ui.entering then
		ui:reveal(f)
	end
end

function Settings.settings(ui, app)
	page(ui, app, false)
end
function Settings.sound(ui, app)
	page(ui, app, true)
end
return Settings
