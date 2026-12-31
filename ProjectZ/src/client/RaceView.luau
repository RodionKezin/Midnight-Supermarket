local Z = game:GetService("ReplicatedStorage").Z
local Track = require(Z.Shared.Track)
local Vehicle = require(Z.Shared.Vehicle)
local Wire = require(Z.Shared.Wire)
local G = require(Z.Shared.Geometry)
local Circuit = require(script.Parent.Circuit)
local Morph = require(script.Parent.Morph)
local Cache = require(script.Parent.FormCache)
local Replay = require(script.Parent.Replay)
local PaceCar = require(script.Parent.PaceCar)
local Book = require(Z.Config.Bestiary).byId
local RaceView = {}
local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local origin = V(0, 3200, 0)
local function pose(track, c)
	local offset = c.x
	local falling = if c.fall > 0 then (1.15 - c.fall) ^ 2 * 35 else 0
	return C(origin) * Track.frame(track, c.s, offset, c.h + c.bounce - falling + 0.13, c.branch)
end
local function camera(app, r, c, dt)
	local settings = app.p.settings
	local cam = workspace.CurrentCamera
	local view = r.angle
	local focus = pose(r.track, c)
	local rear = if view == 1 then 17 elseif view == 2 then 25 else 10
	local vertical = if view == 1 then 7.6 elseif view == 2 then 12 else 4.2
	local dest = focus * C(0, 3, 0)
	if c.fall > 0 then
		dest = dest * C(0, (1.15 - c.fall) ^ 2 * 35, 0)
	end
	local preview = Track.position(r.track, c.s + 34, c.x, 3 + c.h * 0.4, c.branch) + origin
	local heading = CFrame.lookAt(dest.Position, dest.Position:Lerp(preview, 0.66) + focus.LookVector * 17)
	local eye = heading * C(-c.yaw * 2.2, vertical - 2, rear + c.v * 0.018)
	local target = heading * C(0, -0.52, -11)
	local pan = 0
	if c.finish and settings.cuts then
		eye = dest * C(8, 1, -12)
		target = dest * C(0, -1, 0)
	elseif r.champion and r.now < -3.18 and settings.cuts then
		local rival = pose(r.track, r.cars[r.champion])
		local t = math.clamp((-r.now - 3.18) / (r.spec.countdown - 3.18), 0, 1)
		target = rival * C(0, 2.02, 0)
		eye = target * A(0, -0.25 - 0.88 * t, 0) * C(0, 2.8 + t, -(if app.vertical then 17 else 11.4))
		pan = if app.vertical
			then 0
			else math.atan(0.24 * math.min(2.45, cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1)))
	elseif r.now < -2.65 and settings.cuts then
		local alpha = math.clamp((-r.now - 2.65) / 2.4, 0, 1)
		eye = dest * C(math.sin(alpha * 2.9) * 14, 4 + alpha * 6, math.cos(alpha * 2.9) * 18)
		target = dest
	elseif c.anim > 0 and settings.cuts then
		local reveal = math.sin(math.pi * math.min(c.anim, 1))
		local z = c.form == 4
		eye = eye
			* C(
				reveal * (if z then 7 else 4.5),
				reveal * (if z then 1.7 else 0.55),
				reveal * (if z then 3 else -1.1)
			)
		target = target * C(0, reveal * (if z then 2.8 else 0.8), reveal * 7.4)
	end
	local goal = CFrame.lookAt(eye.Position, target.Position) * A(0, pan, 0)
	if settings.shake and c.impact > 0 then
		goal *= A(0.009 * math.sin(r.now * 85), 0, 0.021 * math.cos(r.now * 74))
	end
	local damping = 1 - math.exp(-dt * 15)
	if not r.camera or (r.camera.Position - goal.Position).Magnitude > 60 then
		r.camera = goal
	end
	r.camera = r.camera:Lerp(goal, damping)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = r.camera
	cam.Focus = dest
	local fov = 66 + math.min(12, c.v * 0.09) + (if c.boost > 0 then 6 else 0)
	cam.FieldOfView += (fov - cam.FieldOfView) * damping
end
local function applyFrame(app, r, snapshot)
	if snapshot.time <= r.last then
		return
	end
	r.last = snapshot.time
	r.now = snapshot.time
	r.brokenMask = snapshot.broken
	r.world.weather = if snapshot.weather == 1 then r.track.config.weather else "Clear"
	for i, authority in snapshot.cars do
		local car = r.cars[i]
		local ds, dx = car.s - authority.s, car.x - authority.x
		local shownS, shownX = car.shownS, car.shownX
		local cue = Wire.changed(car.pulses, authority.pulses)
		if cue then
			car.cue, car.cueTime = cue, snapshot.time
			if i == r.view then
				app.cue(cue)
			end
		end
		for k, v in authority do
			car[k] = v
		end
		car.sail = car.form == 4 and Book[car.entry.beast].motion == "sail"
		car.shownS = if math.abs(ds) < 30 then shownS else car.s
		car.shownX = if math.abs(dx) < 12 then shownX else car.x
	end
end
local function smooth(r, c, i, dt)
	local alpha = 1 - math.exp(-dt * (if i == r.index then 19 else 12))
	local oldS, oldX = c.s, c.x
	c.anim = math.max(0, c.anim - dt)
	if r.now >= 0 and r.now - r.last < 0.32 and not c.finish and not c.out then
		if i == r.index then
			Vehicle.step(r.track, c, dt, r.now, r.world)
		elseif c.fall <= 0 then
			c.s += c.v * dt * math.cos(c.yaw)
			c.x += c.side * dt
			if c.h > 0 then
				c.vy -= (if c.sail then 46 else 74) * dt
				c.h = math.max(0, c.h + c.vy * dt)
			end
		end
	end
	c.shownS += (c.s - oldS) + (oldS - c.shownS) * alpha
	c.shownX += (c.x - oldX) + (oldX - c.shownX) * alpha
