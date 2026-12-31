local Rating = require(script.Parent.Rating)
local Z = game:GetService("ReplicatedStorage").Z
local Rules = require(Z.Config.Rules)
local Courses = require(Z.Config.Courses)
local Ghost = require(Z.Shared.Ghost)
local Race = require(Z.Shared.Race)
local Pilots = require(Z.Shared.Pilots)
local Wire = require(Z.Shared.Wire)
local Analytics = require(script.Parent.Analytics)
local Racing = {}
function Racing.entry(u)
	local p = u.p
	local bond = p.beasts[p.beast]
	return {
		id = u.id,
		name = u.player.DisplayName,
		car = p.car,
		beast = p.beast,
		look = table.clone(p.look),
		formLimit = bond.form,
		talents = table.clone(bond.skills),
		motor = p.stats["motor_" .. p.car] or 0,
		assist = p.settings.assist,
		trust = bond.trust,
		rating = p.online.rating,
	}
end
function Racing.install(app, frame)
	local rooms = {}
	local serial = 0
	local instance = app.nonce or "test"
	local function join(u, room, index)
		u.room = room
		u.index = index
		u.home = if u.state == "Queue" then "Online" else u.state
		room.users[u] = index
		app.state(u, if index == 0 then "Watch" else "Race")
		app.send(u, "Start", room.world.spec, index)
		if room.world.mode == "Time" and index == 1 then
			local id = room.world.spec.course
			local record = u.p.ghosts[id]
			if record then
				app.send(u, "Ghost", room.world.id, record)
			end
		end
	end
	function app.start(users, options)
		local spec = table.clone(options)
		if not Courses.byId[spec.course] or #users == 0 or #users > Rules.MaxDrivers then
			return
		end
		local entries = {}
		for i, u in users do
			if u.room or u.p.beast == "" or app.players[u.player] ~= u then
				return
			end
			entries[i] = Racing.entry(u)
			if spec.mode == "Tutorial" or spec.mode == "Lab" then
				entries[i].formLimit = 4
				entries[i].trust = 100
			end
		end
		if spec.mode ~= "Ranked" then
			for i = 1, math.min(Rules.MaxDrivers - #users, spec.bots or 0) do
				table.insert(entries, Pilots.entry(i, spec.level, if i == 1 then spec.champion else nil))
			end
		end
		if not require(Z.Shared.Competition).prepare(spec, entries) then
			return nil
		end
		serial += 1
		spec.ticket = instance .. "_" .. serial
		spec.entries = entries
		spec.id = serial
		spec.countdown = spec.countdown or 5
		local room = { world = Race.create(spec), users = {}, delta = 0, net = 0 }
		if spec.mode == "Time" then
			room.world.record = { frames = {} }
		end
		rooms[serial] = room
		for i, u in users do
			join(u, room, i)
			Analytics.hit("start", spec.mode)
			Analytics.hit("course", spec.course)
			Analytics.hit("monster", u.p.beast)
		end
		return room
	end
	function app.handlers.Watch(u, id)
		if u.state ~= "Online" or u.room then
			return
		end
		local room = rooms[id]
		if not room or not room.world.spec.league or room.world.spec.mode == "Private" then
			return
		end
		join(u, room, 0)
	end
	local function detach(u)
		u.room.users[u] = nil
		u.room, u.index = nil, nil
	end
	local function settleDriver(u, w, c)
		if not c or c.settled then
			return nil, nil, nil
		end
		c.settled = true
		if c.finish then
			Analytics.hit("finish", w.mode)
		end
		local standing = Rating.result(u, w, c, false)
		local summary = if app.questResult then app.questResult(u, w, c) else nil
		local reward = if app.reward then app.reward(u, w, c) else nil
		return standing, summary, reward
	end
	function app.quit(u, disconnect)
		local room = u.room
		if not room then
			return
		end
		local c = room.world.cars[u.index]
		if c and not c.finish then
			c.out = true
			c.cutAt = room.world.now
			Rating.result(u, room.world, c, true)
		elseif c and c.finish then
			-- A driver can leave during the finish camera, before the other cars cross.
			-- Credit completed distance; a team or points win is unknown until settlement.
			Race.rank(room.world)
			c.early = room.world.mode == "Drift" or room.world.mode == "Teams"
			settleDriver(u, room.world, c)
		end
		detach(u)
		if not disconnect then
			app.state(u, u.home)
		end
	end
	function app.control(u, id, gas, steer, drift)
		local room = u.room
		if room and room.world.id == id and u.index > 0 then
			Race.control(room.world, room.world.cars[u.index], gas, steer, drift)
		end
	end
	local handlers = app.handlers
	function handlers.Drive(u, id, kind)
		local room = u.room
		if not room or room.world.id ~= id or u.state ~= "Race" then
			return
		end
		local ok, reason = Race.action(room.world, room.world.cars[u.index], kind)
		if ok and kind == "Evolve" then
			Analytics.hit("evolve", u.p.beast)
		end
		if not ok and reason then
			app.note(u, reason)
		end
	end
	function handlers.Tutorial(u)
		if u.state == "Story" or u.state == "Online" then
			app.start({ u }, { mode = "Tutorial", course = "Crown", bots = 1, level = 0.62, laps = 2 })
		end
	end
	function handlers.Race(u, mode, course)
		if (u.state ~= "Story" and u.state ~= "Online") or mode ~= "Cup" then
			return
		end
		app.start({ u }, { mode = mode, course = course, bots = 5, level = 0.76, laps = 2 })
	end
	function handlers.Leave(u)
		if u.state == "Queue" and app.dequeue then
			app.dequeue(u, false)
		else
			app.quit(u, false)
		end
	end
	function handlers.Return(u)
		if u.state == "Results" then
			app.state(u, u.home)
		end
	end
	local function settle(room)
		local w = room.world
		local rows = Race.results(w)
		for u, index in table.clone(room.users) do
			local c = w.cars[index]
			local standing, summary, reward = settleDriver(u, w, c)
			detach(u)
			u.lastSpec = w.spec
			u.watched = index == 0
			app.state(u, "Results")
			app.send(u, "Results", w.id, rows, index, w.mode, w.spec.course, summary, standing, reward)
		end
	end
	function app.advance(dt)
		if app.matchStep then
			app.matchStep(dt)
		end
		for id, room in rooms do
			local w = room.world
			local competing = false
			for _, index in room.users do
				if index > 0 then
					competing = true
					break
				end
			end
			if not competing then
				w.done = true
			end
			room.delta += math.min(dt, 0.25)
			while room.delta >= Rules.Step and not w.done do
				room.delta -= Rules.Step
				Race.step(w, Rules.Step)
				if w.record then
					Ghost.capture(w.record, w.cars[1], w.now)
				end
				room.net += Rules.Step
				if room.net >= Rules.Snapshot - 0.00001 or w.done then
					room.net = 0
					local b = Wire.encode(w)
					for u in room.users do
						frame(u, id, b)
					end
				end
			end
			if w.done then
				rooms[id] = nil
				settle(room)
			end
		end
	end
	app.rooms = rooms
end
return Racing
