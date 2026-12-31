return function(t, test)
	local z, use = t.Z, t.use
	local pilots = use(z.Shared.Pilots)
	local race = use(z.Shared.Race)
	local rivals = use(z.Config.Rivals)
	local chapters = use(z.Config.Chapters)
	local function duel(id, driver)
		local spec
		for _, q in chapters.list do
			if q.champion == id then
				spec = {
					id = 26,
					mode = "Story",
					course = q.course,
					countdown = 0,
					laps = q.laps,
					entries = { driver, pilots.entry(1, q.level, id) },
				}
			end
		end
		assert(spec)
		driver.bot = nil
		driver.formLimit = 3
		return race.create(spec)
	end
	local function drive(w, active)
		local c = w.cars[1]
		for i = 1, 4800 do
			race.control(w, c, 1, 0, false)
			if active and i % 36 == 0 then
				if not race.action(w, c, "Evolve") then
					race.action(w, c, "Boost")
				end
			end
			race.step(w, 1 / 30)
			if w.done then
				break
			end
		end
		assert(w.done and c.finish and w.cars[2].finish)
	end
	test("Runo chains drift releases and Rei keeps a defensive third form", function()
		local w = duel("Runo", pilots.entry(1, 1))
		drive(w, true)
		local driver = w.cars[2]
		assert(driver.entry.beast == "Voltar" and driver.entry.car == "Flash")
		assert(driver.stats.drift >= 2 and driver.stats.highForm == 2 and driver.stats.powers > 0)
		local volcanic = duel("Rei", pilots.entry(1, 1))
		drive(volcanic, false)
		local boss = volcanic.cars[2]
		assert(boss.entry.beast == "Obrix" and boss.entry.car == "Cairn")
		assert(boss.stats.highForm == 3 and boss.stats.powers > 0 and boss.stats.drift == 0)
		assert(boss.place == 1)
		assert(duel("Rei", pilots.entry(1, 1)).cars[2].entry.style ~= driver.entry.style)
	end)
	test("each starter can beat the volcanic champion using only legal player inputs", function()
		for n = 1, 3 do
			local w = duel("Rei", pilots.entry(n, 1))
			drive(w, true)
			local c = w.cars[1]
			assert(c.place == 1 and c.stats.highForm == 3, c.entry.beast)
		end
	end)
	test("champion's grid and camera work with or without cinematic cuts", function()
		local d = require("./Display")()
		local app = d.app
		local p = use(t.S.Profile).fresh()
		use(t.S.Profile).starter(p, "Ignis")
		for _, id in { "Runo", "Rei" } do
			local w = duel(id, pilots.entry(1, 1))
			w.spec.countdown = 5
			app.events.Sync(p, "Race", true)
			app.events.Start(w.spec, 1)
			assert(app.race.champion == 2 and rivals[id].beast == app.race.cars[2].entry.beast)
			app.raceStep(0.02)
			local cf = app.race.camera
			p.settings.cuts = false
			app.race.camera = nil
			app.raceStep(0.02)
			assert((cf.Position - app.race.camera.Position).Magnitude > 6)
			p.settings.cuts = true
		end
	end)
end
