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
for _, key in { "Store", "Focus", "Paths", "Visitors", "Build", "Packaging" } do
	Shared:WaitForChild(key)
end
local Store = require(Shared.Store)
local Focus = require(Shared.Focus)
local Camera = require(script:WaitForChild("Camera"))
local Print = require(script:WaitForChild("Print"))
local Interface = require(script:WaitForChild("Interface"))
local Scene = require(script:WaitForChild("Scene"))
local map = workspace:WaitForChild("BirchFalls")
while #map:GetDescendants() < (map:GetAttribute("Stations") or math.huge) do
	task.wait(0.12)
end

local app = {
	mode = "boot",
	epoch = 0,
	count = 0,
	options = { motion = true, sensitivity = 1, low = false, fov = 75 },
	mail = {},
	nextLine = 0,
}
app.ui = Print.new(app, gui)
local camera = Camera.new(app)
local scene = Scene.new(app, map)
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
		return "Отметьтесь у часов прямо перед вами."
	end
	for _, c in s.customers do
		if c.mode == "till" and not c.owner then
			return "Касса 0" .. c.lane .. " · встаньте со стороны окна"
		end
	end
	if s.carbon and not s.clues.stub then
		return "Осмотрите второй чек у кассы 01."
	end
	if w.carry then
		return "Выложите товар с торца ряда."
	end
	return "Кассы у витрины · выход из служебного коридора в центре."
end

local function notify(now)
	if app.nextLine <= now then
		app.current = table.remove(app.mail, 1)
		if app.current then
			app.nextLine = now + math.clamp(utf8.len(app.current.text) * 0.06, 2.5, 6)
		end
	end
	app.toast.Visible = app.current ~= nil
	if app.current then
		app.message.Text = app.current.text
		app.speaker.Text = app.current.by or "СМЕНА   /   17"
	end
end

local function receiveState(s, w)
	local old = app.me
	local prev = app.customer
	app.state, app.me = s, w
	scene:sync(s)
	if s.phase == "result" then
		app:go("result")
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
	elseif not old or app.mode == "result" then
		app:go("play")
	end
end

remote.OnClientEvent:Connect(function(kind, epoch, data, w)
	if epoch ~= app.epoch then
		table.clear(app.mail)
		app.epoch, app.me, app.current, app.nextLine = epoch, nil, nil, 0
		camera.yaw, camera.pitch = 0, 0
	end
	if kind == "line" then
		if #app.mail >= 4 then
			table.remove(app.mail, 1)
		end
		table.insert(app.mail, data)
	elseif kind == "lobby" then
		if app.mode == "boot" or app.count ~= data or app.state then
			app.count = data
			app.state, app.me = nil, nil
			scene:sync(nil)
			if app.mode == "settings" or app.mode == "brief" then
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
	if used or app.mode == "boot" then
		return
	end
	local key = input.KeyCode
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
	if now < nextUpdate then
		return
	end
	nextUpdate = now + 0.08
	if app.mode == "boot" then
		return
	end
	notify(now)
	if app.mode == "play" then
		local id, label = selectTarget(now)
		app.target = id
		app.chip.Visible = id ~= nil
		if label then
			app.actionButton.Caption.Text = (if Input.TouchEnabled then "" else "[E]   ") .. label
		end
		app.clock.Text = Store.time(app.state, now) .. "     /     ДЕЖУРЯТ  " .. app.state.team
		app.goal.Text = guide(app.state, app.me)
	end
end)
app:send("sync")
