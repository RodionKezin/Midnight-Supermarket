-- An in-process link between the two production entry scripts in the place.
-- The clock, service calls and remotes are doubles. No Studio, live account or HTTP.
return function(_, test)
	local d = require("./Display")(true)
	local t, services = d.T, d.services
	local r, p, z = t.r, d.app.player, t.Z
	local players = t.world.Players
	local run = services.RunService
	local now, serial = 40, 0
	local render, shutdown
	local waiting = {}
	local function thread(co, ...)
		local ok, delay = coroutine.resume(co, ...)
		if not ok then
			error(debug.traceback(co, delay))
		end
		if coroutine.status(co) == "suspended" then
			table.insert(waiting, { at = now + (delay or 0.03), co = co })
		end
	end
	local function tick(dt)
		now += dt
		for i = #waiting, 1, -1 do
			local item = waiting[i]
			if item.at <= now then
				table.remove(waiting, i)
				thread(item.co)
			end
		end
		run.Heartbeat:fire(dt)
		render(dt)
	end
	local function click(name)
		local button = p.PlayerGui.Legends:FindFirstChild(name, true)
		assert(button and button:IsA("GuiButton"), "missing " .. name)
		button.Activated:fire()
	end
	local latest, state, awards, frames, scene
	local function clone(o)
		if type(o) ~= "table" then
			return o
		end
		local copy = {}
		for k, v in o do
			copy[k] = clone(v)
		end
		return copy
	end
	local peer, peerState, peerFrames, peerLatest = nil, nil, 0, nil
	test("compiled server and client handshake with both pairs of remotes", function()
		services.Players = players
		players.LocalPlayer = p
		p.Parent = players
		local char = r.Instance.new("Model")
		char.Parent = t.world.Workspace
		local body = r.Instance.new("Part")
		body.Name = "HumanoidRootPart"
		body.Parent = char
		char.PrimaryPart = body
		local human = r.Instance.new("Humanoid")
		human.Health = 100
		human.Parent = char
		p.Character = char
		services.HttpService = {
			GenerateGUID = function()
				serial += 1
				return "test" .. serial
			end,
		}
		services.PhysicsService = {
			IsCollisionGroupRegistered = function()
				return false
			end,
			RegisterCollisionGroup = function(_, group)
				assert(group == "Pilots")
			end,
			CollisionGroupSetCollidable = function(_, a, b, value)
				assert(a == b and not value)
			end,
		}
		services.DataStoreService = {}
		services.HapticService = {}
		run.IsStudio = function()
			return true
		end
		run.BindToRenderStep = function(_, name, _, callback)
			assert(name == "Legends")
			render = callback
		end
		t.env.game.BindToClose = function(_, callback)
			shutdown = callback
		end
		t.env.task.spawn = function(fn, ...)
			thread(coroutine.create(fn), ...)
		end
		t.env.task.wait = coroutine.yield
		t.env.RaycastParams = {
			new = function()
				return {}
			end,
		}
		t.env.os = {
			time = function()
				return math.floor(9700000 + now)
			end,
			clock = function()
				return now
			end,
		}
		t.env.warn = function(...)
			error(table.concat({ ... }, " "))
		end
		d.event(z.Command, "FireServer"):Connect(function(...)
			z.Command.OnServerEvent:fire(p, ...)
		end)
		d.event(z.Input, "FireServer"):Connect(function(...)
			z.Input.OnServerEvent:fire(p, ...)
		end)
		frames = 0
		d.event(z.Frame, "FireClient"):Connect(function(player, ...)
			if player == peer then
				peerFrames += 1
				return
			end
			assert(player == p)
			frames += 1
			z.Frame.OnClientEvent:fire(...)
		end)
		d.event(z.Push, "FireClient"):Connect(function(player, name, ...)
			if player ~= p then
				if name == "Sync" and player == peer then
					peerLatest, peerState = ...
				end
				return
			end
			local args = clone(table.pack(...))
			if name == "Sync" then
				latest, state = args[1], args[2]
			end
			if name == "Results" then
				awards = args
			end
			if name == "Start" then
				scene = args[1]
			end
			z.Push.OnClientEvent:fire(name, table.unpack(args, 1, args.n))
		end)
		t.use(t.S)
		assert(p:GetAttribute("ZLoaded") and shutdown)
		t.env.task.spawn(t.use, t.C)
		tick(0.05)
		assert(state == "Menu" and latest.beast == "" and not latest.receipts and not latest.ghosts)
		assert(body.Anchored and t.world.SoundService:FindFirstChild("Z Audio"))
	end)
	test("story selection drives an authoritative tutorial and returns to the region", function()
		click("STORY MODE")
		d.flush()
		assert(state == "Starter")
		click("Пропустить")
		click("Выбрать   /   Игнис")
		tick(0.2)
		assert(state == "Story" and latest.beast == "Ignis" and not p.Character.PrimaryPart.Anchored)
		click("Заезды")
		click("Учебный заезд   /   Все формы")
		assert(scene and scene.mode == "Tutorial" and scene.entries[1].formLimit == 4)
		assert(state == "Race" and p.Character.PrimaryPart.Anchored)
		local io = { KeyCode = r.Enum.KeyCode.W, UserInputType = r.Enum.UserInputType.Keyboard }
		services.UserInputService.InputBegan:fire(io, false)
		for _ = 1, 780 do
			tick(0.2)
			if state == "Results" then
				break
			end
		end
		services.UserInputService.InputEnded:fire(io)
		assert(state == "Results" and awards and awards[1] == scene.id and awards[4] == "Tutorial")
		assert(#d.packets > 100 and frames > 200)
		local finished = false
		for _, row in awards[2] do
			if row.index == 1 and row.finish then
				finished = true
			end
		end
		assert(finished, "driver did not finish tutorial")
		click("Вернуться")
		tick(0.15)
		assert(state == "Story" and not p.Character.PrimaryPart.Anchored)
	end)
	test("server opens a point after walking, rejects jumps and restores the garage exit pad", function()
		local atlas = t.use(z.Config.Atlas)
		local body = p.Character.PrimaryPart
		local start = body.Position
		local bay = atlas.sites.Workshop.spawn.Position
		body.Position = atlas.sites.Garage.spawn.Position
		tick(0.2)
		assert(not latest.story.flags.visit_Garage and (body.Position - start).Magnitude < 0.01)
		for i = 1, 24 do
			body.Position = start:Lerp(bay, i / 24)
			body.CFrame = r.CFrame.new(body.Position)
			tick(0.2)
		end
		assert(latest.story.flags.visit_Workshop)
		click("Действие")
		tick(0.2)
		assert(state == "GarageWalk")
		click("Мастерская")
		tick(0.05)
		click("К гаражу")
		click("Выйти из гаража")
		tick(0.2)
		assert(state == "Story" and (body.Position - bay).Magnitude < 0.01)
		click("Карта")
		click("Travel_Academy")
		assert((body.Position - start).Magnitude < 0.01)
		for _ = 1, 5 do
			tick(0.2)
		end
		click("Карта")
		click("Travel_Workshop")
		assert((body.Position - bay).Magnitude < 0.01)
	end)
	test("two profiles reach ranked via public queue, departure settles only once", function()
		local version = t.use(z.Config.Rules).Protocol
		peer = r.Instance.new("Player")
		peer.UserId, peer.Name, peer.DisplayName = 971, "Remote", "River"
		peer.Character = r.Instance.new("Model")
		peer.Parent = players
		players.PlayerAdded:fire(peer)
		z.Command.OnServerEvent:fire(peer, 1, "Hello", version)
		z.Command.OnServerEvent:fire(peer, 2, "Mode", "Online")
		z.Command.OnServerEvent:fire(peer, 3, "Starter", "Cryon")
		assert(peerState == "Online")
		click("Ещё")
		click("В онлайн")
		assert(state == "Online")
		click("Лига")
		for _, m in t.use(z.Config.Modes).list do
			if m.id == "Ranked" then
				break
			end
			click("›")
		end
		click("В очередь")
		assert(state == "Queue")
		z.Command.OnServerEvent:fire(peer, 4, "Queue", "Ranked", "Crown")
		assert(peerState == "Queue")
		for _ = 1, 62 do
			tick(0.2)
		end
		assert(state == "Race" and peerState == "Race" and scene.mode == "Ranked" and #scene.entries == 2)
		local io = { KeyCode = r.Enum.KeyCode.W, UserInputType = r.Enum.UserInputType.Keyboard }
		services.UserInputService.InputBegan:fire(io, false)
		for n = 1, 58 do
			z.Input.OnServerEvent:fire(peer, n, scene.id, 1, 0, false)
			tick(0.2)
		end
		assert(peerFrames > 50)
		players.PlayerRemoving:fire(peer)
		players.PlayerRemoving:fire(peer)
		peer.Parent = nil
		for _ = 1, 780 do
			tick(0.2)
			if state == "Results" then
				break
			end
		end
		services.UserInputService.InputEnded:fire(io)
		assert(state == "Results" and latest.online.races == 1 and latest.online.rating > 1000)
		click("Вернуться")
		assert(state == "Online")
		peer.Parent = players
		players.PlayerAdded:fire(peer)
		z.Command.OnServerEvent:fire(peer, 1, "Hello", version)
		assert(peerState == "Menu" and peerLatest.online.rating == 984 and peerLatest.online.races == 1)
	end)
	test("profile closes and reopens through real session handlers in the same process", function()
		players.PlayerRemoving:fire(p)
		p.Parent = nil
		p.Parent = players
		players.PlayerAdded:fire(p)
		z.Command.OnServerEvent:fire(p, 1, "Hello", t.use(z.Config.Rules).Protocol)
		assert(state == "Menu" and latest.beast == "Ignis")
		shutdown()
		for _, item in table.clone(waiting) do
			thread(item.co)
		end
	end)
end
