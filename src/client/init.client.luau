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
boot.TextWrapped = true
boot.Text = "MIDNIGHT SUPERMARKET\n\nОткрываем магазин…"
boot.Parent = gui
local Loading = require(script:WaitForChild("Loading"))
local function child(parent, key)
	return Loading.child(parent, key, boot)
end
local remote = child(RS, "NightShift")
local Shared = child(RS, "Shared")
for _, key in
	{ "Store", "Focus", "Paths", "Visitors", "Build", "Packaging", "Story", "Assignments", "Vehicle" }
do
	child(Shared, key)
end
for _, key in
	{
		"Backdrop",
		"Camera",
		"Devices",
		"Environment",
		"Figure",
		"Finale",
		"Hud",
		"Interface",
		"Ledger",
		"Loads",
		"Print",
		"Props",
		"Register",
		"Scene",
		"Settings",
		"Sound",
		"Weather",
	}
do
	child(script, key)
end
for _, key in { "PCM", "Monitor", "Mixer", "Assets", "House", "Output", "Score" } do
	child(script.Sound, key)
end
local Store = require(Shared.Store)
local Focus = require(Shared.Focus)
local A = require(Shared.Assignments)
local Camera = require(script.Camera)
local Print = require(script.Print)
local Interface = require(script.Interface)
local Environment = require(script.Environment)
local Sound = require(script.Sound)
local Hud = require(script.Hud)
local Scene = require(script.Scene)
local map = child(workspace, "BirchFalls")
while Loading.map(map, boot) == false do
	map = child(workspace, "BirchFalls")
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
		music = 6,
		basic = false,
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
app.backdrop = require(script.Backdrop).new(gui)
require(script.Settings).connect(app.ui)
local camera = Camera.new(app)
local scene = Scene.new(app, map)
local environment = Environment.new(app, map, scene.fx)
local sound = Sound.new(app, map)
app.sound = sound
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
	if mode == "plan" then
		self.planAt = workspace.CurrentCamera.CFrame.Position
	end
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
	if not data.tone or data.tone == "talk" or data.tone == "tape" or data.tone == "reject" then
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
			or s.erased ~= previous.erased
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
	Hud.notify(app, now)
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
		local old = app.me.feed == 4 and app.state.trace and not app.state.erased
		app.stamp.Text = if old then "06 NOV 1989   00:17" else "06 NOV 1999   " .. Store.time(app.state, now)
	end
	if app.mode == "play" then
		local id, label = selectTarget(now)
		app.target = id
		app.chip.Visible = id ~= nil
		if label then
			app.actionButton.Caption.Text = label
		end
		app.clock.Text, app.condition.Text = Hud.clock(app.state, now)
		app.goal.Text = Hud.guide(app.state, app.me)
		local cam = workspace.CurrentCamera
		local center = cam:WorldToScreenPoint(cam.CFrame.Position + cam.CFrame.LookVector * 10)
		app.reticle.Position = UDim2.fromOffset(center.X, center.Y)
	end
end)
app:send("sync")
