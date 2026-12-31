return function(T, test)
	local Z, S, use = T.Z, T.S, T.use
	local Chapters, Atlas = use(Z.Config.Chapters), use(Z.Config.Atlas)
	local Story, Ledger, Data = use(S.Story), use(S.Ledger), use(S.Profile)
	local Race, Pilots = use(Z.Shared.Race), use(Z.Shared.Pilots)
	test("world map, NPCs and interactable pads", function()
		local root = use(S.Kingdom).build(T.r.Instance.new("Folder"))
		local n = 0
		local function clear(zone, point, id)
			for _, block in root[zone]:GetDescendants() do
				if not block:IsA("BasePart") or not block.CanCollide then
					continue
				end
				local p = block.CFrame:PointToObjectSpace(point)
				local h = block.Size * 0.5
				local inside = math.abs(p.X) < h.X + 0.85
					and math.abs(p.Z) < h.Z + 0.85
					and math.abs(p.Y) < h.Y + 0.85
				assert(
					not inside,
					id .. " intersects " .. block:GetFullName() .. " at " .. tostring(block.CFrame.Position)
				)
			end
		end
		for i, target in Atlas.gates do
			clear("Capital", target, "gate " .. i)
		end
		for _, target in Atlas.runes do
			clear(target.region, Atlas.regions[target.region].center + target.point, target.id)
		end
		for id, site in Atlas.sites do
			clear(site.region, site.spawn.Position, id)
			local marker = root[site.region][id]
			if site.npc then
				n += 1
				assert(marker[Atlas.people[site.npc].name].Expression.PrimaryPart)
			end
			local closest, distance = Atlas.closest(site.spawn.Position, site.region)
			assert(closest == site and distance <= 15, id)
		end
		print("kingdom", #root:GetDescendants(), "instances")
		assert(n >= 8)
		root:Destroy()
	end)
	local function new()
		local p = Data.fresh()
		assert(Data.starter(p, "Voltar"))
		return p
	end
	for route = 1, 2 do
		test("all journal milestones and resumption route " .. route, function()
			local p = new()
			local checkpoints = 0
			for i = 1, #Chapters.list do
				local q = Chapters.current(p)
				assert(q.index == i and Atlas.sites[q.site])
				assert(not Story.act(p, "Nowhere", q.id, "Start"))
				local id = Chapters.target(q, p)
				if q.kind == "race" then
					local ok, reply = Story.act(p, id, q.id, "Start")
					assert(ok)
					local stub = { spec = reply.spec }
					assert(Story.result(p, stub, { place = 12, stats = {} }).failed and p.story.step == i)
					local car = { stats = { [q.metric] = q.target }, place = q.target, finish = 31 }
					assert(Story.result(p, stub, car).finished)
					assert(not Story.result(p, stub, car))
				elseif q.kind == "choice" then
					assert(not Story.act(p, id, q.id, "Bad"))
					local chosen = q.options[route][1]
					assert(Story.act(p, id, q.id, chosen))
					assert(p.story.flags[chosen])
					assert(not Story.act(p, id, q.id, chosen))
				elseif q.kind == "puzzle" then
					assert(Story.act(p, id, q.id, q.code[2]) and p.story.puzzle == 0)
					for _, name in q.code do
						assert(Story.act(p, id, q.id, name))
						p = Data.read(p)
					end
				else
					for _, target in q.stops do
						assert(Story.act(p, target, q.id, "Take"))
						assert(not Story.act(p, target, q.id, "Take"))
						p = Data.read(p)
						checkpoints += 1
					end
				end
				p = Data.read(p)
				assert(p.story.step == i + 1 and p.story.flags["done_" .. q.id])
			end
			assert(
				not Chapters.current(p) and p.beasts.Voltar.form >= 3 and p.online.races == 0 and checkpoints >= 8
			)
		end)
	end
	test("real simulated career race goals", function()
		local p = new()
		for i, q in Chapters.list do
			if q.kind ~= "race" then
				continue
			end
			p.story.step = i
			local ok, reply = Story.act(p, q.site, q.id, "Start")
			assert(ok)
			local spec = reply.spec
			spec.entries = { Pilots.entry(1, 1) }
			spec.countdown = 0
			local entry = spec.entries[1]
			entry.style = 5
			entry.formLimit = 2
			for j = 1, spec.bots do
				table.insert(spec.entries, Pilots.entry(j, spec.level, if j == 1 then spec.champion else nil))
			end
			local w = Race.create(spec)
			for _ = 1, 4600 do
				Race.step(w, 1 / 30)
				if w.done then
					break
				end
			end
			local c = w.cars[1]
			assert(
				Story.result(p, w, c).finished,
				q.id .. " " .. q.metric .. " " .. tostring(c.stats[q.metric]) .. " place " .. c.place
			)
		end
	end)
	test("ledger isolation and duplicate rewards", function()
		local p = new()
		local base = p.wallet.coins
		local function award(d)
			Ledger.credit(d, { coins = 10 })
			return true
		end
		assert(Ledger.once(p, "same", function(d)
			assert(not Ledger.once(p, "nested", award))
			return award(d)
		end))
		assert(not Ledger.once(p, "same", award))
		assert(not Ledger.once(p, "bad", function(d)
			d.wallet.coins = -1
			return true
		end))
		assert(p.wallet.coins == base + 10 and #p.receipts == 1)
	end)
end
