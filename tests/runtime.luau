-- Integration test of the built entry points. Lune supplies datatypes and
-- Instances; signals, inputs, networking, tick, rendering and physics are doubles.
local place = require("./Place")
local r, game = place.r, place.game
local V, CF, Enum = r.Vector3, r.CFrame, r.Enum
local function signal()
	local slots = {}
	return {
		Connect = function(_, cb)
			slots[cb] = true
			return {
				Disconnect = function()
					slots[cb] = nil
				end,
			}
		end,
		fire = function(_, ...)
			for cb in slots do
				cb(...)
			end
		end,
	}
end
local events = setmetatable({}, { __mode = "k" })
local function event(obj, name)
	events[obj] = events[obj] or {}
	local t = events[obj]
	t[name] = t[name] or signal()
	return t[name]
end
for class, props in
	{
		GuiObject = { "MouseEnter", "MouseLeave" },
		GuiButton = { "Activated" },
		Instance = { "DescendantAdded" },
		RemoteEvent = { "OnServerEvent", "OnClientEvent" },
	}
do
	for _, key in props do
		r.implementProperty(class, key, function(obj)
			return event(obj, key)
		end)
	end
end
r.implementMethod("Instance", "WaitForChild", function(obj, name)
	return assert(obj:FindFirstChild(name), obj.Name .. " waits for missing " .. name)
end)
r.implementMethod("Instance", "GetPropertyChangedSignal", event)
local size = r.Vector2.new(1280, 720)
game.Workspace.CurrentCamera.ViewportSize = size
r.implementMethod("Camera", "WorldToScreenPoint", function()
	return V.new(size.X / 2, size.Y / 2, 1)
end)
place.overrides.Instance = {
	new = function(class)
		local obj = r.Instance.new(class)
		if class == "ScreenGui" then
			obj.AbsoluteSize = size
		end
		return obj
	end,
}
r.implementMethod("Model", "PivotTo", function(obj, cf)
	obj.HumanoidRootPart.CFrame = cf
	obj.Head.CFrame = cf + V.new(0, 1.55, 0)
	obj.Head.Position = obj.Head.CFrame.Position
	obj.HumanoidRootPart.Position = cf.Position
end)
local time = 1000
r.implementMethod("Workspace", "GetServerTimeNow", function()
	return time
end)
r.implementMethod("Workspace", "Raycast", function()
	return nil
end)
r.implementMethod("Workspace", "BulkMoveTo", function(_, parts, frames)
	for i, p in parts do
		p.CFrame = frames[i]
	end
end)
local function make(class, name, parent)
	local obj = r.Instance.new(class)
	obj.Name = name
	obj.Parent = parent
	return obj
end
local char = make("Model", "TestClerk", game.Workspace)
local root = make("Part", "HumanoidRootPart", char)
make("Part", "Head", char)
local hum = make("Humanoid", "Humanoid", char)
hum.Health = 100
hum.Sit = false
hum.FloorMaterial = Enum.Material.Concrete
hum.MoveDirection = V.zero
local ui = make("PlayerGui", "PlayerGui", nil)
local function noop() end
local p = {
	UserId = 8,
	Character = char,
	CharacterAdded = signal(),
	WaitForChild = function()
		return ui
	end,
	Move = noop,
}
local players = {
	LocalPlayer = p,
	PlayerAdded = signal(),
	PlayerRemoving = signal(),
	GetPlayers = function()
		return { p }
	end,
}
local input = {
	TouchStarted = signal(),
	TouchMoved = signal(),
	TouchEnded = signal(),
	InputBegan = signal(),
	InputChanged = signal(),
	GamepadDisconnected = signal(),
	GetFocusedTextBox = noop,
	GetMouseDelta = function()
		return r.Vector2.zero
	end,
	GetLastInputType = function()
		return Enum.UserInputType.Keyboard
	end,
}
local render
local run = {
	Heartbeat = signal(),
	IsStudio = function()
		return true
	end,
	BindToRenderStep = function(_, _, _, f)
		render = f
	end,
}
local tween = {
	Create = function(_, obj, _, goals)
		return {
			Play = function()
				for key, value in goals do
					obj[key] = value
				end
			end,
		}
	end,
}
local services = {
	Players = players,
	UserInputService = input,
	RunService = run,
	GuiService = {},
	TweenService = tween,
	PhysicsService = {
		IsCollisionGroupRegistered = function()
			return false
		end,
		RegisterCollisionGroup = noop,
		CollisionGroupSetCollidable = noop,
	},
}
local function service(_, name)
	return services[name] or game:GetService(name)
