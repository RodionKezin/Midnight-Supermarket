return function(T, test)
	local A = T.use(T.Z.Config.Atlas)
	local P, Trails = T.use(T.S.Profile), T.use(T.S.Trails)
	test("server travel allowance rejects unobserved jumps without penalizing walking", function()
		local world = T.use(T.S.World)
		local v = T.r.Vector3.new
		local u = { region = "Capital", anchor = v(0, 4, 0), at = 0 }
		for i = 1, 21 do
			assert(world.validMotion(u, v(i * 2.12, 4, 0), 0.1 * i, true))
		end
		local position = u.anchor
		assert(not world.validMotion(u, v(168, 4, 0), 2.1, true))
		assert(not world.validMotion(u, v(0 / 0, 33, 7), 2.2, true))
		assert(not world.validMotion(u, v(865, 3, 0), 120, true))
		assert(u.anchor == position)
		assert(world.validMotion(u, position + v(17, 6, 0), 2.9, true))
	end)
	test("timed gates ordered and unique across hubs", function()
		local u = { p = P.fresh(), state = "Story", region = "Capital" }
		assert(P.starter(u.p, "Ignis"))
		Trails.sample(u, A.gates[5], 0)
		assert(not u.ring)
		Trails.sample(u, A.gates[1], 1)
		Trails.sample(u, A.gates[2], 1.01)
		assert(u.ring == 1)
		Trails.sample(u, A.gates[2], 10)
		assert(u.ring == 0)
		for i = 1, 2 do
			u.state = if i == 1 then "Online" else "Story"
			for j, v in A.gates do
				Trails.sample(u, v, 12 * i + j * 0.6)
			end
			u.p = P.read(u.p)
			assert(u.p.stats.runes == 1 and u.p.beasts.Ignis.trust == 1)
		end
		for _, item in A.runes do
			local pos = item.point + A.regions[item.region].center
			u.region = item.region
			u.state = "Menu"
			assert(not Trails.sample(u, pos, 40))
			u.state = "Online"
			assert(Trails.sample(u, pos, 40))
			assert(not Trails.sample(u, pos, 41))
		end
		assert(u.p.stats.runes == 4 and u.p.wallet.crystals == 4)
	end)
end
