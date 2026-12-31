local Z = game:GetService("ReplicatedStorage").Z
local Finish = require(Z.Config.Finish)
local Cars = require(Z.Config.Cars)
local Ledger = require(script.Parent.Ledger)
local Inventory = {}
function Inventory.buy(p, id)
	local item, car = Finish.byId[id], Cars[id]
	if not item and not car then
		return false, "Предмет недоступен"
	end
	local currency, cost = if car then "coins" else item.currency, if car then (car.cost or 500) else item.cost
	return Ledger.once(p, "buy/" .. id, function(d)
		if d.owned[id] or d.cars[id] ~= nil then
			return false, "Уже в коллекции"
		end
		if d.wallet[currency] < cost then
			return false, "Пока не хватает ресурсов"
		end
		d.wallet[currency] -= cost
		if car then
			d.cars[id] = 0
			d.car = id
		else
			d.owned[id] = true
			d.look[item.slot] = id
		end
		d.stats.purchases = (d.stats.purchases or 0) + 1
		return true
	end)
end
function Inventory.equip(p, slot, id)
	if slot == "car" and p.cars[id] ~= nil then
		p.car = id
		return true
	end
	if slot == "beast" and p.beasts[id] then
		p.beast = id
		return true
	end
	if id == "Default" and p.look[slot] then
		p.look[slot] = nil
		return true
	end
	local item = Finish.byId[id]
	if item and item.slot == slot and p.owned[id] then
		p.look[slot] = id
		return true
	end
	return false
end
function Inventory.permitted(u)
	return u.p.beast ~= ""
		and (
			u.state == "Menu"
			or u.state == "Story"
			or u.state == "Online"
			or (u.state == "GarageWalk" and u.garage and u.garage.host == u)
		)
end
function Inventory.install(app)
	function app.inventoryChanged(u)
		if app.progress then
			app.progress(u)
		end
		app.sync(u)
		if u.garage and app.updateGarage then
			app.updateGarage(u.garage)
		end
	end
	function app.handlers.Equip(u, category, id)
		if Inventory.permitted(u) and Inventory.equip(u.p, category, id) then
			app.inventoryChanged(u)
		end
	end
	function app.handlers.Buy(u, id)
		if not Inventory.permitted(u) or u.state ~= "GarageWalk" then
			return
		end
		local ok, reason = Inventory.buy(u.p, id)
		if ok then
			app.inventoryChanged(u)
			app.note(u, "Добавлено в коллекцию")
		elseif reason and reason ~= "duplicate" then
			app.note(u, reason)
		end
	end
end
return Inventory
