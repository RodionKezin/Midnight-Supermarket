-- A yielding DataStore double exercises actual startup, removal and BindToClose code.
return function(_, test)
	local function environment()
		local T = require("./Place")()
		local users, db, work = {}, {}, {}
		local adds, kicks, saves, opens = 0, 0, 0, 0
		local function signal()
			return {
				Connect = function(self, fn)
					self.fire = fn
				end,
			}
		end
		local players = {
			PlayerAdded = signal(),
			PlayerRemoving = signal(),
			GetPlayers = function()
				return {}
			end,
		}
		local function resume(co, ...)
			local ok, why = coroutine.resume(co, ...)
			assert(ok, tostring(why))
			return co
		end
		local function fork(fn, ...)
			local co = coroutine.create(fn)
			table.insert(work, co)
			return resume(co, ...)
		end
		local storage = {
			UpdateAsync = function(_, key, transform)
				opens += 1
				coroutine.yield()
				local value = transform(db[key])
				if value then
					db[key] = value
				end
				return value
			end,
		}
		local services = {
			Players = players,
			ReplicatedStorage = T.world.ReplicatedStorage,
			RunService = {
				IsStudio = function()
					return false
				end,
			},
			HttpService = {
				GenerateGUID = function()
					return "nonce_" .. opens
				end,
			},
			DataStoreService = {
				GetDataStore = function()
					return storage
				end,
				GetRequestBudgetForRequestType = function()
					return 100
				end,
			},
		}
		local stop
		T.env.game = {
			GetService = function(_, key)
				return assert(services[key], key)
			end,
			BindToClose = function(_, fn)
				stop = fn
			end,
		}
		T.env.task = { spawn = fork, wait = coroutine.yield }
		local app = {
			players = users,
			arrive = function()
				adds += 1
			end,
			depart = function(user)
				user.p.stats.departures = (user.p.stats.departures or 0) + 1
			end,
			saved = function(u)
				assert(u.id)
				saves += 1
			end,
		}
		local player = {
			UserId = 123,
			Parent = players,
			Kick = function()
				kicks += 1
			end,
		}
		T.use(T.S.Sessions).run(app)
		local session = {
			work = work,
			loop = work[1],
			app = app,
			db = db,
			player = player,
			players = players,
			stop = stop,
			resume = resume,
			spawn = fork,
		}
		function session.join()
			return fork(players.PlayerAdded.fire, player)
		end
		function session.leave()
			player.Parent = nil
			return fork(players.PlayerRemoving.fire, player)
		end
		function session.check(a, k, s, o)
			assert(
				adds == a and kicks == k and saves == s and opens == o,
				table.concat({ adds, kicks, saves, opens }, ",")
			)
		end
		return session
	end
	test("duplicate join and removal during a yielding autosave", function()
		local t = environment()
		local join = t.join()
		t.join()
		t.check(0, 0, 0, 1)
		t.resume(join)
		local user = t.app.players[t.player]
		assert(user and user.p)
		user.p.wallet.coins, user.saveAt = 320, 0
		t.resume(t.loop)
		local writing = t.work[#t.work]
		assert(user.slot.writing)
		user.p.wallet.coins += 17
		local exit = t.leave()
		assert(not t.app.players[t.player])
		t.resume(writing)
		assert(t.db.driver_123.data.wallet.coins == 320)
		t.resume(exit)
		t.resume(exit)
		local old = t.db.driver_123
		assert(old.owner == "" and old.data.wallet.coins == 337 and old.data.stats.departures == 1)
		t.check(1, 0, 2, 3)
		t.player.Parent = t.players
		t.resume(t.join())
		assert(t.app.players[t.player].p.wallet.coins == 337)
		local closing = t.spawn(t.stop)
		t.resume(t.work[#t.work])
		t.resume(closing)
		assert(coroutine.status(closing) == "dead" and t.db.driver_123.owner == "")
		t.check(2, 0, 3, 5)
	end)
	test("shutdown waits for in-flight load and releases without publishing", function()
		local t = environment()
		local join = t.join()
		t.leave()
		local closing = t.spawn(t.stop)
		t.resume(join)
		t.resume(join)
		t.resume(closing)
		assert(coroutine.status(closing) == "dead")
		t.check(0, 0, 0, 2)
		assert(t.db.driver_123.owner == "")
	end)
end
