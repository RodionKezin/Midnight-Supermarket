local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "Night17"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local boot = Instance.new("TextLabel")
boot.Size = UDim2.fromScale(1, 1)
boot.BackgroundColor3 = Color3.fromHex("10191B")
boot.TextColor3 = Color3.fromHex("E4D7AE")
boot.Font = Enum.Font.Code
boot.TextSize = 20
boot.Text = "MIDNIGHT   /   ИНИЦИАЛИЗАЦИЯ КАССЫ…"
boot.Parent = gui
local remote = RS:WaitForChild("NightShift")
local Shared = RS:WaitForChild("Shared")
for _, key in
	{ "Store", "Focus", "Paths", "Visitors", "Build", "Packaging", "Story", "Assignments", "Vehicle" }
do
	Shared:WaitForChild(key)
end
local Store = require(Shared.Store)
local Focus = require(Shared.Focus)
local A = require(Shared.Assignments)
local Camera = require(script:WaitForChild("Camera"))
local Print = require(script:WaitForChild("Print"))
local Interface = require(script:WaitForChild("Interface"))
local Environment = require(script:WaitForChild("Environment"))
local Sound = require(script:WaitForChild("Sound"))
local Scene = require(script:WaitForChild("Scene"))
local map = workspace:WaitForChild("BirchFalls")
while #map:GetDescendants() < (map:GetAttribute("Stations") or math.huge) do
	task.wait(0.12)
end

local app = {
	mode = "boot",
	epoch = 0,
	count = 0,
	options = {
		motion = not GuiService.ReducedMotionEnabled,
		effects = true,
		sensitivity = 1,
		low = false,
		fov = 75,
		ambience = 7,
		foley = 8,
		radio = 8,
		captions = true,
	},
	stamps = {},
	marks = 0,
	mail = {},
	nextLine = 0,
}
app.ui = Print.new(app, gui)
local camera = Camera.new(app)
local scene = Scene.new(app, map)
local environment = Environment.new(app, map, scene.fx)
local sound = Sound.new(app, map)
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Include
sight.FilterDescendantsInstances = { map }
sight.RespectCanCollide = true

function app:send(verb, id, arg)
	remote:FireServer(verb, id or "", arg or "", self.epoch)
end
function app:draw()
	Interface.draw(self)
end
function app:go(mode)
	self.mode = mode
	if Input.TouchEnabled then
		GuiService.TouchControlsEnabled = mode == "play"
	end
	self.target = nil
	self:draw()
end

local function selectTarget(now)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local origin = head.Position
	local view = workspace.CurrentCamera.CFrame
	local best, bestLabel, bestScore = nil, nil, -2
	local function check(id, p)
		if not Focus.inRange(origin, p) then
			return
		end
		local label = Focus.label(app.state, app.me, id, p)
		if not label then
			return
		end
		local point = Vector3.new(p.x, p.y, p.z)
		local delta = point - view.Position
		local alignment = if delta.Magnitude < 0.05 then 1 else delta.Unit:Dot(view.LookVector)
		local score = alignment - delta.Magnitude * 0.027
		if
			alignment > 0.73
			and score > bestScore
			and not workspace:Raycast(origin, point - origin, sight)
		then
			best, bestLabel, bestScore = id, label, score
		end
	end
	for id, p in Store.sites do
		check(id, p)
	end
	for _, c in app.state.customers do
		check(c.id, Focus.point(app.state, c.id, now))
	end
	return best, bestLabel
end

function app:use()
	if self.mode ~= "play" then
		return
	end
	local id = selectTarget(workspace:GetServerTimeNow())
	if id and self.target == id then
		self:send("use", id)
	end
end

local function guide(s, w)
	if s.phase == "intro" then
		if Input.TouchEnabled then
			return "Поверните камеру пальцем и отметьтесь у часов."
		end
		return "Посмотрите на часы и отметьте приход."
	end
	if w.carry then
		return A.carry(w)
	end
	if s.phase == "closing" then
		if w.vote then
			return "Голос принят. Изменить можно по рации."
		end
		return "Рация  /  Выберите, как закончить смену."
	end
	if s.power then
		return "Резервное питание · щит в POWER"
	end
	for _, c in s.customers do
		if c.mode == "till" and not c.owner then
			return "Касса 0" .. c.lane .. " · встаньте со стороны окна"
		end
	end
	local e = s.incident
	if e and e.examined then
		return "Рация · передать или сохранить запись?"
	end
	if s.carbon and not s.clues.stub then
		return "Второй чек · справа на кассе 01"
	end
	if s.trace and not s.clues.footage then
		return "Камера 04 · найдите CCTV за залом"
	end
	if s.clues.footage and not s.beacon then
		return "Зажгите номер 17 справа от входа."
	end
	for _, c in s.customers do
		if c.mode == "empty" then
			return "В STOCK нужна коробка · " .. Store.departments[c.dept].name
		end
		if c.mode == "ask" then
			return "Помогите Эду · " .. Store.departments[c.dept].name
		end
	end
	if s.jobs[1] then
		return A.notes[s.jobs[1]]
	end
	if not s.carbon then
		return "Из STAFF направо к SALES FLOOR. Кассы у витрины."
	end
	if not s.clues.archive and s.saved > 0 then
		return "Загляните в папку в OFFICE."
	end
	return "Рация · журнал, поручения и план магазина"
