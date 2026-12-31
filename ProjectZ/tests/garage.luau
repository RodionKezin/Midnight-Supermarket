return function(T, test)
	local S, Z, use = T.S, T.Z, T.use
	local Data = use(S.Profile)
	local Inventory = use(S.Inventory)
	local Finish = use(Z.Config.Finish)
	local function users(friend)
		local app = use(S.Router).new(function(u, event, data)
			if event == "Workshop" then
				u.last = data
			end
		end)
		Inventory.install(app)
		use(S.Garages).install(app, T.r.Instance.new("Folder"), friend)
		local function add(i)
			local user =
				{ p = Data.fresh(), id = i, slotId = i, player = { DisplayName = "u" .. i }, state = "Online" }
			assert(Data.starter(user.p, "Ignis"))
			app.players[user.player] = user
			return user
		end
		return app, add(1), add(2), add(3)
	end
	test("every finish has an effect and is charged exactly once", function()
		local p = Data.fresh()
		assert(Data.starter(p, "Cryon"))
		p.wallet.coins, p.wallet.crystals, p.wallet.tokens = 50000, 100, 100
		local seen = {}
		assert(#Finish.list >= 30)
		for _, item in Finish.list do
			local amount = p.wallet[item.currency]
			assert(not seen[item.id] and not Inventory.equip(p, item.slot, item.id))
			seen[item.id] = true
			assert(Inventory.buy(p, item.id) and not Inventory.buy(p, item.id))
			assert(p.wallet[item.currency] == amount - item.cost)
			assert(Finish.resolve(p.look)[item.slot] == item.value)
			assert(not Inventory.equip(p, "wrong", item.id))
			assert(Inventory.equip(p, item.slot, "Default"))
			assert(Inventory.equip(p, item.slot, item.id))
		end
		assert(not Inventory.buy(p, "Unknown") and Inventory.buy(p, "Arrow"))
		assert(p.car == "Arrow" and p.cars.Arrow == 0)
		Data.validate(p)
	end)
	test("garage ownership, guests and closing", function()
		local app, host, friend, stranger = users(function(player)
			return player.DisplayName == "u2"
		end)
		local act = app.handlers
		act.Garage(host)
		assert(host.state == "GarageWalk" and host.garage and host.last.owner == host.id)
		local room = host.garage
		assert(#room.model:GetDescendants() > 125 and room.users[host])
		act.Setting(host, "guests", true)
		act.Visit(stranger, 1)
		assert(not stranger.garage)
		act.Visit(friend, 1)
		assert(friend.garage == room and friend.last.beast == "Ignis" and not friend.last.wallet)
		act.Buy(friend, "paint1")
		assert(not friend.p.owned.paint1)
		act.Buy(host, "paint1")
		assert(friend.last.look.paint == "paint1")
		act.Setting(host, "guests", false)
		assert(not friend.garage and friend.state == "Online")
		act.ExitGarage(host)
		assert(not host.garage and next(app.garages) == nil)
	end)
	test("privacy change during yielding friendship test", function()
		local app, host, guest
		app, host, guest = users(function()
			app.leaveGarage(host, true)
			return true
		end)
		host.p.settings.guests = true
		app.handlers.Garage(host)
		app.handlers.Visit(guest, 1)
		assert(not guest.garage and not host.garage)
	end)
	test("invalid funds and locked car", function()
		local p = Data.fresh()
		Data.starter(p, "Voltar")
		assert(not Inventory.buy(p, "Arrow") and not Inventory.buy(p, "skin1"))
		assert(not Inventory.equip(p, "car", "Arrow") and p.wallet.coins == 250 and #p.receipts == 0)
	end)
end
