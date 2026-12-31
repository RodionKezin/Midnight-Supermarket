return function(T, test)
	local Z, S, use = T.Z, T.S, T.use
	local Router, Racing, Data = use(S.Router), use(S.Racing), use(S.Profile)
	local Wire, Race, Pilots = use(Z.Shared.Wire), use(Z.Shared.Race), use(Z.Shared.Pilots)
	test("event counters ignore duplicates, work across dropped frames and wrap at four", function()
		local w = Race.create({ course = "Crown", mode = "Cup", entries = { Pilots.entry(1, 1) }, countdown = 0 })
		local function read()
			return Wire.decode(Wire.encode(w), 1).cars[1].pulses
		end
		local previous = read()
		assert(not Wire.changed(nil, previous))
		for _, name in { "cells", "stunts", "blocks", "blasts" } do
			for n = 1, 5 do
				w.cars[1].stats[name] = n
				local current = read()
				assert(Wire.changed(previous, current) == name and not Wire.changed(current, current))
				previous = current
			end
		end
		w.cars[1].stats.blocks += 2
		assert(Wire.changed(previous, read()) == "blocks")
	end)
	test("frame with twelve drivers", function()
		local entries = {}
		for i = 1, 12 do
			entries[i] = Pilots.entry(i, 0.9)
		end
		local w = Race.create({ course = "Crown", mode = "Cup", entries = entries, countdown = 0 })
		for _ = 1, 120 do
			Race.step(w, 1 / 30)
		end
		w.cars[1].trick, w.cars[2].branch = true, true
		w.broken[2] = 10
		w.spec.objective = "skills"
		w.cars[1].stats.skills = 7
		local bytes = Wire.encode(w)
		local read = Wire.decode(bytes, 12)
		print("snapshot", buffer.len(bytes), "bytes")
		assert(read.cars[1].trick and read.cars[2].branch and read.broken == 2)
		assert(not Wire.decode(bytes, 11) and buffer.len(bytes) == 658)
		assert(read.cars[1].objective == 7 and not w.cars[1].objective)
		for i, c in w.cars do
			assert(math.abs(c.s - read.cars[i].s) < 0.01 and math.abs(c.x - read.cars[i].x) < 0.01)
			assert(c.place == read.cars[i].place)
		end
	end)
	test("lifecycle, wrong id, departure, single settlement", function()
		local frames, paid, summary = 0, 0, 0
		local app = Router.new(function(_, event)
			if event == "Results" then
				summary += 1
			end
		end)
		Racing.install(app, function()
			frames += 1
		end)
		app.reward = function()
			paid += 1
		end
		local function make(id)
			local p = Data.fresh()
			Data.starter(p, "Ignis")
			local user = { player = { DisplayName = "X" }, p = p, id = id, state = "Story" }
			app.players[user.player] = user
			return user
		end
		local a, b = make(100), make(101)
		app.handlers.Race(a, "Cup", "Fake")
		assert(not a.room)
		local room = app.start({ a, b }, { course = "Crown", mode = "Cup", laps = 1 })
		assert(a.state == "Race" and not app.start({ a }, { course = "Crown" }))
		local car = room.world.cars[1]
		app.control(a, 77, 1, 1, true)
		assert(car.driver.gas == 0)
		app.quit(b, true)
		assert(room.world.cars[2].out and not b.room)
		for _ = 1, 2400 do
			app.control(a, room.world.id, 1, 0, false)
			app.advance(1 / 30)
			if room.world.done then
				break
			end
		end
		assert(car.finish and frames > 10 and next(app.rooms) == nil)
		app.advance(0.1)
		assert(paid == 1 and summary == 1 and a.state == "Results")
		app.handlers.Return(a)
		assert(a.state == "Story")
	end)
end
