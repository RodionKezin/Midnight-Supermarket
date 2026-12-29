local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Route = require(RS.Shared:WaitForChild("Route"))
local remote = RS:WaitForChild("NightShift")
local Scene = require(script:WaitForChild("Scene"))
local gui = Instance.new("ScreenGui")
gui.Name = "NightUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local rgb = Color3.fromHex
local ink, panel, mint, white, gray, amber = "091320", "122636", "60F6C6", "F0FAF7", "AEC3CC", "FFC36A"
local mode, state, box, radio, team
local reduced = false

local function frame(parent, x, y, w, h, color)
	local f = Instance.new("Frame")
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = rgb(color)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = f
	f.Parent = parent
	return f
end
local function text(parent, x, y, w, h, size, color, value)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, h)
	l.Font = Enum.Font.GothamMedium
	l.TextSize = size
	l.TextColor3 = rgb(color)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = value or ""
	l.Parent = parent
	return l
end
local function button(parent, x, y, w, h, title, cb, secondary)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(w, h)
	b.Position = UDim2.fromOffset(x, y)
	b.BackgroundColor3 = rgb(if secondary then panel else mint)
	b.TextColor3 = rgb(if secondary then white else ink)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 17
	b.Text = title
	b.Activated:Connect(cb)
	Instance.new("UICorner", b)
	b.Parent = parent
	return b
end
local function center(w, h)
	local f = frame(gui, 0, 0, w, h, ink)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Visible = false
	local stroke = Instance.new("UIStroke")
	stroke.Color = rgb("345261")
	stroke.Parent = f
	Instance.new("UIScale", f)
	return f
end
local function title(parent, value)
	local l = text(parent, 26, 45, 476, 54, 35, white, value)
	l.Font = Enum.Font.GothamBlack
	return l
end
local function join()
	remote:FireServer("join")
end

local menu = center(510, 394)
local status = text(menu, 28, 18, 460, 24, 15, mint)
title(menu, "MIDNIGHT")
text(menu, 28, 94, 450, 32, 21, amber, "S U P E R M A R K E T    /    24")
local intro = text(
	menu,
	28,
	139,
	460,
	96,
	17,
	white,
	"Пять минут до рассвета. Обслужите 3 покупателей,\nраспознайте 2 аномалии и наберите 100 очков.\n\nИщите странности и сообщайте по рации [R].\nБерите коробки на складе за торговыми рядами."
)
intro.TextWrapped = true
local toggle
toggle = button(menu, 26, 253, 458, 47, "Уменьшить мерцание  ·  нет", function()
	reduced = not reduced
	toggle.Text = "Уменьшить мерцание  ·  " .. (if reduced then "да" else "нет")
end, true)
local start = button(menu, 26, 314, 458, 55, "НАЧАТЬ СМЕНУ", join)

local results = center(510, 386)
text(results, 28, 18, 450, 25, 15, mint, "06:00    /    ИТОГИ КОМАНДЫ")
local verdict = title(results, "")
local stats = text(results, 28, 108, 455, 177, 19, white)
stats.LineHeight = 1.27
button(results, 26, 302, 458, 56, "НОВАЯ СМЕНА", join)

local hud = frame(gui, 12, 12, 343, 226, ink)
hud.BackgroundTransparency = 0.12
hud.Visible = false
local hs = Instance.new("UIScale", hud)
local timer = text(hud, 16, 8, 130, 35, 26, mint)
timer.Font = Enum.Font.GothamBold
local points = text(hud, 139, 10, 191, 32, 16, white)
points.TextXAlignment = Enum.TextXAlignment.Right
local goal = text(hud, 16, 46, 315, 24, 14, gray)
local checkout = text(hud, 16, 78, 314, 24, 16, amber)
local supply = text(hud, 16, 105, 314, 24, 15, white)
local job = text(hud, 16, 132, 314, 24, 15, white)
local cargo = text(hud, 16, 158, 314, 21, 14, gray)
local signal = text(hud, 16, 188, 314, 24, 14, mint)
local selector = center(510, 365)
text(selector, 24, 15, 456, 32, 19, mint, "РАЦИЯ   /   Что вы заметили?")
text(
	selector,
	24,
	48,
	460,
	24,
	15,
	gray,
	"Верно +15     Ложная тревога −6     Пауза 8 с"
)
for i, name in Config.events do
	button(selector, 22 + (i - 1) % 2 * 237, 82 + math.floor((i - 1) / 2) * 54, 228, 46, name, function()
		selector.Visible = false
		remote:FireServer("report", i)
	end, true)
end
button(selector, 22, 303, 465, 44, "ЗАКРЫТЬ", function()
	selector.Visible = false
end)
local function useRadio()
	if mode == "play" and workspace:GetServerTimeNow() >= radio then
		selector.Visible = not selector.Visible
	end
end
local call = button(gui, 0, 0, 155, 49, "РАЦИЯ  [R]", useRadio)
call.AnchorPoint = Vector2.new(1, 0)
call.Position = UDim2.new(1, -12, 0, 12)
call.Visible = false
local cs = Instance.new("UIScale", call)
Input.InputBegan:Connect(function(key, handled)
	if not handled and key.KeyCode == Enum.KeyCode.R then
		useRadio()
	end
end)