end
function RaceView.install(app)
	local function freeRoute()
		if app.savedRoute then
			app.savedRoute.model:Destroy()
			app.savedRoute = nil
		end
	end
	function app.closeRace()
		if app.state ~= "Results" then
			freeRoute()
		end
		if not app.race then
			return
		end
		if app.state == "Results" and not app.race.play then
			app.replayTape = Replay.finish(app.race)
		end
		PaceCar.clear(app.race)
		Cache.clear(app.race)
		if app.state == "Results" and app.race.quality > 1 then
			freeRoute()
			app.savedRoute = app.race.circuit
			app.savedRoute.model.Parent = nil
		end
		app.race.model:Destroy()
		app.race = nil
		app.clearInput()
	end
	function app.events.Ghost(id, record)
		local r = app.race
		if r and r.spec.id == id and type(record) == "table" then
			PaceCar.attach(r, record)
		end
	end
	function app.events.Start(spec, index, clip)
		app.closeRace()
		if not clip then
			app.replayTape = nil
		end
		app.leagueRace = spec.league
		app.grid = spec.entries
		local track = Track.get(spec.course)
		local model = G.group(nil, "ZCircuit")
		local quality = app.p.settings.quality
		local r = {
			spec = spec,
			model = model,
			index = index,
			view = math.max(index, 1),
			track = track,
			angle = 1,
			cars = {},
			rigs = {},
			quality = quality,
			bank = Cache.new(quality),
			now = -spec.countdown,
			last = -math.huge,
			brokenMask = 0,
			inputTime = 0,
			world = { broken = {}, normal = spec.mode == "Ranked", weather = "Clear" },
		}
		app.race = r
		if clip then
			Replay.start(r, clip)
		else
			r.capture = { head = 0, filled = 0 }
		end
		for i, entry in spec.entries do
			if entry.champion then
				r.champion = i
			end
			local car = Vehicle.create(entry, i)
			car.shownS, car.shownX = car.s, car.x
			r.cars[i] = car
			Cache.select(r, i, 1, pose(track, car))
		end
		local saved = app.savedRoute
		if saved and saved.track == track and saved.quality == quality then
			r.circuit = saved
			saved.model.Parent = model
			app.savedRoute = nil
			Circuit.update(saved, r.now, 0, 1)
		else
			freeRoute()
			r.circuit = Circuit.build(model, track, origin, quality)
			r.circuit.quality = quality
		end
		model.Parent = workspace
		app.draw()
	end
	function app.playReplay()
		local clip = app.replayTape
		if not clip or app.state ~= "Results" or not app.results or clip.spec.id ~= app.results.id then
			return
		end
		app.clearStage()
		app.page, app.modal = "Replay", true
		app.events.Start(clip.spec, 0, clip)
	end
	Z:WaitForChild("Frame").OnClientEvent:Connect(function(id, bytes)
		local r = app.race
		if not r or r.play or id ~= r.spec.id then
			return
		end
		local decoded = Wire.decode(bytes, #r.cars)
		if decoded then
			Replay.record(r, decoded, bytes)
			applyFrame(app, r, decoded)
		end
	end)
	function app.nextCamera(delta)
		local r = app.race
		if not r then
			return
		end
		if r.index > 0 and not r.cars[r.index].out and not r.cars[r.index].finish then
			return
		end
		for j = 1, #r.cars do
			local i = (r.view + j * delta - 1) % #r.cars + 1
			if not r.cars[i].out then
				r.view = i
				r.camera = nil
				return
			end
		end
	end
	function app.raceStep(dt)
		local r = app.race
		dt = math.min(0.08, dt)
		if r.play then
			Replay.step(r, dt)
		else
			r.now += dt
			Cache.warm(r, dt)
		end
		if r.cars[r.view].out then
			app.nextCamera(1)
		end
		if r.index > 0 and not r.cars[r.index].out and not r.cars[r.index].finish then
			r.cars[r.index].driver = app.axes(r, dt)
		end
		local c = r.cars[r.view]
		for i, car in r.cars do
			if not r.play then
				smooth(r, car, i, dt)
			end
			local s, x = car.s, car.x
			car.s, car.x = car.shownS, car.shownX
			local cf = pose(r.track, car) * A(0, -car.yaw, 0) * A(car.pitch, 0, car.roll)
			if car.trick and car.h > 0 then
				cf *= A(0, math.pi * 2 * math.clamp((car.air - (car.trickAt or 0.15)) / 0.56, 0, 1), 0)
			end
			local dist = math.abs(car.shownS - c.shownS) % r.track.length
			local nearby = math.min(dist, r.track.length - dist) < (if r.quality == 1 then 78 else 120)
			local rig = r.rigs[i]
			if car.out then
				if rig.model.Parent then
					rig.model.Parent = nil
				end
			elseif nearby or not rig.last or math.abs(r.now - rig.last) > 0.09 then
				rig = Cache.select(r, i, car.form, cf)
				if not rig.model.Parent then
					rig.model.Parent = r.model
				end
				Morph.pose(rig, cf, car, r.now, nearby)
				rig.last = r.now
			end
			if i == r.view then
				camera(app, r, car, dt)
			end
			car.s, car.x = s, x
		end
		PaceCar.draw(r)
		Circuit.update(r.circuit, r.now, r.brokenMask, c.lap)
		if app.raceHUD then
			app.raceHUD(r, c)
		end
	end
end
return RaceView
