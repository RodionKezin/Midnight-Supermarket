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
		GuiObject = { "MouseEnter", "MouseLeave", "InputBegan" },
		GuiButton = { "Activated" },
		Instance = { "DescendantAdded", "DescendantRemoving" },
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
local heard = {}
r.implementMethod("Sound", "Play", function(obj)
	assert(string.sub(obj.SoundId, 1, 18) == "rbxasset://sounds/")
	heard[obj.Name] = (heard[obj.Name] or 0) + 1
	if obj.Name == "tone" then
		local key = math.round(obj.PlaybackSpeed * 100)
		heard[key] = (heard[key] or 0) + 1
	end
end)
r.implementMethod("Sound", "Stop", function() end)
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
local function visual(class, name, parent)
	local obj = make(class, name, parent)
	obj.LocalTransparencyModifier = 0
	return obj
end
local root = visual("Part", "HumanoidRootPart", char)
local head = visual("Part", "Head", char)
local face = visual("Decal", "face", head)
local visor = visual("MeshPart", "Handle", make("Accessory", "Glasses", char))
local otherFace = visual("Decal", "OtherFace", visual("Part", "Bystander", game.Workspace))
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
	CharacterRemoving = signal(),
	WaitForChild = function()
		return ui
	end,
	Move = noop,
}
local connected = { p }
local peers = {}
local players = {
	LocalPlayer = p,
	GetPlayerByUserId = function(_, id)
		for _, v in connected do
			if v.UserId == id then
				return v
			end
		end
	end,
	PlayerAdded = signal(),
	PlayerRemoving = signal(),
	GetPlayers = function()
		return connected
	end,
}
local input = {
	TouchStarted = signal(),
	TouchMoved = signal(),
	TouchEnded = signal(),
	InputBegan = signal(),
	InputChanged = signal(),
	WindowFocusReleased = signal(),
	InputEnded = signal(),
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
local state, me, currentEpoch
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
	local data, person = copy(s), copy(w)
	if target ~= p then
		assert(peers[target])
		if kind == "state" then
			peers[target].state, peers[target].me = data, person
		end
		if kind == "lobby" then
			peers[target].count = s
		end
		return
	end
	currentEpoch = epoch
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
game.Workspace:SetAttribute("ShiftSeed", 17)
place.import(game.ServerScriptService.Server)
place.import(game.StarterPlayer.StarterPlayerScripts.Client)
tick(0.3)
local shade = ui.Night17_Backdrop
assert(shade.Enabled and shade.DisplayOrder < ui.Night17.DisplayOrder)
local localSet = game.Workspace.LocalSet
local baseCount = #localSet:GetDescendants()
press("Return")
press("Return")
assert(state and state.phase == "intro" and not shade.Enabled)
assert(face.LocalTransparencyModifier == 1 and visor.LocalTransparencyModifier == 1)
local late = visual("Texture", "LateTexture", visor)
late.LocalTransparencyModifier = 0.25
char.DescendantAdded:fire(late)
assert(late.LocalTransparencyModifier == 1)
local plate = make("SurfaceGui", "TintedGlasses", visor)
local glow = make("Highlight", "FaceOutline", head)
local external = make("Highlight", "VisitorHint", head)
external.Adornee = otherFace.Parent
for _, overlay in { plate, glow, external } do
	overlay.Enabled = true
	char.DescendantAdded:fire(overlay)
end
assert(not plate.Enabled and not glow.Enabled and external.Enabled)
plate.Enabled = true
-- Simulate a reset by the built-in avatar controller before rendering.
face.LocalTransparencyModifier, visor.LocalTransparencyModifier = 0, 0
tick(0.02)
assert(face.LocalTransparencyModifier == 1 and visor.LocalTransparencyModifier == 1)
assert(not plate.Enabled)
char.DescendantRemoving:fire(plate)
assert(plate.Enabled)
plate:Destroy()
char.DescendantRemoving:fire(late)
late.Parent = nil
tick(0.02)
assert(late.LocalTransparencyModifier == 0.25 and otherFace.LocalTransparencyModifier == 0)
late:Destroy()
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
assert(me.till and not shade.Enabled)
local reader = game.Workspace.BirchFalls:FindFirstChild("Reader1", true)
local drawer = game.Workspace.BirchFalls:FindFirstChild("CashTray1", true).Front
local idle, closed = reader.Color, drawer.CFrame
local scans, tickets = heard[235] or 0, heard.roll or 0
press("E")
assert(reader.Color ~= idle and heard[235] == scans + 1)
tick(0.25)
assert(reader.Color == idle)
press("E")
assert(heard[235] == scans + 2 and heard.Piano and heard.rain)
press("Two")
assert(state.served == 0 and heard[61] and drawer.CFrame == closed, "expected rejected card sound")
press("One")
assert(state.served == 1 and not me.till and heard[235] == scans + 2)
assert((heard.roll or 0) == tickets, "printer started before the cash drawer")
tick(0.22)
assert(drawer.CFrame.Position.Z > closed.Position.Z + 0.7 and (heard.roll or 0) == tickets)
tick(0.18)
assert(heard.roll == tickets + 1, "the printer did not feed the paid receipt")
tick(0.25)
assert(drawer.CFrame == closed and heard.roll == tickets + 1)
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
click("План магазина")
local marked = {}
for _, label in ui.Night17:GetDescendants() do
	if
		label:IsA("TextLabel")
		and label.Parent.BackgroundColor3 == r.Color3.fromHex("9C3329")
		and label.Parent:IsA("Frame")
	then
		table.insert(marked, label.Text)
	end
end
assert(#marked == 1 and marked[1] == "Касса 01", "floor plan did not locate the clerk at register 01")
click("К рации")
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
face.LocalTransparencyModifier, head.LocalTransparencyModifier = 0, 0
tick(0.05)
assert(face.LocalTransparencyModifier == 1 and head.LocalTransparencyModifier == 1)
assert(shade.Enabled)
local function contains(text)
	for _, label in ui.Night17:GetDescendants() do
		if label:IsA("TextLabel") and label.Text == text then
			return true
		end
	end
	return false
end
local function drag(key, touch)
	local track = assert(ui.Night17:FindFirstChild(key, true))
	track.AbsolutePosition = r.Vector2.new(115, 45)
	track.AbsoluteSize = r.Vector2.new(195, 50)
	local hold = {
		UserInputType = if touch then Enum.UserInputType.Touch else Enum.UserInputType.MouseButton1,
		Position = V.new(90, 53, 0),
	}
	track.InputBegan:fire(hold)
	local function move(x)
		local pointer = if touch then hold else { UserInputType = Enum.UserInputType.MouseMovement }
		pointer.Position = V.new(x, 55, 0)
		input.InputChanged:fire(pointer)
	end
	return move, hold
end
local move, hold = drag("fov", false)
assert(contains("60°"))
move(325)
assert(contains("90°"))
input.InputEnded:fire(hold)
move(115)
assert(contains("90°"))
local lost = drag("fov", false)
input.WindowFocusReleased:fire()
lost(320)
assert(contains("60°"))
click("По умолчанию")
assert(contains("75°"))
click("Звук")
local touch, contact = drag("music", true)
assert(contains("0%"))
input.InputChanged:fire({ UserInputType = Enum.UserInputType.Touch, Position = V.new(330, 55, 0) })
assert(contains("0%"), "a different finger changed the music slider")
touch(325)
assert(contains("100%"))
input.InputEnded:fire(contact)
touch(90)
assert(contains("100%"))
click("Авто")
assert(contains("Встроенные звуки   ↔"))
local tries = heard[235]
click("Проверить звук")
assert(heard[235] == tries + 1)
tick(1.1)
local _, finger = drag("foley", true)
input.InputEnded:fire(finger)
tick(0.12)
click("Включить и проверить")
assert(heard[235] == tries + 2 and contains("50%"))
click("Встроенные звуки")
local stale = drag("music", false)
press("Q")
stale(325)
click("Звук")
assert(contains("0%"), "closed page kept a mouse drag")
local restore, endDrag = drag("music", false)
restore(230)
input.InputEnded:fire(endDrag)
assert(contains("60%"))
local abandoned = drag("music", false)
press("M")
abandoned(315)
assert(not shade.Enabled)
press("M")
click("Звук")
assert(contains("0%"))
local resume, released = drag("music", false)
resume(230)
input.InputEnded:fire(released)
press("Q")
press("Q")
assert(not shade.Enabled)
print(
	"OK · safe shade, mouse and touch sliders, other finger, reset, muted audition, source and page changes"
)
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
assert(#localSet:GetDescendants() == baseCount, "leaked departure props")
press("Return")
assert(state.phase == "intro" and not state.carbon and not me.vote and not state.power)
press("E")
assert(state.phase == "work")
print(
	"OK · real panel callbacks via test signals, transfer, restock, breaker, CCTV, evidence, vote, ending and replay"
)

local channel = game.ReplicatedStorage.NightShift
local function request(who, verb, key, arg, epoch)
	channel.OnServerEvent:fire(who, verb, key or "", arg or "", epoch or currentEpoch)
end
local function join(id)
	local avatar = char:Clone()
	avatar.Parent = game.Workspace
	local peer = { Character = avatar, CharacterAdded = signal(), UserId = id }
	table.insert(connected, peer)
	peers[peer] = {}
	players.PlayerAdded:fire(peer)
	request(peer, "join")
	return peer
end
local function disconnect(peer)
	table.remove(connected, table.find(connected, peer))
	players.PlayerRemoving:fire(peer)
	peer.Character:Destroy()
	peers[peer] = nil
end
local b, c, d, fifth = join(15), join(22), join(3), join(123)
assert(state.team == 4 and state.seed == 17 and not peers[fifth].state and peers[fifth].count == 4)
for _ = 1, 150 do
	tick(0.25)
	if state.customers[1] and state.customers[1].mode == "till" then
		break
	end
end
assert(state.customers[1].mode == "till")
local before = peers[c].state
local mainState = state
d.Character:PivotTo(CF.new(32.5, 3, -31))
request(d, "use", "cctv")
request(d, "watch", "cctv", "4")
assert(peers[d].me.feed == 4 and peers[c].state == before and state == mainState, "CCTV selection broadcast")
request(d, "cancel")
assert(not peers[d].me.feed and state == mainState)
for _, peer in { b, c } do
	peer.Character:PivotTo(CF.new(-13, 3, 21))
end
request(b, "use", "till1", "", currentEpoch - 1)
assert(not peers[b].me.till)
tick(0.2)
request(b, "use", "till1")
request(c, "use", "till1")
assert(peers[b].me.till and not peers[c].me.till)
tick(0.25)
request(b, "scan", "till1", peers[b].me.till)
request(b, "scan", "till1", peers[b].me.till)
assert(state.customers[1].scanned == 1)
disconnect(b)
assert(state.team == 3 and not state.customers[1].owner)
request(c, "use", "till1")
assert(peers[c].me.till and peers[c].state.customers[1].scanned == 1)
tick(0.25)
request(c, "scan", "till1", peers[c].me.till)
tick(0.2)
request(c, "cash", "till1", peers[c].me.till)
assert(state.served == 1 and state.carbon)
b = join(15)
assert(state.team == 4 and peers[b].me.slot == 2 and not peers[b].me.till)
b.Character:PivotTo(CF.new(-7, 3, -30))
request(b, "take", "stock", "1")
tick(0.28)
assert(state.reserved[1] and localSet:FindFirstChild("Carry_u15"))
b.Character.Humanoid.Health = 0
tick(0.3)
assert(not state.reserved[1] and not localSet:FindFirstChild("Carry_u15"))
local second = char:Clone()
second.Parent = game.Workspace
b.Character:Destroy()
b.Character = second
b.CharacterAdded:fire(second)
assert(not second.HumanoidRootPart.Anchored)
request(b, "take", "stock", "1")
assert(not state.reserved[1], "should reject stock at spawn")
tick(0.24)
second:PivotTo(CF.new(-7, 3, -30))
request(b, "take", "stock", "1")
assert(state.reserved[1])
disconnect(b)
assert(not state.reserved[1])
for _, peer in { c, d, fifth } do
	disconnect(peer)
end
assert(state.team == 1)
-- Many consecutive overlapping state changes must not accumulate per-shift instances.
for i = 1, 6 do
	tick(544)
	assert(state.phase == "result" and #localSet:GetDescendants() == baseCount)
	press("Return")
	press("E")
	for _ = 1, 40 do
		tick(0.27)
	end
	assert(state.phase == "work" and #state.customers > 0)
end
print(
	"OK · real join/remove callbacks with peer doubles, capacity, contention, stale epoch, respawn and replay cleanup"
)

local replacement = char:Clone()
replacement.Head.face.LocalTransparencyModifier = 0
p.CharacterRemoving:fire(char)
assert(head.LocalTransparencyModifier == 0 and face.LocalTransparencyModifier == 0 and glow.Enabled)
p.Character = replacement
replacement.Parent = game.Workspace
p.CharacterAdded:fire(replacement)
tick(0.02)
assert(replacement.Head.face.LocalTransparencyModifier == 1 and face.LocalTransparencyModifier == 0)
print("OK · local face, accessory, texture, face plate, outline, external target, settings and respawn")
require("./presentation")(place)
