return function(T, test)
	local S, Z, use = T.S, T.Z, T.use
	local Data, Router, Racing, Match, Rating =
		use(S.Profile), use(S.Router), use(S.Racing), use(S.Match), use(S.Rating)
	local Race, Pilots, Competition = use(Z.Shared.Race), use(Z.Shared.Pilots), use(Z.Shared.Competition)
	local function setup(n)
		local app = Router.new(function(u, name, ...)
			u.events[name] = { ... }
		end)
		app.nonce = "league"
		Racing.install(app, function() end)
		Rating.install(app, nil)
		Match.install(app)
		local users = {}
		for i = 1, n do
			local p = Data.fresh()
			assert(Data.starter(p, "Cryon"))
			local player = { DisplayName = "Driver " .. i }
			users[i] = { id = i, player = player, p = p, slotId = i, state = "Online", events = {}, ready = true }
			app.players[player] = users[i]
		end
		return app, app.handlers, users
	end
	test("ranking needs real opponents, narrow then expand", function()
		local app, h, u = setup(2)
		local a, b = u[1], u[2]
		h.Queue(a, "Ranked", "Crown")
		app.matchStep(15)
		assert(a.state == "Queue" and not a.room and a.events.QueueInfo[1].bots == 0)
		b.p.online.rating = 1410
		h.Queue(b, "Ranked", "Crown")
		assert(a.lobby ~= b.lobby)
		app.matchStep(15)
		assert(a.lobby == b.lobby)
		h.Leave(b)
		app.matchStep(50)
		assert(a.state == "Queue" and b.state == "Online" and not a.lobby.close)
		h.Queue(b, "Ranked", "Crown")
		app.matchStep(13)
		assert(a.room == b.room and #a.room.world.cars == 2)
		assert(not a.room.world.cars[1].entry.bot)
		app.quit(b, true)
		assert(b.p.online.rating == 1394)
		app.quit(b, true)
		assert(b.p.online.races == 1)
		local w = a.room.world
		w.cars[1].finish = 54
		w.done = true
		app.advance(0.1)
		assert(a.state == "Results" and a.p.online.rating > 1000 and a.p.online.races == 1)
		h.Rematch(a)
		assert(a.state == "Queue" and a.lobby.mode.id == "Ranked")
	end)
	test("twelve seats, overflow, spectators, dropout", function()
		local app, h, u = setup(15)
		for i = 1, 13 do
			h.Queue(u[i], "Cup", "Crown")
		end
		assert(u[1].lobby ~= u[13].lobby)
		h.Vote(u[1], "Bad")
		assert(u[1].vote == "Crown")
		app.matchStep(14)
		local w = u[1].room.world
		assert(#w.cars == 12 and #u[13].room.world.cars == 6)
		h.Watch(u[14], w.id)
		assert(u[14].state == "Watch" and u[14].index == 0)
		h.Leave(u[7])
		assert(w.cars[7].out and not u[7].room)
		w.done = true
		app.advance(0.1)
		assert(u[14].state == "Results" and u[14].p.online.races == 0)
		h.Return(u[14])
		assert(u[14].state == "Online")
	end)
	test("private invitations are scoped to one host", function()
		local app, h, u = setup(3)
		h.Queue(u[1], "Private", "Crown")
		local id = u[1].lobby.id
		h.Join(u[3], id)
		assert(not u[3].lobby)
		h.Invite(u[1], 2)
		assert(u[2].events.Invitation[1] == id)
		h.Join(u[2], id)
		h.Ready(u[2])
		app.matchStep(20)
		assert(not u[1].room)
		h.Ready(u[1])
		app.matchStep(4)
		assert(u[2].room == u[1].room and #u[1].room.world.cars == 2)
		h.Watch(u[3], u[1].room.world.id)
		assert(not u[3].room)
	end)
	test("private offers expire, can be declined and cannot outlive a host or a state change", function()
		local app, h, u = setup(4)
		local host, guest = u[1], u[2]
		h.Queue(host, "Private", "Crown")
		local lobby = host.lobby
		h.Invite(host, guest.slotId)
		assert(guest.offer == lobby)
		app.matchStep(30)
		assert(not guest.offer and guest.events.InvitationClosed[1] == lobby.id)
		h.Join(guest, lobby.id)
		assert(not guest.lobby)
		h.Invite(host, guest.slotId)
		h.Decline(guest, lobby.id + 1)
		assert(guest.offer == lobby)
		h.Decline(guest, lobby.id)
		h.Join(guest, lobby.id)
		assert(not guest.lobby and not guest.offer)
		app.matchStep(12)
		h.Invite(host, guest.slotId)
		app.state(guest, "Story")
		app.state(guest, "Online")
		h.Join(guest, lobby.id)
		assert(not guest.lobby and not guest.offer)
		app.matchStep(12)
		h.Invite(host, guest.slotId)
		h.Join(guest, lobby.id)
		assert(guest.lobby == lobby)
		app.matchStep(2)
		h.Invite(host, 3)
		assert(u[3].offer)
		h.Leave(host)
		assert(not u[3].offer and lobby.users[1] == guest)
		h.Join(u[3], lobby.id)
		assert(not u[3].lobby)
	end)
	test("team score, drift, knockout and normalized room", function()
		local app, h, u = setup(2)
		h.Queue(u[1], "Teams", "Crown")
		h.Queue(u[2], "Teams", "Crown")
		app.matchStep(14)
		local w = u[1].room.world
		for i, c in w.cars do
			c.finish = i * 3
		end
		local result = Race.results(w)
		assert(result[1].teamWin and result[1].teamScore > result[2].teamScore)
		w.mode = "Drift"
		w.cars[3].points = 833
		assert(Race.results(w)[1].index == 3)
		w.cars[3].finish = nil
		assert(Race.results(w)[1].index == 1)
		local entries = { Pilots.entry(1, 0.87), Pilots.entry(2, 0.89) }
		assert(not Competition.prepare({ mode = "Ranked" }, entries))
		local k = Race.create({ entries = entries, mode = "Knockout", course = "Crown", countdown = 0, laps = 3 })
		for _ = 1, 490 do
			Race.step(k, 1 / 30)
		end
		assert(k.done and k.order[1].finish and k.order[2].out)
	end)
	test("time trial and leaderboard requests", function()
		local _, h, u = setup(2)
		h.Board(u[2])
		local board = u[2].events.Board[1]
		assert(board.scope == "local" and #board.top == 2 and #board.peers == 1)
		h.Profile(u[2], 1)
		assert(not u[2].events.Driver[1].wallet)
		h.Queue(u[1], "Time", "Crown")
		assert(#u[1].room.world.cars == 1 and u[1].room.world.laps == 1)
	end)
end
