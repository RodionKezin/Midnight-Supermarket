return function(T, test)
	local S, Z, use = T.S, T.Z, T.use
	local P, Progress, Dev = use(S.Profile), use(S.Progression), use(Z.Shared.Development)
	local Race, Pilots, Evo = use(Z.Shared.Race), use(Z.Shared.Pilots), use(Z.Shared.Evolution)
	local Racing, Router, Inventory = use(S.Racing), use(S.Router), use(S.Inventory)
	local function profile(beast)
		local p = P.fresh()
		assert(P.starter(p, beast or "Ignis"))
		return p
	end
	local serial = 0
	local function complete(p, mode)
		serial += 1
		local e = Racing.entry({ id = 1, p = p, player = { DisplayName = "Driver" } })
		local w = Race.create({
			id = serial,
			ticket = "test_" .. serial,
			course = "Crown",
			mode = mode or "Cup",
			laps = 2,
			countdown = 0,
			entries = { e, Pilots.entry(1, 0.73), Pilots.entry(2, 0.75) },
		})
		local c = w.cars[1]
		c.s, c.lap, c.gates = w.track.length * 2, 2, #w.track.gates * 2
		c.finish, c.bestLap, c.place, c.mastery[1] = 61, 29, 1, 61
		w.now, w.done = 61, true
		return w, c
	end
	test("finish from physics to results and reload without trusting client amounts", function()
		local u = { id = 1, p = profile(), state = "Online", player = { DisplayName = "RealDriver" } }
		local receipt
		local app = Router.new(function(_, action, ...)
			if action == "Results" then
				receipt = select(8, ...)
			end
		end)
		app.players[u.player] = u
		Racing.install(app, function() end)
		Progress.install(app)
		app.handlers.Race(u, "Cup", "Crown")
		local w = u.room.world
		local c = w.cars[1]
		c.entry.style, c.entry.level = 1, 0.95
		for _ = 1, 30 * 160 do
			if w.now >= -0.28 then
				Pilots.control(w.track, c, w, w.now)
				app.control(u, w.id, c.driver.gas, c.driver.steer, c.driver.drift)
			end
			app.advance(1 / 30)
			if w.done then
				break
			end
		end
		assert(w.done and c.finish and u.state == "Results")
		assert(receipt and receipt.earned.coins > 0 and receipt.bestLap > 0)
		local loaded = P.read(u.p)
		assert(loaded.beasts.Ignis.form == 2 and loaded.cars.Arrow > 0)
		assert(loaded.stats.races == 1 and loaded.achievements.Start and loaded.reputation.Capital > 0)
		local balance = loaded.wallet.coins
		c.paid = false
		assert(not Progress.reward(loaded, w, c) and balance == loaded.wallet.coins)
	end)
	test("finish survives a disconnect during the podium wait", function()
		local app = Router.new(function() end)
		Racing.install(app, function() end)
		Progress.install(app)
		local function player(i)
			local u = { state = "Online", p = profile(), id = i, player = { DisplayName = "Pilot" .. i } }
			app.players[u.player] = u
			return u
		end
		local a, b = player(1), player(2)
		local w = app.start(
			{ a, b },
			{ mode = "Cup", league = true, course = "Crown", laps = 1, countdown = 0.1 }
		).world
		for _ = 1, 2400 do
			app.control(a, w.id, 1, 0, false)
			app.advance(1 / 30)
			if w.cars[1].finish then
				break
			end
		end
		assert(not w.done and w.cars[1].finish)
		app.quit(a, true)
		assert(a.p.stats.races == 1 and a.p.online.wins == 1 and a.p.stats.wins == 1)
		local final = a.p.wallet.coins
		app.quit(a, true)
		for _ = 1, 35 do
			app.advance(1)
		end
		assert(final == a.p.wallet.coins)
		app.quit(b, true)
		assert(not b.p.stats.wins and not b.p.stats.races)
	end)
	test("gate count, distance, dropout and time validation", function()
		local p = profile()
		for _, f in
			{
				function(c)
					c.finish = nil
				end,
				function(c)
					c.finish = 0.1
				end,
				function(c)
					c.out = true
				end,
				function(c)
					c.gates -= 1
				end,
				function(c)
					c.lap = 1
				end,
				function(c)
					c.s = 5
				end,
				function(c)
					c.entry.beast = "Cryon"
				end,
				function(c)
					c.entry.bot = "fake"
				end,
			}
		do
			local w, c = complete(p)
			f(c)
			assert(not Progress.reward(p, w, c))
		end
		assert(p.wallet.coins == 250 and not p.stats.races)
	end)
	test("independent story and online evolution, failed trial then awakening", function()
		for _, mode in { "Online", "Story" } do
			local p = profile("Voltar")
			local u = { state = mode, p = p }
			local app = Router.new(function() end)
			Inventory.install(app)
			Progress.install(app)
			local start
			function app.start(_, spec)
				start = spec
			end
			app.handlers.Trial(u)
			assert(not start)
			for i = 1, 5 do
				local w, c = complete(p, "Cup")
				w.spec.league = mode == "Online"
				assert(Progress.reward(p, w, c))
				assert(p.beasts.Voltar.form == (if i < 3 then 2 else 3))
				if i == 2 then
					assert(Dev.count(p.beasts) == 2)
				end
			end
			assert(Dev.count(p.beasts) == 3)
			assert(not Progress.mutate(p, "Awaken"))
			app.handlers.Trial(u)
			assert(start and start.mode == "Trial" and start.trial == p.beast)
			local bad, slow = complete(p, "Trial")
			bad.spec.trial = p.beast
			assert(not Progress.reward(p, bad, slow).passed and not p.beasts.Voltar.trial)
			local w, c = complete(p, "Trial")
			w.spec.trial = p.beast
			c.stats.combo = 3
			assert(Progress.reward(p, w, c).passed)
			u.p = P.read(p)
			app.handlers.Awaken(u)
			assert(u.p.beasts.Voltar.form == 4 and u.p.achievements.Echo)
			local seals = u.p.wallet.seals
			app.handlers.Awaken(u)
			assert(u.p.wallet.seals == seals and u.p.story.step == 1)
		end
	end)
	test("every personal trial is reachable with driving inputs and the granted chassis", function()
		local book = use(Z.Config.Bestiary).list
		assert(#book == 6)
		for i, item in book do
			local p = profile()
			p.stats.races = 10
			Progress.update(p)
			assert(Dev.count(p.beasts) == 6)
			p.beast = item.id
			p.beasts[item.id].form = 3
			p.beasts[item.id].trust = 6
			local u = { p = p, state = "Story" }
			local app = Router.new(function() end)
			local spec
			Progress.install(app)
			function app.start(_, options)
				spec = options
			end
			app.handlers.Trial(u)
			assert(spec and spec.trial == item.id)
			spec.entries = { Pilots.entry(1, 0.96) }
			local driver = spec.entries[1]
			driver.bot = nil
			driver.beast = item.id
			driver.car = p.car
			driver.formLimit = 3
			driver.style = 5
			for j = 1, spec.bots do
				table.insert(spec.entries, Pilots.entry(j + 1, spec.level))
			end
			spec.countdown = 0
			spec.ticket = "goal_" .. i
			local w = Race.create(spec)
			local c = w.cars[1]
			for _ = 1, 5400 do
				Pilots.control(w.track, c, w, w.now)
				Race.control(w, c, c.driver.gas, c.driver.steer, c.driver.drift)
				if c.v > 35 then
					Race.action(w, c, "Power")
				end
				Race.step(w, 1 / 30)
				if w.done then
					break
				end
			end
			local report = Progress.reward(p, w, c)
			assert(report and report.passed, item.id .. "/" .. item.trial .. "=" .. c.stats[item.trial])
			assert(Progress.mutate(p, "Awaken"))
			assert(P.read(p).beasts[item.id].form == 4)
		end
	end)
	test("only initial tutorial pays and temporary forms grant no mastery", function()
		local p = profile()
		for i = 1, 2 do
			local w, c = complete(p, "Tutorial")
			local r = Progress.reward(p, w, c)
			assert(r and p.wallet.coins == 300 and p.beasts.Ignis.form == 1 and not p.stats.races)
		end
	end)
	test("skills enforce prerequisites and reversible crystal cost", function()
		local p = profile()
		local function learn(id)
			return Progress.mutate(p, "Skill", id)
		end
		assert(not learn("tech"))
		p.beasts.Ignis.xp = 3000
		p.wallet.crystals = 9
		assert(not learn("relay") and not learn("focus") and not learn("bad"))
		assert(learn("energy") and learn("energy") and not learn("energy"))
		assert(learn("focus") and learn("tech") and learn("relay") and learn("launch"))
		assert(not learn("drift") and p.wallet.crystals == 3)
		assert(Progress.mutate(p, "Reset") and p.wallet.crystals == 9)
		assert(not Progress.mutate(p, "Reset") and p.wallet.crystals == 9)
	end)
	test("upgrades, public titles and normalized technology", function()
		local p = profile("Cryon")
		assert(not Progress.mutate(p, "Upgrade"))
		assert(not Progress.mutate(p, "Title", "Start"))
		for _ = 1, 5 do
			local w, c = complete(p)
			assert(Progress.reward(p, w, c))
		end
		assert(Progress.mutate(p, "Title", "Start") and p.title ~= "")
		assert(Progress.mutate(p, "Upgrade"))
		assert(Progress.mutate(p, "Skill", "launch"))
		local _, normal = complete(p)
		local _, tuned = complete(p)
		Evo.step({ normal = true, now = 2 }, normal, 0.3)
		Evo.step({ normal = false, now = 2 }, tuned, 0.3)
		assert(normal.accel == 1 and tuned.accel > 1 and p.stats.motor_Glacier == 1)
		local app = Router.new(function() end)
		Inventory.install(app)
		Progress.install(app)
		app.handlers.Upgrade({ p = p, state = "Race" })
		assert(p.stats.motor_Glacier == 1)
	end)
	test("corrupt equipment or unpaid upgrades cannot be reloaded", function()
		for _, breakIt in
			{
				function(p)
					p.beasts.Ignis.skills.energy = 2
				end,
				function(p)
					p.stats.motor_Arrow = 4
				end,
				function(p)
					p.beasts.Bad = P.bond()
				end,
				function(p)
					p.cars.NoCar = 0
				end,
				function(p)
					p.look.paint = "paint1"
				end,
				function(p)
					p.keys.Impostor = "X"
				end,
			}
		do
			local p = profile()
			breakIt(p)
			assert(not pcall(P.read, p))
		end
	end)
	test("score and title table refer to reachable statistics", function()
		local medals = use(Z.Config.Milestones)
		assert(#medals.list >= 20)
		for _, a in medals.list do
			assert(medals.byId[a.id] == a and a.threshold > 0 and next(a.reward))
		end
		local p = profile()
		local base = Dev.score(p)
		local w, c = complete(p, "Time")
		assert(Progress.reward(p, w, c).pb == 61000 and p.records.Crown == 61000)
		assert(Dev.score(p) > base)
		local w2, c2 = complete(p, "Time")
		c2.finish = 68
		assert(not Progress.reward(p, w2, c2).pb)
		assert(p.records.Crown == 61000)
		local bal = p.wallet.coins
		Progress.update(p)
		assert(bal == p.wallet.coins)
	end)
end
