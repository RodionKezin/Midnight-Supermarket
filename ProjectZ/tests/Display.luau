-- Lune signal doubles for testing Luau screen construction and button routes, not pixel rendering.
local build = require("./Place")
local function signal()
	local subs = {}
	return {
		Connect = function(_, callback)
			subs[callback] = true
			return {
				Disconnect = function()
					subs[callback] = nil
				end,
			}
		end,
		fire = function(_, ...)
			for cb in table.clone(subs) do
				cb(...)
			end
		end,
	}
end
local registered = false
local events = {}
local function event(obj, key)
	if not events[obj] then
		events[obj] = {}
	end
	local e = events[obj]
	if not e[key] then
		e[key] = signal()
	end
	return e[key]
end
local function register(r)
	if registered then
		return
	end
	registered = true
	for class, props in
		{
			Instance = { "Destroying", "DescendantAdded" },
			Player = { "CharacterAdded" },
			Players = { "PlayerAdded", "PlayerRemoving" },
			GuiObject = {
				"MouseEnter",
				"MouseLeave",
				"SelectionGained",
				"SelectionLost",
				"InputBegan",
				"InputEnded",
			},
			GuiButton = { "Activated" },
			RemoteEvent = { "OnClientEvent", "OnServerEvent" },
			UnreliableRemoteEvent = { "OnClientEvent", "OnServerEvent" },
		}
	do
		for _, name in props do
			r.implementProperty(class, name, function(o)
				return event(o, name)
			end)
		end
	end
	r.implementMethod("Players", "GetPlayers", function(obj)
		local found = {}
		for _, child in obj:GetChildren() do
			if child:IsA("Player") then
				table.insert(found, child)
			end
		end
		return found
	end)
	r.implementMethod("Player", "Kick", function(_, reason)
		error(reason)
	end)
	r.implementMethod("Workspace", "Raycast", function()
		return nil
	end)
	for _, method in { "Play", "Stop" } do
		r.implementMethod("Sound", method, function(obj)
			event(obj, method):fire()
		end)
	end
	r.implementMethod("Instance", "WaitForChild", function(obj, key, timeout)
		if timeout then
			return obj:FindFirstChild(key)
		end
		return assert(obj:FindFirstChild(key), key)
	end)
	r.implementMethod("Instance", "GetPropertyChangedSignal", event)
	r.implementMethod("Model", "PivotTo", function(obj, cf)
		assert(cf.Position.Magnitude < 10000)
		if obj.PrimaryPart then
			obj.PrimaryPart.CFrame = cf
			obj.PrimaryPart.Position = cf.Position
		end
	end)
	r.implementMethod("ParticleEmitter", "Emit", function(_, n)
		assert(n <= 128)
	end)
	for _, class in { "RemoteEvent", "UnreliableRemoteEvent" } do
		for _, method in { "FireServer", "FireClient", "FireAllClients" } do
			r.implementMethod(class, method, function(obj, ...)
				event(obj, method):fire(...)
			end)
		end
	end
end
local function create(boot)
	local T = build()
	local r = T.r
	register(r)
	local size = r.Vector2.new(1440, 810)
	local user = r.Instance.new("Player")
	user.Name = "Local"
	user.UserId = 123
	user.DisplayName = "Pilot"
	r.Instance.new("PlayerGui").Parent = user
	local camera = r.Instance.new("Camera")
	camera.Parent = T.world.Workspace
	camera.ViewportSize = size
	camera.FieldOfView = 65
	camera.CFrame = r.CFrame.new()
	T.world.Workspace.CurrentCamera = camera
	T.env.Instance = {
		new = function(class)
			local o = r.Instance.new(class)
			if o:IsA("GuiObject") then
				o.AbsoluteSize = size
			end
			return o
		end,
	}
	local delayed = {}
	local preferred = signal()
	local inputs = {
		PreferredInput = r.Enum.PreferredInput.KeyboardAndMouse,
		GamepadConnected = signal(),
		GamepadDisconnected = signal(),
		GetFocusedTextBox = function(self)
			return self.textbox
		end,
		GetPropertyChangedSignal = function(_, k)
			assert(k == "PreferredInput")
			return preferred
		end,
		TouchEnabled = false,
		InputBegan = signal(),
		InputChanged = signal(),
		InputEnded = signal(),
		WindowFocusReleased = signal(),
	}
	local services = {
		UserInputService = inputs,
		GuiService = {},
		TweenService = {
			Create = function()
				return { Play = function() end }
			end,
		},
		Players = { LocalPlayer = user },
		RunService = { Heartbeat = signal() },
		ContentProvider = { PreloadAsync = function() end },
	}
	T.env.game = {
		GetService = function(_, name)
			return services[name] or T.world:GetService(name)
		end,
	}
	T.env.task = {
		spawn = function(cb, ...)
			cb(...)
		end,
		defer = function(cb, ...)
			cb(...)
		end,
		delay = function(_, cb)
			table.insert(delayed, cb)
		end,
	}
	local calls = {}
	local app = {
		player = user,
		events = {},
		send = function(...)
			table.insert(calls, { ... })
		end,
		walk = function() end,
		touch = function() end,
		clearInput = function() end,
		cue = function() end,
		axes = function()
			return { gas = 1, steer = 0, drift = false }
		end,
	}
	local packets = {}
	event(T.Z.Input, "FireServer"):Connect(function(...)
		table.insert(packets, { ... })
	end)
	if not boot then
		T.use(T.C.Input).install(app)
		T.use(T.C.Stage).install(app)
		T.use(T.C.RaceView).install(app)
		T.use(T.C.Pages).install(app)
	end
	local function click(title)
		local item = app.content:FindFirstChild(title, true)
		assert(item and item:IsA("TextButton"), "Missing button " .. title)
		item.Activated:fire()
	end
	local function flush()
		local prev = delayed
		delayed = {}
		for _, callback in prev do
			callback()
		end
	end
	return {
		app = app,
		T = T,
		click = click,
		calls = calls,
		flush = flush,
		services = services,
		packets = packets,
		signal = signal,
		event = event,
	}
end
return create
