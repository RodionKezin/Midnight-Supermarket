local UIS = game:GetService("UserInputService")
local Z = game:GetService("ReplicatedStorage").Z
local G = require(Z.Shared.Geometry)
local Creature = require(script.Parent.Creature)
local Vehicle = require(Z.Shared.Vehicle)
local Morph = require(script.Parent.Morph)
local Aura = require(script.Parent.Aura)
local Arena = require(script.Parent.Arena)
local Stage = {}
local C, A = CFrame.new, CFrame.Angles
local function camera(app, scene, dt)
	local origin = scene.base
	local t = scene.time
	local cam = workspace.CurrentCamera
	local fov = if app.vertical then 49 else 39
	local ar = math.max(0.36, cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y))
	local cf
	local mode = app.fly
	if app.intro then
		mode = ({ "Kingdom", "Online", "Champion" })[app.intro]
	end
	if mode == "Story" or mode == "Kingdom" then
		cf = CFrame.lookAt(
			(origin * C(61 + math.sin(t * 0.42) * 26, 54, 39)).Position,
			(origin * C(154, 54, 175)).Position
		)
	elseif mode == "Online" then
		cf = CFrame.lookAt((origin * A(0, t * 0.38, 0) * C(0, 81, 116)).Position, (origin * C(0, 6, 0)).Position)
	elseif mode == "Champion" then
		cf = Arena.ringFrame(1.51 + t * 0.827, 68.1) * C(5, 3.5, -10) * A(-0.13, 0.41, 0) * A(0, math.pi, 0)
	elseif app.state == "Results" and scene.podium then
		cf = CFrame.lookAt(
			(origin * C(1.8 * math.sin(t * 0.35), 8, -27)).Position,
			(origin * C(8.7, 3.9, 0)).Position
		)
	else
		local angle = math.sin(t * 0.29) * 0.2
		local span = math.tan(math.rad(fov / 2))
		local fraction = math.min(0.63, ((app.panelWidth or 536) + 18) / app.w)
		local radius = (
			if app.vertical
				then math.max(21.5, 13.2 / math.max(0.36, ar))
				else math.max(17.6, 9.3 / (2 * span * ar * (1 - fraction)))
		) * scene.zoom
		local eye = origin * A(0, angle, 0) * C(0, 5.65 + math.sin(t * 0.58) * 0.42, -radius)
		local center = origin * C(0, if scene.form == 4 then 3.58 else 2.1, 0)
		local yaw = if app.vertical then 0 else math.atan(fraction * ar * span)
		local pitch = if app.vertical then -math.atan(640 / app.h * span) else 0
		cf = CFrame.lookAt(eye.Position, center.Position) * A(pitch, yaw, 0)
	end
	local alpha = if app.p.settings.cuts then 1 - math.exp(-dt * 6) else 1
	scene.camera = if scene.camera then scene.camera:Lerp(cf, alpha) else cf
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = scene.camera
	cam.Focus = scene.camera * C(0, 0, -18)
	cam.FieldOfView = fov
end
local function winners(s, app)
	if s.podium then
		return
	end
	local set = G.group(s.model, "Laurels")
	local people = {}
	for i, row in app.results.rows do
		if i > 3 then
			break
		end
		local e = app.grid and app.grid[row.index]
		if not e or not row.finish then
			continue
		end
		local x = ({ 0, 4.3, -4.3 })[i]
		local y = ({ 2.45, 1.47, 0.82 })[i]
		local here = s.base * C(x, 0, if i == 1 then -0.35 else 0.83)
		local stand = G.post(
			set,
			here * C(0, y * 0.5, 0),
			4.54,
			y,
			({ "EEB139", "B2D3DF", "BD6449" })[i],
			Enum.Material.Metal
		)
		G.post(set, here * C(0, y, 0), 4.59, 0.19, "FFEAC1")
		local plate = G.box(stand, here * C(0, y * 0.46, -2.24), Vector3.new(1.3, y * 0.82, 0.24), "233557")
		G.sign(plate, plate, tostring(i), "FFEAC1")
		local pose = here * C(0, y + 0.13, 0) * A(0, -0.23, 0)
		local a = Creature.create(set, e.beast, pose, 0.97, "Friend", true, nil, s.quality)
		table.insert(people, { body = a, pose = pose })
	end
	s.podium = set
	s.winners = people
