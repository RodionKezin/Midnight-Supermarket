return function(_, test)
	local D = require("./Display")()
	local app, T, click = D.app, D.T, D.click
	local Data = T.use(T.S.Profile)
	local p = Data.fresh()
	test("load, intro, choice and settings", function()
		app.events.Sync(p, "Menu", true)
		assert(app.stage3 and #app.stage3.runners >= 2)
		app.stageStep(1 / 60)
		click("STORY MODE")
		D.flush()
		assert(D.calls[1][1] == "Mode" and D.calls[1][2] == "Story")
		app.events.Sync(p, "Starter", true)
		click("Далее")
		app.stageStep(0.1)
		click("Пропустить")
		click("›")
		click("Z")
		assert(app.stage3.form == 4 and app.stage3.car.entry.beast == "Cryon")
		click("Выбрать   /   Крион")
		assert(D.calls[2][1] == "Starter" and D.calls[2][2] == "Cryon")
		Data.starter(p, "Cryon")
		app.events.Sync(p, "Menu", true)
		for _, title in { "SETTINGS", "CREDITS", "PROFILE", "MONSTER COLLECTION" } do
			click(title)
			if title == "SETTINGS" then
				click("Пилот")
				click("Клавиши")
				click("Мир и звук")
				click("+")
				assert(D.calls[#D.calls][1] == "Setting")
			end
			click("Назад")
		end
	end)
	test("career tabs, talent input, evolution challenge and payout", function()
		local data = Data.copy(p)
		data.achievements.Start = true
		local b = data.beasts.Cryon
		b.form, b.trust, b.xp = 3, 6, 460
		app.events.Sync(data, "Menu", true)
		click("PROFILE")
		click("Медали")
		click("Титул")
		assert(D.calls[#D.calls][1] == "Title" and D.calls[#D.calls][2] == "Start")
		for _ = 1, 5 do
			click("›")
		end
		click("Запасы")
		click("Рекорды")
		click("Назад")
		click("MONSTER COLLECTION")
		click("Формы и навыки")
		click("Навыки")
		click("energy")
		assert(D.calls[#D.calls][1] == "Skill" and D.calls[#D.calls][2] == "energy")
		click("Формы")
		click("Испытание Z")
		assert(D.calls[#D.calls][1] == "Trial")
		b.trial = true
		app.events.Sync(data, "Menu", true)
		click("Пробудить Z  •  2 печати и 2 кристалла")
		assert(D.calls[#D.calls][1] == "Awaken")
		app.events.Sync(data, "Results", true)
		app.events.Results(88, { { name = "Finisher", index = 1, finish = 53 } }, 1, "Time", "Crown", nil, nil, {
			earned = { xp = 30, coins = 150 },
			badges = { "Пилот" },
			unlocked = { "Крион" },
			pb = 53000,
		})
		click("Награды   +150")
		click("К результатам")
		click("Вернуться")
		assert(D.calls[#D.calls][1] == "Return")
	end)
	test("landscape and portrait dashboards", function()
		app.events.Sync(p, "Race", true)
		local entry = T.use(T.Z.Shared.Pilots).entry(1, 1)
		local spec =
			{ id = 22, entries = { entry }, laps = 2, mode = "Tutorial", course = "Crown", countdown = 4 }
		app.events.Start(spec, 1)
		app.raceStep(0.016)
		app.vertical = true
		app.touchScreen = true
		app.w, app.h = 760, 1230
		app.draw()
		app.raceStep(0.016)
		assert(app.content:FindFirstChild("Газ", true))
		local w = T.use(T.Z.Shared.Race).create(spec)
		w.now = 16
		w.cars[1].form = 4
		local bytes = T.use(T.Z.Shared.Wire).encode(w)
		T.Z.Frame.OnClientEvent:fire(22, bytes)
		app.raceStep(0.016)
		assert(app.race.rigs[1].form == 4)
		click("Выйти")
		click("Подтвердить")
		assert(D.calls[#D.calls][1] == "Leave")
		app.events.Sync(p, "Results", true)
		app.events.Results(22, { { name = "Pilot", index = 1, finish = 21 } }, 1, "Cup", "Crown")
		click("Вернуться")
		assert(not app.race)
	end)

	test("prewarm, articulated transformations, bounded spares and release", function()
		local pilots = T.use(T.Z.Shared.Pilots)
		local list = {}
		for i = 1, 6 do
			list[i] = pilots.entry(i, 1)
		end
		local spec = { id = 34, mode = "Cup", entries = list, course = "Crown", laps = 2, countdown = 5 }
		T.use(T.C.Effects).install(app)
		app.events.Sync(p, "Race", true)
		app.events.Start(spec, 1)
		local race = app.race
		local function frame()
			app.raceStep(0.05)
			app.effects(0.05)
		end
		for _ = 1, 22 do
			frame()
		end
		local bank = race.bank
		local basic = race.rigs[1]
		local mega, giga, z = bank.own[2], bank.own[3], bank.own[4]
		assert(mega and giga and z and not mega.model.Parent and not z.model.Parent)
		local car = race.cars[1]
		for i = 1, #list do
			race.cars[i].form = 2
			race.cars[i].anim = 0.96
		end
		frame()
		assert(#bank.rivals <= bank.limit and not basic.model.Parent)
		assert(race.rigs[1] == mega and #mega.panels == 2)
		local folded = mega.panels[1].model.PrimaryPart.CFrame
		car.anim = 0.52
		frame()
		local parts = race.shards
		assert(mega.panels[1].model.PrimaryPart.CFrame ~= folded and #parts == 12 and race.lit)
		car.form, car.anim = 3, 0.72
		frame()
		assert(race.rigs[1] == giga and #giga.panels == 2 and race.shards == parts)
		p.settings.flash = false
		car.form, car.anim = 4, 0.8
		frame()
		assert(race.rigs[1] == z and not race.lit and z.actor.role == "Z")
		for _, part in parts do
			assert(part.Transparency == 1)
		end
		p.settings.flash = true
		car.form, car.anim = 1, 0
		frame()
		assert(race.rigs[1] == basic and basic.model.Parent == race.model)
		app.events.Sync(p, "Menu", true)
		assert(not app.race and not app.savedRoute and next(bank.own) == nil and #bank.rivals == 0)
		for _, rig in { basic, mega, giga, z } do
			assert(not pcall(function()
				rig.model:GetChildren()
			end))
		end
	end)
	test("personal ghost stays cosmetic and disappears at overlapping positions", function()
		local ghost = T.use(T.Z.Shared.Ghost)
		local v = T.use(T.Z.Shared.Vehicle)
		local e = T.use(T.Z.Shared.Pilots).entry(2, 0.8)
		local c, tape = v.create(e, 1), { frames = {} }
		for i = 0, 30 do
			c.s = i * 14
			c.x = 8
			if i == 30 then
				c.finish = 6
			end
			ghost.capture(tape, c, i * 0.2)
		end
		app.events.Sync(p, "Race", true)
		app.events.Start(
			{ id = 31, mode = "Time", course = "Crown", entries = { e }, laps = 1, countdown = 2 },
			1
		)
		app.events.Ghost(31, ghost.pack(tape, c))
		local r = app.race
		r.now = 2
		app.raceStep(0.012)
		assert(r.pace.actor.model.Parent and #r.cars == 1 and #r.rigs == 1)
		r.cars[1].s, r.cars[1].x = 141, 8
		app.raceStep(0.012)
		assert(not r.pace.actor.model.Parent)
		app.events.Sync(p, "Results", true)
		assert(not app.race)
	end)

	test("bounded finish replay, no steering commands and no second payout", function()
		local pilot = T.use(T.Z.Shared.Pilots)
		local spec = {
			id = 97,
			mode = "Cup",
			course = "Ember",
			laps = 2,
			countdown = 1,
			entries = {
				pilot.entry(1, 1),
				pilot.entry(2, 1),
			},
		}
		local w = T.use(T.Z.Shared.Race).create(spec)
		local wire = T.use(T.Z.Shared.Wire)
		app.events.Sync(p, "Race", true)
		app.events.Start(spec, 1)
		local original = app.race.circuit
		for i = 1, 140 do
			w.now = 42 + i / 10
			w.cars[1].s = 3800 + i * 9
			w.cars[2].s = w.cars[1].s - 7
			if i == 79 then
				w.cars[1].form = 2
			end
			if i == 100 then
				w.cars[1].finish = w.now
			end
			if i == 101 then
				w.cars[2].finish = w.now
			end
			T.Z.Frame.OnClientEvent:fire(spec.id, wire.encode(w))
		end
		app.events.Sync(p, "Results", true)
		app.events.Results(
			spec.id,
			{ { name = "A", index = 1, finish = 52 }, { name = "B", index = 2, finish = 52.1 } },
			1,
			"Cup",
			"Ember"
		)
		local n = #D.calls
		local frames = app.replayTape.frames
		assert(#frames == 82 and frames[#frames].time < 53 and frames[1].time > 44)
		click("Повтор")
		local r = app.race
		assert(r.play and r.index == 0 and not app.stage3)
		assert(r.circuit == original and not app.savedRoute)
		app.raceStep(0.05)
		click("Пауза")
		local t = r.now
		app.raceStep(0.06)
		assert(r.now == t and r.play.paused)
		click("0,65×")
		click("Пуск")
		click("Пилот")
		click("Ракурс")
		assert(r.view == 2 and r.play.rate == 0.25 and r.angle == 3)
		app.raceStep(0.04)
		assert(math.abs(r.now - t - 0.01) < 0.001)
		T.Z.Frame.OnClientEvent:fire(spec.id, wire.encode(w))
		assert(r.now < w.now)
		r.now = frames[#frames].time
		app.raceStep(0.04)
		assert(r.now == frames[1].time)
		click("К итогам")
		assert(not app.race and app.results.id == 97 and #D.calls == n)
		click("Повтор")
		app.shortcut({ KeyCode = { Name = "Backspace" } })
		assert(not app.race and app.content:FindFirstChild("Вернуться", true))
		assert(app.savedRoute == original and original.model.Parent == nil)
	end)

	test("on-foot map, journal, choices and story result", function()
		app.events.Sync(p, "Story", true)
		assert(not app.savedRoute)
		click("Журнал")
		click("Закрыть")
		click("Карта")
		click("Снять метку")
		assert(app.hubActive)
		local academy = T.use(T.Z.Config.Atlas).sites.Academy
		app.nearby = academy
		app.hubUpdate(academy, 7)
		click("Действие")
		click("Пропустить")
		click("Покажу ему траекторию")
		local last = D.calls[#D.calls]
		assert(last[1] == "Talk" and last[2] == "Vow" and last[3] == "Lead")
		local ok, reply = T.use(T.S.Story).act(p, "Academy", last[2], last[3])
		assert(ok)
		app.events.Sync(p, "Story", true)
		app.events.Story(reply)
		click("Продолжить")
		app.nearby = academy
		app.hubUpdate(academy, 7)
		click("Действие")
		click("На старт")
		assert(D.calls[#D.calls][3] == "Start")
	end)

	test("League, ranked queue and spectator controls", function()
		app.events.Sync(p, "Online", true)
		click("Лига")
		click("Пилоты, эфир и сезон")
		app.events.Board({
			scope = "local",
			top = { { name = "Pilot", score = 1032 } },
			season = 1,
			rooms = {},
			peers = {},
		})
		click("Лидеры")
		click("В лигу")
		click("В очередь")
		assert(D.calls[#D.calls][1] == "Queue")
		app.events.Sync(p, "Queue", true)
		local info = {
			id = 1,
			mode = "Ranked",
			seconds = -1,
			votes = { Crown = 1 },
			winner = "Crown",
			roster = { { name = "Pilot", beast = "Cryon" } },
			bots = 0,
		}
		app.events.QueueInfo(info, "Crown", true)
		click("Покинуть очередь")
		assert(D.calls[#D.calls][1] == "Leave")
		app.events.Sync(p, "Watch", true)
		local pilots = T.use(T.Z.Shared.Pilots)
		local spec = {
			id = 32,
			entries = { pilots.entry(1, 0.8), pilots.entry(2, 0.8) },
			course = "Crown",
			countdown = 5,
			league = true,
			mode = "Cup",
			laps = 1,
		}
		app.events.Start(spec, 0)
		app.raceStep(0.03)
		click("›")
		assert(app.race.view == 2)
		app.events.Sync(p, "Results", true)
		app.events.Results(
			32,
			{ { name = "A", index = 2, finish = 38 }, { name = "B", index = 1, finish = 40 } },
			0,
			"Cup",
			"Crown"
		)
		app.stageStep(0.01)
		assert(#app.stage3.winners == 2)
	end)

	test("workbench preview without ownership", function()
		app.events.Sync(p, "Menu", true)
		click("GARAGE")
		assert(D.calls[#D.calls][1] == "Garage")
		local bay = T.use(T.S.Bay).build(T.world.Workspace, { p = p }, 1)
		app.events.Workshop({
			slot = 1,
			owner = app.player.UserId,
			name = "Home",
			beast = "Cryon",
			car = "Glacier",
			frame = bay.frame,
			beasts = { "Cryon" },
			cars = { "Glacier" },
			look = {},
			awards = 1,
		})
		app.events.Sync(p, "GarageWalk", true)
		click("Двигатель")
		click("Улучшить   /   6 дет.   125 мон.")
		assert(D.calls[#D.calls][1] == "Upgrade")
		click("К гаражу")
		click("Мастерская")
		app.bayStep(0.01)
		click("Оформление")
		click("Пион")
		assert(not p.owned.paint1)
		click("Купить и установить   /   90 монет")
		assert(D.calls[#D.calls][1] == "Buy" and D.calls[#D.calls][2] == "paint1")
		for _ = 1, 10 do
			click("›")
			app.bayStep(0.01)
		end
		click("Крыло")
		assert(bay.logo.Text == "AERO")
		click("К гаражу")
		assert(bay.logo.Text == "Z   /   GARAGE")
		click("Выйти из гаража")
		bay.model:Destroy()
		app.events.Sync(p, "Menu", true)
	end)
end
