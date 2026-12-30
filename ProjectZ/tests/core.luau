return function(T, test)
	local use, S, Z = T.use, T.S, T.Z
	local Data, Store, Guard, Protocol = use(S.Profile), use(S.Store), use(S.Guard), use(Z.Shared.Protocol)
	local function setup()
		local now = 10
		local db = Store.memory()
		local store = Store.new(db, function()
			return now
		end, function(dt)
			now += dt
		end)
		return db, store, function(t)
			now += t
		end
	end
	test("fresh, v1 migration, invalid future", function()
		local p = Data.read(nil)
		assert(p.beast == "" and p.wallet.coins == 250)
		local old = { version = 1, starter = "Voltar", xp = 49, coins = 123 }
		p = Data.read(old)
		assert(p.car == "Flash" and p.wallet.coins == 123 and p.xp == 49 and old.version == 1)
		assert(not pcall(Data.read, { version = 99 }))
		p.wallet.coins = 0 / 0
		assert(not pcall(Data.read, p))
	end)
	test("inventory, settings and independent defaults", function()
		local p = Data.fresh()
		assert(not Data.starter(p, "Other") and Data.starter(p, "Cryon") and not Data.starter(p, "Ignis"))
		assert(Data.setting(p, "music", 0) and not Data.setting(p, "assist", 1))
		assert(not Data.setting(p, "quality", 9) and not Data.setting(p, "coins", 1))
		assert(Data.bind(p, "Power", "Q") and p.keys.Evolve == "E" and Data.fresh().keys.Power == "E")
		assert(Data.view(p).receipts == nil)
		Data.validate(p)
	end)
	test("return and lease expiry", function()
		local _, s, wait = setup()
		local a = assert(s:open("k", "a"))
		a.profile.xp = 30
		assert(s:write(a, false))
		assert(not s:open("k", "b"))
		wait(185)
		local b = assert(s:open("k", "b"))
		assert(b.profile.xp == 30)
		a.profile.xp = 40
		assert(not s:write(a, true))
		assert(s:write(b, true) and not s:write(b, true))
		assert(s:open("k", "c").profile.xp == 30)
	end)
	test("unreadable record never overwritten", function()
		local db, s = setup()
		db:UpdateAsync("k", function()
			return { data = { version = 777 }, owner = "", untilTime = 0 }
		end)
		local user, err = s:open("k", "a")
		assert(not user and err == "corrupt")
		db:UpdateAsync("k", function(old)
			assert(old.data.version == 777)
		end)
	end)
	test("response lost while leaving", function()
		local db, s = setup()
		local a = assert(s:open("k", "a"))
		a.profile.xp = 33
		local real = db.UpdateAsync
		local tries = 0
		function db:UpdateAsync(key, transform)
			tries += 1
			local v = real(self, key, transform)
			if tries == 1 then
				error("lost")
			end
			return v
		end
		assert(s:write(a, true) and tries == 2)
		assert(s:open("k", "b").profile.xp == 33)
	end)
	test("budget and failed saves", function()
		local db, s = setup()
		local a = assert(s:open("k", "a"))
		a.profile.xp = -1
		assert(not s:write(a, false))
		a.profile.xp = 1
		s.budget = function()
			return false
		end
		assert(not s:write(a, true))
		s.budget = nil
		db.UpdateAsync = function()
			error("offline")
		end
		assert(not s:write(a, true) and not a.closed)
	end)
	test("malformed input, rate and replay", function()
		local b = Guard.new(2)
		assert(Guard.accept(b, 0, 1) and not Guard.accept(b, 0, 1) and not Guard.accept(b, 0, 2))
		assert(Guard.accept(b, 1, 3) and not Guard.accept(b, 1, 0 / 0))
		assert(Protocol.input(3, 1, -0.5, true) and not Protocol.input(1, 0 / 0, 0, false))
		assert(not Protocol.input(1, 2, 0, false) and not Protocol.command("Buy", {}, -999))
		assert(not Protocol.command("Award", 100) and not Protocol.command("Starter", "A A"))
	end)
	test("server command sequence", function()
		local app = use(S.Router).new(function() end)
		local u = { p = Data.fresh(), command = Guard.new(30), state = "Menu" }
		app.players[1] = u
		app.command(1, 1, "Mode", "Story")
		assert(u.state == "Menu")
		app.command(1, 2, "Hello", 1)
		app.command(1, 3, "Mode", "Online")
		app.command(1, 4, "Starter", "Ignis")
		app.command(1, 4, "Starter", "Voltar")
		assert(u.state == "Online" and u.p.beast == "Ignis")
		app.command(1, 5, "Mode", "Story")
		assert(u.state == "Story" and u.p.story.step == 1 and u.p.online.rating == 1000)
	end)
end
