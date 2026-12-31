return function(T, test)
	local Z, use, C = T.Z, T.use, T.C
	local Race, Pilots = use(Z.Shared.Race), use(Z.Shared.Pilots)
	local Evolution, Abilities = use(Z.Shared.Evolution), use(Z.Shared.Abilities)
	local Morph = use(C.Morph)
	local function race(id)
		local a, b = Pilots.entry(1, 1), Pilots.entry(2, 1)
		a.beast = id
		a.car = use(Z.Config.Rules).Starters[id] or use(Z.Config.Bestiary).byId[id].car
		a.bot, b.bot = nil, nil
		local w =
			Race.create({ id = 8, mode = "Cup", course = "Crown", entries = { a, b }, countdown = 0, laps = 1 })
		for _, c in w.cars do
			c.v = 76
			c.energy = 100
		end
		return w, w.cars[1], w.cars[2]
	end
	local powers = {}
	for _, b in use(Z.Config.Bestiary).list do
		test(b.id .. " forms, powers and assembled rigs", function()
			local w, c = race(b.id)
			local scene = T.r.Instance.new("Folder")
			local last
			for i = 1, 4 do
				local rig = Morph.create(scene, c.entry, T.r.CFrame.new(), i, true)
				local count = #rig.model:GetDescendants()
				assert(count > 57 and count ~= last, "Unexpected geometry " .. count)
				assert((i == 4) == (rig.actor.role == "Z"))
				last = count
				if i > 1 then
					assert(Race.action(w, c, "Evolve"))
					assert(not Race.action(w, c, "Evolve") and c.form == i)
				end
				c.powerCd = 0
				assert(Race.action(w, c, "Power") and not Race.action(w, c, "Power"))
				local power = b.powers[i].name
				assert(c.fx == power and not powers[power])
				powers[power] = true
				c.energy = 100
				for _ = 1, 125 do
					w.now += 1 / 30
					Abilities.step(w, c, 1 / 30)
					Evolution.step(w, c, 1 / 30)
				end
				assert(c.mastery[i] > 4 and c.form == i)
			end
			assert(not Race.action(w, c, "Evolve"))
			for _ = 1, 450 do
				Evolution.step(w, c, 1 / 30)
			end
			assert(c.form == 1 and c.stats.highForm == 4)
			scene:Destroy()
		end)
	end
	test("current, shock damping, aerial steering and ally tow", function()
		local water, mate, wing = race("Nymia")
		mate.entry.team, wing.entry.team = 1, 1
		mate.form, mate.formTime = 3, 15
		wing.nitro = 0
		assert(Race.action(water, mate, "Power") and wing.boost > 0 and wing.nitro > 0)
		mate.form, mate.surface, mate.drifting = 4, "wet", true
		Evolution.step(water, mate, 0.3)
		assert(mate.grip > 1.2 and mate.steering > 1.17)
		local road, rock = race("Obrix")
		rock.slow, rock.form, rock.formTime = 1, 4, 5
		Evolution.step(road, rock, 0.3)
		assert(rock.slow < 0.9)
		local sky, bird = race("Siro")
		bird.form, bird.formTime = 4, 7
		assert(Race.action(sky, bird, "Power"))
		Evolution.step(sky, bird, 0.1)
		assert(bird.vy > 0 and bird.sail and bird.second)
	end)
	test("locked, trust, energy, fall and countdown", function()
		local w, c = race("Voltar")
		c.entry.formLimit = 1
		assert(not Race.action(w, c, "Evolve"))
		c.entry.formLimit = 4
		c.energy = 1
		assert(not Race.action(w, c, "Evolve") and not Race.action(w, c, "Power"))
		c.energy = 90
		w.now = -0.1
		assert(not Race.action(w, c, "Evolve"))
		w.now = 4
		c.fall = 0.7
		assert(not Race.action(w, c, "Evolve"))
		c.fall = 0
		c.entry.trust = 0
		assert(Race.action(w, c, "Evolve"))
		c.anim, c.formCd = 0, 0
		assert(not Race.action(w, c, "Evolve"))
		w.spec.noForms = true
		c.entry.trust = 10
		assert(not Race.action(w, c, "Evolve"))
	end)
	test("telegraph, parry, dodge, immunity", function()
		local w, c, r = race("Ignis")
		c.form = 3
		r.x, r.s = c.x, c.s + 22
		assert(Abilities.cast(w, c) and r.primed)
		assert(Abilities.cast(w, r) and r.shield > 0 and not r.primed)
		w.now = 2
		r.shield, c.powerCd = 0, 0
		Abilities.cast(w, c)
		r.x += 10
		w.now = 4
		Abilities.step(w, r, 0.1)
		assert(r.slow == 0)
		r.x, c.powerCd = c.x, 0
		Abilities.cast(w, c)
		w.now = 6
		Abilities.step(w, r, 0.1)
		assert(r.slow > 0 and r.guard > r.slow)
		c.powerCd = 0
		Abilities.cast(w, c)
		assert(not r.primed)
	end)
	test("equal ranked modifiers", function()
		local w, c, r = race("Ignis")
		w.normal = true
		c.entry.talents = { launch = 3, focus = 3, energy = 3 }
		Evolution.step(w, c, 0.1)
		Evolution.step(w, r, 0.1)
		assert(c.pace == r.pace and c.accel == r.accel and c.recharge == r.recharge and c.capacity == r.capacity)
	end)
end