end
function Stage.install(app)
	function app.clearStage()
		if app.stage3 then
			app.stage3.model:Destroy()
			app.stage3 = nil
		end
	end
	function app.show(entry, form, options, signature)
		if app.race then
			return
		end
		local quality = app.p.settings.quality
		if app.stage3 and app.stage3.quality ~= quality then
			app.clearStage()
		end
		if not app.stage3 then
			local s = Arena.build(workspace, quality)
			s.yaw, s.zoom, s.time, s.quality = -0.51, 1, 0, quality
			app.stage3 = s
		end
		local s = app.stage3
		if app.state == "Results" and app.results then
			winners(s, app)
		elseif s.podium then
			s.podium:Destroy()
			s.podium, s.winners = nil, nil
		end
		local key = entry.beast .. entry.car .. form .. (signature or "")
		if key ~= s.key then
			if s.hero then
				s.hero.model:Destroy()
			end
			s.car = Vehicle.create(entry, 1)
			s.car.form = form
			s.car.anim = if s.form and s.form ~= form and app.p.settings.cuts then 1 else 0
			s.hero = Morph.create(s.model, entry, s.base, form, true, options, quality)
			s.form = form
			s.key = key
		end
		s.model.Parent = workspace
	end
	function app.stageStep(dt)
		local s = app.stage3
		if not s or not s.model.Parent then
			return
		end
		s.time += dt
		if not s.grab and app.p.settings.cuts then
			s.yaw += dt * 0.068
		end
		s.car.anim = math.max(0, s.car.anim - dt * 1.51)
		local pose = s.base * A(0, s.yaw, 0)
		if s.podium and #s.winners > 0 then
			s.hero.model:PivotTo(s.base * C(0, -110, 0))
			for i, actor in s.winners do
				Creature.pose(
					actor.body,
					actor.pose,
					s.time + i * 0.18,
					if i == 1 then "Joy" else "Greet",
					0,
					true
				)
			end
		else
			Morph.pose(s.hero, pose, s.car, s.time, true)
			Aura.draw(s, s.hero, s.car, app.p.settings)
		end
		if (s.last or -1) + 1 / 24 < s.time then
			Arena.animate(s, s.time)
			s.last = s.time
		end
		camera(app, s, dt)
	end
	local function display()
		if app.page == "Workbench" then
			return app.showroom
		end
		return app.stage3
	end
	function app.zoom(amount)
		local s = display()
		if s then
			s.zoom = math.clamp(s.zoom + amount, 0.71, 1.43)
		end
	end
	local spin, zoom = 0, 0
	function app.turnModel(dt)
		local s = display()
		if not app.padActive or not s or app.race then
			return
		end
		s.yaw += dt * 3 * spin
		app.zoom(-dt * zoom * 0.85)
	end
	local function reset()
		spin, zoom = 0, 0
		local s = display()
		if s then
			s.grab = nil
		end
	end
	UIS.WindowFocusReleased:Connect(reset)
	UIS.GamepadDisconnected:Connect(reset)
	UIS.InputBegan:Connect(function(io, processed)
		if processed or app.race then
			return
		end
		local t = io.UserInputType
		local s = display()
		if s and (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) then
			s.grab = io
			s.lastX = io.Position.X
		end
	end)
	UIS.InputEnded:Connect(function(io)
		if io.KeyCode == Enum.KeyCode.Thumbstick2 then
			reset()
		end
		local s = display()
		if s and s.grab == io then
			s.grab = nil
		end
	end)
	UIS.InputChanged:Connect(function(io)
		local s = display()
		if not s or app.race then
			return
		end
		local kind = io.UserInputType
		if kind == Enum.UserInputType.MouseWheel then
			app.zoom(-io.Position.Z * 0.12)
		elseif io.KeyCode == Enum.KeyCode.Thumbstick2 then
			spin = if math.abs(io.Position.X) > 0.14 then io.Position.X else 0
			zoom = if math.abs(io.Position.Y) > 0.14 then io.Position.Y else 0
		elseif s.grab and (io == s.grab or kind == Enum.UserInputType.MouseMovement) then
			s.yaw += (io.Position.X - s.lastX) * 0.011
			s.lastX = io.Position.X
		end
	end)
end
return Stage