end

local function notify(now)
	local normal = app.mode == "play"
		or app.mode == "video"
		or app.mode == "cash"
		or app.mode == "receipt"
		or app.mode == "brief"
		or app.mode == "title"
	if app.advice and now >= (app.resetAdvice or 0) then
		app.advice.Text = app.defaultAdvice
	end
	if not normal then
		return
	end
	if app.nextLine <= now then
		app.current = table.remove(app.mail, 1)
		if app.current then
			app.nextLine = now + math.clamp(utf8.len(app.current.text) * 0.06, 2.5, 6)
			app.ui:reveal(app.toast)
		end
	end
	app.toast.Visible = app.current ~= nil
	if app.current then
		app.message.Text = app.current.text
		app.speaker.Text = app.current.by or "СМЕНА   /   17"
	elseif app.effect and app.options.captions and app.mode == "play" and app.effect.untilTime > now then
		app.toast.Visible = true
		app.message.Text = app.effect.text
		app.speaker.Text = "ЗВУК"
	end
end
function app:menu()
	self.dismissed = self.epoch
	self.me, self.state, self.customer, self.report = nil, nil, nil, nil
	table.clear(self.mail)
	self.current = nil
	scene:sync(nil)
	self:go("title")
end
function app:line(data)
	sound:line(data)
	if data.panel then
		if not self.state or self.mode == "result" or self.mode == "departure" then
			return
		end
		if data.panel == "video" and not self.me.feed then
			return
		end
		self.document, self.fromIndex = data.key, false
		self:go(data.panel)
		return
	end
	if not data.text then
		return
	end
	if self.advice and not data.tone then
		self.advice.Text = data.text
		self.resetAdvice = workspace:GetServerTimeNow() + 2.5
		return
	end
	if #self.mail >= 4 then
		table.remove(self.mail, 1)
	end
	if not data.tone or data.tone == "talk" or data.tone == "tape" then
		self.nextLine = 0
		table.insert(self.mail, 1, data)
	else
		table.insert(self.mail, data)
	end
end

-- Only redraw an open panel when its contents actually change. In particular,
-- a customer moving to the next waypoint must not steal gamepad selection.
local function updatePanel(mode, s, w, prev, old)
	if mode == "stock" or mode == "dock" then
		if w.carry or (mode == "dock" and (s.freight or not A.isOpen(s, "truck"))) then
			app:go("play")
		elseif mode == "stock" then
			for i, n in s.stock do
				if prev.stock[i] ~= n or prev.reserved[i] ~= s.reserved[i] then
					app:draw()
					break
				end
			end
		end
	elseif mode == "breaker" then
		if not s.power then
			app:go("play")
		elseif not prev.power or s.power.step ~= prev.power.step then
			app:draw()
		end
	elseif mode == "chiller" then
		if not A.isOpen(s, "frost") then
			app:go("play")
		elseif s.temp ~= prev.temp then
			app:draw()
		end
	elseif mode == "radio" and old.carry and not w.carry then
		app:go("play")
	elseif mode == "radio" or mode == "index" or mode == "vote" or mode == "note" then
		local e, prior = s.incident, prev.incident
		local changed = (e and e.examined) ~= (prior and prior.examined)
		if
			changed
			or s.team ~= prev.team
			or s.phase ~= prev.phase
			or s.saved ~= prev.saved
			or s.reported ~= prev.reported
			or s.work ~= prev.work
			or #s.jobs ~= #prev.jobs
			or s.beacon ~= prev.beacon
			or (not s.power) ~= not prev.power
			or s.votes.ride ~= prev.votes.ride
			or s.votes.copy ~= prev.votes.copy
			or s.votes.seal ~= prev.votes.seal
		then
			app:draw()
			return
		end
		for k in s.clues do
			if not prev.clues[k] then
				app:draw()
				return
			end
		end
		if mode == "radio" then
			for i, n in s.stock do
				if n ~= prev.stock[i] then
					app:draw()
					return
				end
			end
		end
	end
