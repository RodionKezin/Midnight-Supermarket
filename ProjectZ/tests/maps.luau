return function(t, test)
	local Atlas = t.use(t.Z.Config.Atlas)
	local World = t.use(t.S.World)
	local P = t.use(t.S.Profile)
	test("service locations unlock once even when interaction opens a separate screen", function()
		local p = P.fresh()
		assert(
			not Atlas.available(p, "Garage")
				and not Atlas.available(p, "Workshop")
				and not Atlas.available(p, "Crater")
		)
		assert(Atlas.available(p, "Academy") and Atlas.available(p, "Landing") and Atlas.available(p, "Stadium"))
		assert(not World.visit(p, "Elsewhere"))
		for _, id in Atlas.order do
			assert(World.visit(p, id))
			assert(not World.visit(p, id))
			assert(Atlas.available(p, id))
		end
		assert(p.stats.visits == 15 and P.read(p).stats.visits == 15)
	end)
	test(
		"both district plans in portrait and landscape share the site order and support waypoint selection",
		function()
			local d = require("./Display")()
			local app = d.app
			local p = P.fresh()
			P.starter(p, "Voltar")
			local layout = require("./Layout")
			local avatar = t.r.Instance.new("Model")
			local root = t.r.Instance.new("Part")
			root.Name = "HumanoidRootPart"
			root.Parent = avatar
			app.player.Character = avatar
			app.events.Sync(p, "Story", true)
			for _, region in { "Capital", "Frontier" } do
				app.events.Region(region)
				local count = if region == "Capital" then 9 else 6
				for _, portrait in { false, true } do
					app.w, app.h, app.vertical =
						if portrait then 760 else 1280, if portrait then 1230 else 720, portrait
					for _, id in Atlas.order do
						local site = Atlas.sites[id]
						if site.region ~= region then
							continue
						end
						root.Position = site.spawn.Position
						app.open("Map")
						assert(layout(app) >= 2 * count + 2)
						d.click("Pin_" .. id)
						assert(not app.page and app.pin == id)
						World.visit(p, id)
					end
					app.open("Map")
					assert(layout(app) == 3 * count + 2)
					d.click("Снять метку")
					assert(not app.pin)
				end
			end
		end
	)
end
