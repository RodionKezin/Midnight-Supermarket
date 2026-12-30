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
local function create()
	local T = build()
	local r = T.r
	local size = r.Vector2.new(1440, 810)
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
	for class, props in
		{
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
	r.implementMethod("Instance", "WaitForChild", function(obj, key)
		return assert(obj:FindFirstChild(key), key)
	end)
	r.implementMethod("Instance", "GetPropertyChangedSignal", event)
	r.implementMethod("Model", "PivotTo", function(obj, cf)
		assert(cf.Position.Magnitude < 10000)
		if obj.PrimaryPart then
			obj.PrimaryPart.CFrame = cf
		end
	end)
	r.implementMethod("ParticleEmitter", "Emit", function(_, n)
		assert(n <= 128)
	end)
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
	local inputs = {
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
	T.use(T.C.Stage).install(app)
	T.use(T.C.RaceView).install(app)
	T.use(T.C.Pages).install(app)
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
	return { app = app, T = T, click = click, calls = calls, flush = flush, services = services }
end
return create
