return function(T, test)
	local use, Z = T.use, T.Z
	local Race, Track, Pilots, Vehicle, CP =
		use(Z.Shared.Race),
		use(Z.Shared.Track),
		use(Z.Shared.Pilots),
		use(Z.Shared.Vehicle),
		use(Z.Shared.Checkpoints)
	local function world(n)
		local entries = {}
		for i = 1, n do
			entries[i] = Pilots.entry(i, 0.89)
		end
		return Race.create({ id = 1, mode = "Cup", course = "Crown", entries = entries, countdown = 1, laps = 2 })
	end
	for _, spec in use(Z.Config.Courses).list do
		test(spec.id .. " continuity and AI", function()
			local track = Track.get(spec.id)
			local peak = Track.verify(track)
			local w = world(7)
			w.track = track
			for _ = 1, 30 * 180 do
				Race.step(w, 1 / 30)
				if w.done then
					break
				end
			end
			assert(w.done)
			local results = Race.results(w)
			local crashes = 0
			for i, c in w.order do
				assert(
					c.gates == spec.gates * 2 and c.finish and c.lap == 2,
					spec.id .. "/" .. c.index .. " stuck " .. c.s
				)
				if i > 1 then
					assert(c.finish >= results[i - 1].finish)
				end
				crashes += c.stats.crashes
			end
			print(
				spec.id,
				math.floor(track.length),
				"studs",
				math.floor(peak * 100) .. "% radius",
				math.floor(results[1].finish),
				math.floor(w.now),
				"s",
				crashes,
				"crashes"
			)
		end)
	end
	test("gate skip and photo finish", function()
		local w = world(1)
		local c = w.cars[1]
		local t = w.track
		assert(not CP.advance(t, c, -10, t.length, 1 / 30, 1, 1))
		assert(not CP.advance(t, c, t.gates[2] - 1, t.gates[2] + 1, 1 / 30, 1, 1))
		for i, g in t.gates do
			assert(CP.advance(t, c, g - 1, g + 1, 0.02, i, 1))
		end
		assert(c.gates == #t.gates and math.abs(c.finish - (#t.gates - 0.01)) < 0.0001)
		assert(not CP.advance(t, c, 0, 1, 0.03, 1, 1))
	end)
	test("perfect start, slipstream, recovery and input expiry", function()
		local w = world(2)
		local c, r = w.cars[1], w.cars[2]
		c.entry.bot, r.entry.bot = nil, nil
		w.now = -0.25
		Race.control(w, c, 1, 0, false)
		for _ = 1, 10 do
			Race.step(w, 1 / 30)
		end
		assert(c.stats.perfect == 1)
		c.s, c.x, c.v, r.s, r.x, r.v = 0, 0, 61, 14, 0, 60
		Race.step(w, 1 / 30)
		assert(c.draft and c.stats.slip > 0)
		c.s, c.x = w.track.length * 0.17, w.track.width
		Race.step(w, 1 / 30)
		assert(c.fall > 0)
		for _ = 1, 40 do
			Race.step(w, 1 / 30)
		end
		assert(c.fall == 0 and c.s < 20 and c.driver.gas == 0)
	end)
	test("drift, handbrake, tricks, nitro and landing", function()
		local w = world(1)
		local c = w.cars[1]
		c.v = 72
		for i = 1, 34 do
			c.driver = { gas = 1, steer = if i < 13 then 0.4 else -0.5, drift = true }
			Vehicle.step(w.track, c, 1 / 30, i / 30, w)
		end
		c.driver = { gas = 1, steer = 0, drift = false }
		Vehicle.step(w.track, c, 1 / 30, 2, w)
		assert(c.stats.drift > 1 and c.boost > 0 and not Vehicle.action(c, "Trick"))
		c.h, c.vy = 2, 15
		assert(Vehicle.action(c, "Trick"))
		for i = 1, 21 do
			Vehicle.step(w.track, c, 1 / 30, 2 + i / 30, w)
		end
		assert(c.stats.stunts == 1 and c.h == 0)
		c.boost = 0
		assert(Vehicle.action(c, "Boost") and not Vehicle.action(c, "Boost"))
	end)
end
