return function(_, test)
	local d = require("./Display")()
	local check = require("./Layout")
	local t, app = d.T, d.app
	local data = t.use(t.S.Profile)
	local p = data.fresh()
	assert(data.starter(p, "Voltar"))
	local function verify(id)
		local ok, n = pcall(check, app)
		assert(ok and n > 0, id .. " -> " .. tostring(n))
	end
	local function page(name)
		app.open(name)
		verify(name)
	end
	local function orient(vertical)
		app.w, app.h, app.vertical = if vertical then 760 else 1280, if vertical then 1230 else 720, vertical
	end
	for _, vertical in { false, true } do
		local mode = if vertical then "portrait" else "landscape"
		test("hit areas in main menu, settings, garage, story and progression in " .. mode, function()
			orient(vertical)
			app.events.Sync(p, "Menu", true)
			verify("Menu")
			for _, name in { "Profile", "Collection", "Credits", "Skills", "Settings" } do
				page(name)
			end
			for _, title in { "Клавиши", "Мир и звук", "Пилот" } do
				d.click(title)
				verify(title)
			end
			page("Skills")
			d.click("Навыки")
			verify("Таланты")
			page("Profile")
			for _, title in { "Медали", "Запасы", "Рекорды" } do
				d.click(title)
				verify(title)
			end
			app.events.Sync(p, "Starter", true)
			verify("Intro")
			d.click("Пропустить")
			verify("Starter")
			app.events.Sync(p, "Story", true)
			verify("Story")
			for _, name in { "HubMenu", "Courses", "Map", "Journal", "Photo" } do
				page(name)
			end
			app.events.Workshop({
				owner = app.player.UserId,
				slot = 1,
				frame = t.r.CFrame.new(),
				name = "Home",
				beast = p.beast,
				car = p.car,
				cars = { p.car },
				beasts = { p.beast },
				look = {},
				awards = 0,
			})
			app.events.Sync(p, "GarageWalk", true)
			verify("Garage")
			d.click("Мастерская")
			verify("Workbench")
			d.click("Оформление")
			verify("Catalog")
			page("Motor")
		end)
		test("full lobby, starting grid and result hit areas in " .. mode, function()
			orient(vertical)
			app.events.Sync(p, "Online", true)
			verify("Online")
			page("League")
			local info = {
				id = 11,
				mode = "Private",
				seconds = -1,
				winner = "Crown",
				votes = { Crown = 12 },
				roster = {},
				bots = 0,
				invitable = { { name = "Driver13", slot = 14 } },
			}
			local spec =
				{ id = 11, mode = "Private", league = true, course = "Crown", laps = 2, countdown = 6, entries = {} }
			local rows = {}
			for i = 1, 12 do
				local entry = t.use(t.Z.Shared.Pilots).entry(i, 1)
				spec.entries[i] = entry
				info.roster[i] = entry
				rows[i] = { name = entry.name, index = i, finish = 52 + i }
			end
			app.events.Sync(p, "Queue", true)
			app.events.QueueInfo(info, "Crown", true)
			verify("Queue")
			app.events.Sync(p, "Race", true)
			app.events.Start(spec, 1)
			app.raceStep(0.016)
			verify("Grid")
			app.events.Sync(p, "Results", true)
			app.replayTape = { spec = spec }
			app.events.Results(
				spec.id,
				rows,
				1,
				spec.mode,
				"Crown",
				nil,
				nil,
				{ earned = { coins = 100, xp = 1 }, unlocked = {}, badges = {} }
			)
			verify("Results")
			d.click("Награды   +100")
			verify("Payout")
		end)
	end
end