local toast = frame(gui, 0, 0, 420, 48, panel)
toast.AnchorPoint = Vector2.new(0.5, 1)
toast.Position = UDim2.new(0.5, 0, 1, -24)
toast.Visible = false
local ts = Instance.new("UIScale", toast)
local message = text(toast, 8, 0, 404, 48, 16, mint)
message.TextXAlignment = Enum.TextXAlignment.Center
local hideAt = 0
local function notify(value)
	hideAt = os.clock() + 3
	message.Text = value
	toast.Visible = true
end
local function layout()
	local size = gui.AbsoluteSize
	local scale = math.min(1, (size.X - 20) / 510, (size.Y - 20) / 394)
	for _, f in { menu, results, selector } do
		f.UIScale.Scale = scale
	end
	hs.Scale = math.min(1, (size.X - 42) / 498, size.Y / 550)
	cs.Scale = math.min(1, (size.X - 42) / 498)
	ts.Scale = math.min(1, (size.X - 16) / 420)
end
layout()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

local function updateHud(now)
	local s = state
	local seconds = math.max(0, math.ceil(s.finish - now))
	timer.Text = string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
	points.Text = string.format("%d / 100 оч.   •   %d/4", s.score, team)
	goal.Text = string.format("Покупки  %d / 3      Аномалии  %d / 2", s.served, s.found)
	local lines = {}
	for i, c in s.customers do
		if c and not c.left and now >= c.start + Route.ready then
			local detail = if c.hasItem
				then math.max(0, math.ceil(c.start + Route.ready + Route.patience - now)) .. " с"
				else Config.shelves[c.shelf]
			table.insert(lines, "№" .. i .. "  " .. detail)
		end
	end
	checkout.Text = if #lines > 0
		then "Касса  " .. table.concat(lines, "    ")
		else "Кассы свободны"
	local low = {}
	for i, n in s.stock do
		if n < 2 then
			table.insert(low, "0" .. i .. (if n == 0 then "!" else ""))
		end
	end
	supply.Text = if #low == 0
		then "Полки заполнены"
		else "Пополнить  " .. table.concat(low, "   ")
	job.Text = if s.job then Config.jobs[s.job] else "Ждите поручения"
	cargo.Text = if box
		then "В руках коробка  →  торец ряда"
		else "Коробки на складе  •  ! пустая полка"
	signal.Text = if s.event
		then "●   Помехи в эфире · осмотрите зал"
		else "○   Эфир чист"
	call.Text = if now < radio then "ПАУЗА  " .. math.ceil(radio - now) else "РАЦИЯ  [R]"
end

remote.OnClientEvent:Connect(function(kind, data, a, b, c)
	if kind == "toast" then
		notify(data)
		return
	end
	if mode == "play" and kind == "play" and state.event and not data.event then
		selector.Visible = false
		if data.missed > state.missed then
			notify("Сигнал потерян   −5")
		end
	end
	local changed = mode ~= kind
	mode = kind
	menu.Visible = kind == "menu"
	results.Visible = kind == "result"
	hud.Visible = kind == "play"
	call.Visible = hud.Visible
	if changed then
		selector.Visible = false
		local camera = workspace.CurrentCamera
		camera.CameraType = if hud.Visible then Enum.CameraType.Custom else Enum.CameraType.Scriptable
		if hud.Visible then
			camera.CFrame = CFrame.lookAt(Vector3.new(0, 8, 34), Vector3.new(0, 4, 10))
		end
	end
	state = if hud.Visible then data else nil
	Scene.sync(state, a)
	if kind == "menu" then
		status.Text = if b
			then "СМЕНА ИДЁТ    /    " .. data .. " ИЗ 4"
			else "НОЧНАЯ СМЕНА    /    1–4 ИГРОКА"
		start.Text = if b then "ПРИСОЕДИНИТЬСЯ" else "НАЧАТЬ СМЕНУ"
	elseif kind == "play" then
		box, radio, team = a, b, c
		updateHud(workspace:GetServerTimeNow())
		if changed then
			notify("Кассы у входа · склад за рядами")
		end
	elseif kind == "result" then
		verdict.Text = if data.won then "СМЕНА СДАНА" else "СМЕНА ПРОВАЛЕНА"
		stats.Text = string.format(
			"Очки команды     %d / 100\nПокупки     %d / 3      Ушло без покупки     %d\nАномалии     %d / 2      Пропущено     %d\nЛожные вызовы     %d\nПополнений     %d      Поручений     %d",
			data.score,
			data.served,
			data.lost,
			data.found,
			data.missed,
			data.falseCalls,
			data.restocked,
			data.jobs
		)
	end
end)

local last = 0
RunService.RenderStepped:Connect(function()
	local now = workspace:GetServerTimeNow()
	if mode == "menu" or mode == "result" then
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame =
			CFrame.lookAt(Vector3.new(-27 + math.sin(now * 0.1) * 6, 7, 76), Vector3.new(0, 7, 35))
	end
	if now - last >= 1 / 30 then
		Scene.step(now, reduced)
		last = now
	end
	if toast.Visible and os.clock() >= hideAt then
		toast.Visible = false
	end
end)
remote:FireServer("sync")
