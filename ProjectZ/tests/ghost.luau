return function(T, test)
	local use, S, Z = T.use, T.S, T.Z
	local Ghost, P = use(Z.Shared.Ghost), use(S.Profile)
	test("v2 migration keeps records and withholds ghost traffic", function()
		local old = P.fresh()
		old.ghosts = nil
		old.version = 2
		old.records.Crown = 44000
		local p = P.read(old)
		assert(not old.ghosts and p.version == 3 and not next(p.ghosts) and p.records.Crown == 44000)
		assert(not P.view(p).ghosts)
		p.ghosts.Crown = { blob = "x", ms = 44000, version = 1, car = "Arrow", beast = "Ignis" }
		assert(not pcall(P.read, p))
	end)
	test("sample packing, non-uniform finish and interpolation", function()
		local tape = { frames = {} }
		local car = {
			entry = { car = "Arrow", beast = "Ignis" },
			form = 2,
			x = -9.13,
			s = -6,
			h = 0,
			yaw = 0.41,
			boost = 0,
			fall = 0,
		}
		Ghost.capture(tape, car, -2)
		for i = 0, 162 do
			car.s, car.h, car.branch = i * 20 - 6, 3, i > 50
			Ghost.capture(tape, car, i * 0.2)
		end
		car.finish, car.s = 32.51, 3245
		Ghost.capture(tape, car, 32.52)
		local best = Ghost.pack(tape, car)
		assert(Ghost.valid("Crown", best, 32510) and #best.blob == 164 * 8)
		local pose = Ghost.at(best, 15.17)
		assert(
			pose.form == 2
				and pose.branch
				and math.abs(pose.x - car.x) < 0.009
				and math.abs(pose.s - 1511) < 0.001
		)
		assert(math.abs(Ghost.at(best, 32.51).s - car.s) < 0.03)
		assert(not Ghost.at(best, 32.52) and not Ghost.at(best, -0.2))
		assert(not Ghost.valid("Nowhere", best, 32510))
		best.blob = string.sub(best.blob, 2) .. "."
		assert(not Ghost.valid("Crown", best, 32510))
	end)
	test("time attack PB returns on next run only, slower finish cannot replace it", function()
		local Racing, Rating, Router, Progress = use(S.Racing), use(S.Rating), use(S.Router), use(S.Progression)
		local user = { p = P.fresh(), id = 41, state = "Online", player = { DisplayName = "Runner" } }
		assert(P.starter(user.p, "Voltar"))
		local sent
		local app = Router.new(function(_, action, ...)
			if action == "Ghost" then
				sent = select(2, ...)
			end
		end)
		app.players[user.player] = user
		Racing.install(app, function() end)
		Rating.install(app, nil)
		Progress.install(app)
		local best
		for trial = 1, 2 do
			local room = app.start(
				{ user },
				{ mode = "Time", league = true, course = "Crown", laps = 1, countdown = 1 }
			)
			if trial == 1 then
				assert(not sent)
			else
				assert(sent and sent.blob == best)
			end
			for _ = 1, 4800 do
				app.control(user, room.world.id, if trial == 1 then 1 else 0.58, 0, false)
				app.advance(1 / 30)
				if room.world.done then
					break
				end
			end
			local c = room.world.cars[1]
			assert(c.finish and user.state == "Results")
			user.p = P.read(user.p)
			local record = user.p.ghosts.Crown
			assert(record and #record.blob < 8192 and record.ms == user.p.records.Crown)
			if trial == 1 then
				best = record.blob
			else
				assert(best == record.blob and c.finish * 1000 > record.ms + 1)
			end
			assert(user.p.online.races == 0)
			app.handlers.Return(user)
		end
	end)
end