end
local env = place.overrides
env.game = setmetatable({ GetService = service }, {
	__index = function(_, key)
		return service(nil, key)
	end,
})
env.RaycastParams = {
	new = function()
		return {}
	end,
}
env.TweenInfo = {
	new = function(...)
		return { ... }
	end,
}
env.task = {
	spawn = function(f, ...)
		f(...)
	end,
}
local state, me
local function copy(v)
	if type(v) ~= "table" then
		return v
	end
	local t = {}
	for k, item in v do
		t[k] = copy(item)
	end
	return t
end
r.implementMethod("RemoteEvent", "FireClient", function(remote, target, kind, epoch, s, w)
	assert(target == p)
	local data, person = copy(s), copy(w)
	if kind == "state" then
		state, me = data, person
	end
	remote.OnClientEvent:fire(kind, epoch, data, person)
end)
r.implementMethod("RemoteEvent", "FireServer", function(remote, ...)
	remote.OnServerEvent:fire(p, ...)
end)
local function tick(dt)
	time += dt
	run.Heartbeat:fire(dt)
	render(dt)
end
local function press(key)
	tick(0.3)
	input.InputBegan:fire({ KeyCode = Enum.KeyCode[key] }, false)
end
place.import(game.ServerScriptService.Server)
place.import(game.StarterPlayer.StarterPlayerScripts.Client)
tick(0.3)
press("Return")
press("Return")
assert(state and state.phase == "intro")
press("E")
assert(state.phase == "work")
for _ = 1, 180 do
	tick(0.25)
	if state.customers[1] and state.customers[1].mode == "till" then
		break
	end
end
assert(state.customers[1].mode == "till")
char:PivotTo(CF.new(-13, 3.2, 21))
press("E")
assert(me.till)
press("E")
press("E")
press("One")
assert(state.served == 1 and not me.till)
press("E")
print("OK · server and client startup, UI, simulated remote, first transaction", root.Position)
local function click(words)
	for _, obj in ui:GetDescendants() do
		if
			obj:IsA("TextButton")
			and obj:FindFirstChild("Caption")
			and string.find(obj.Caption.Text, words, 1, true)
		then
			obj.Activated:fire()
			tick(0.27)
			return
		end
	end
	error("missing active control: " .. words)
end
local function look(x, z, yaw, pitch)
	local h = 3.18
	char:PivotTo(CF.new(x, h, z))
	local function mouse()
		return r.Vector2.new(-(yaw or 0) / 0.0029, -(pitch or 0) / 0.0029)
	end
	input.GetMouseDelta = mouse
	tick(0.14)
	input.GetMouseDelta = function()
		return r.Vector2.zero
	end
end
local function at(x, z)
	char:PivotTo(CF.new(x, 3.18, z))
	tick(0.23)
	press("E")
end
at(-9, 20)
assert(state.clues.stub, "ticket not acquired")
press("Q")
press("R")
click("Журнал")
click("копирка")
press("Q")
click("К рации")
press("Q")
at(-7, -30)
press("One")
assert(me.carry == "box" and me.dept == 1)
at(-18, 10)
assert(not me.carry and state.stock[1] == 3)
press("M")
click("Звук и титры")
press("Q")
press("Q")
at(21.5, -31)
assert(state.clues.archive)
press("Q")
at(32.5, -31)
assert(me.feed == 1)
press("Four")
assert(me.feed == 4)
press("Q")
assert(not me.feed)
while not state.power and time < state.start + 273 do
	tick(0.5)
end
assert(state.power)
at(-32, -34)
for i = 1, 3 do
	press(({ "One", "Two", "Three" })[state.power.order[i]])
end
assert(state.fixed)
while not state.trace and time < state.start + 407 do
	tick(0.5)
end
assert(state.incident and state.incident.key == "tape")
at(32.5, -31)
press("Four")
tick(1)
press("E")
assert(not me.feed and state.clues.footage)
press("Q")
press("R")
click("судьбу")
click("Сохранить")
assert(state.saved == 1)
look(12, 21, math.pi)
press("E")
assert(state.beacon)
while state.phase == "work" do
	tick(0.5)
end
assert(state.phase == "closing")
press("R")
click("голосование")
click("Остановить рейс")
assert(me.vote == "ride")
tick(7)
assert(state.phase == "departure" and state.outcome == "ride")
for _ = 1, 57 do
	tick(0.25)
end
assert(state.phase == "result" and root.Anchored)
press("Return")
assert(state.phase == "intro" and not state.carbon and not me.vote and not state.power)
press("E")
assert(state.phase == "work")
print(
	"OK · real panel callbacks via test signals, transfer, restock, breaker, CCTV, evidence, vote, ending and replay"
)