end
local function receiveState(s, w)
	if s.phase == "result" and app.dismissed == app.epoch then
		return
	end
	local old, previous, prev = app.me, app.state, app.customer
	app.state, app.me = s, w
	sound:sync(previous, s, old, w)
	scene:sync(s)
	if s.phase == "result" then
		app.report, app.count = s, 0
		if not app.stamps[s.outcome] then
			app.stamps[s.outcome] = true
			app.marks += 1
		end
		app:go("result")
	elseif s.phase == "departure" then
		table.clear(app.mail)
		app.current = nil
		if app.mode ~= "departure" then
			app:go("departure")
		end
	elseif w.till then
		for _, c in s.customers do
			if c.id == w.till then
				app.customer, app.lane = c, c.lane
				if not prev or app.mode ~= "cash" or c.scanned ~= prev.scanned then
					app:go("cash")
				end
				break
			end
		end
	elseif old and old.till then
		local receipt = s.receipts[app.lane]
		if receipt and prev and receipt.number == prev.number and receipt.cashier == w.id then
			app.slip = receipt
			app:go("receipt")
		else
			app:go("play")
		end
	elseif w.feed then
		if
			app.mode ~= "video"
			or not old
			or old.feed ~= w.feed
			or (not s.power) ~= not previous.power
			or s.trace ~= previous.trace
		then
			app:go("video")
		end
	elseif not old or old.feed or app.mode == "result" then
		app:go("play")
	else
		updatePanel(app.mode, s, w, previous, old)
	end
end

remote.OnClientEvent:Connect(function(kind, epoch, data, w)
	if epoch < app.epoch then
		return
	end
	if epoch ~= app.epoch then
		table.clear(app.mail)
		app.epoch, app.me, app.current, app.nextLine = epoch, nil, nil, 0
		app.customer = nil
		camera.yaw, camera.pitch = 0, 0
	end
	if kind == "line" then
		app:line(data)
	elseif kind == "lobby" then
		if app.mode == "boot" or app.count ~= data or app.state then
			app.count = data
			app.state, app.me = nil, nil
			scene:sync(nil)
			if
				app.mode == "settings"
				or app.mode == "sound"
				or app.mode == "brief"
				or app.mode == "result"
			then
				app:draw()
			else
				app:go("title")
			end
		end
	elseif kind == "state" then
		receiveState(data, w)
	end
end)

Input.InputBegan:Connect(function(input, used)
	if used or app.mode == "boot" or GuiService.MenuIsOpen or Input:GetFocusedTextBox() then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.ButtonL1 then
		key = Enum.KeyCode.R
	end
	if key == Enum.KeyCode.ButtonX then
		key = Enum.KeyCode.E
	end
	if key == Enum.KeyCode.ButtonB then
		key = Enum.KeyCode.Q
	end
	if key == Enum.KeyCode.ButtonY then
		key = Enum.KeyCode.M
	end
	local callback = app.ui.keys[key]
	if callback then
		callback()
	elseif
		input.UserInputType == Enum.UserInputType.Gamepad1
		and not GuiService.SelectedObject
		and app.mode ~= "play"
	then
		app.ui:select()
	end
end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if app.mode ~= "boot" then
		app:draw()
	end
end)
local nextUpdate = 0
Run:BindToRenderStep("Night17.Camera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local now = workspace:GetServerTimeNow()
	camera:step(dt)
	scene:step(now, dt)
	environment:step(now, dt)
	sound:step(now, dt)
	if now < nextUpdate then
		return
	end
	nextUpdate = now + 0.08
	if app.mode == "boot" then
		return
	end
	notify(now)
	if app.deadline then
		local s = app.state
		local left = math.max(0, math.ceil(math.min(s.deciding or math.huge, s.finish - 14) - now))
		app.deadline.Text = (
			if s.deciding
				then "Все ответили. Решение через "
				else "Осталось до отправки   "
		)
			.. left
			.. " с"
	elseif app.stamp then
		local old = app.me.feed == 4 and app.state.trace
		app.stamp.Text = if old
			then "06 NOV 1989   /   00:17"
			else "06 NOV 1999   /   " .. Store.time(app.state, now)
	end
	if app.mode == "play" then
		local id, label = selectTarget(now)
		app.target = id
		app.chip.Visible = id ~= nil
		if label then
			app.actionButton.Caption.Text = Print.hint(label, "E")
		end
		app.clock.Text = Store.time(app.state, now) .. "     /     ДЕЖУРЯТ  " .. app.state.team
		app.goal.Text = guide(app.state, app.me)
		app.progress.Size =
			UDim2.fromOffset(math.clamp((now - app.state.start) / Store.duration, 0, 1) * 303, 2)
		local cam = workspace.CurrentCamera
		local center = cam:WorldToScreenPoint(cam.CFrame.Position + cam.CFrame.LookVector * 10)
		app.reticle.Position = UDim2.fromOffset(center.X, center.Y)
	end
end)
app:send("sync")
