local Bay = require(script.Parent.Bay)
local Garages = {}
local function public(room)
	local u = room.host
	local p = u.p
	local owned, cars, awards = {}, {}, 0
	for id in p.achievements do
		if p.achievements[id] then
			awards += 1
		end
	end
	for id in p.beasts do
		table.insert(owned, id)
	end
	for id in p.cars do
		table.insert(cars, id)
	end
	table.sort(cars)
	table.sort(owned)
	return {
		name = u.player.DisplayName,
		owner = u.id,
		beast = p.beast,
		car = p.car,
		frame = room.frame,
		slot = room.slot,
		look = table.clone(p.look),
		awards = awards,
		cars = cars,
		beasts = owned,
		rank = p.online.best,
	}
end
local function allowed(app, u, room)
	local owner = room and room.host
	return u.state == "Online"
		and not u.garage
		and app.players[u.player] == u
		and owner
		and owner.garage == room
		and owner ~= u
		and owner.state == "GarageWalk"
		and owner.p.settings.guests
		and app.players[owner.player] == owner
end
function Garages.install(app, parent, friendship)
	local rooms = {}
	local function enter(u, room)
		u.garageHome = u.state
		u.garage = room
		room.users[u] = true
		app.send(u, "Workshop", public(room))
		app.state(u, "GarageWalk")
	end
	local function remove(u, leaving)
		u.garage.users[u] = nil
		u.garage = nil
		if not leaving then
			app.state(u, u.garageHome)
		end
	end
	local function evictVisitors(room)
		for guest in table.clone(room.users) do
			if guest ~= room.host then
				remove(guest, false)
			end
		end
	end
	function app.leaveGarage(u, leaving)
		local room = u.garage
		if not room then
			return
		end
		if u == room.host then
			evictVisitors(room)
			rooms[room.slot] = nil
			room.model:Destroy()
		end
		remove(u, leaving)
	end
	function app.updateGarage(room)
		if not room.host.p.settings.guests then
			evictVisitors(room)
		end
		Bay.update(room, room.host.p.look)
		local display = public(room)
		for guest in room.users do
			app.send(guest, "Workshop", display)
		end
	end
	function app.handlers.Garage(u)
		if (u.state ~= "Menu" and u.state ~= "Online" and u.state ~= "Story") or u.p.beast == "" or u.garage then
			return
		end
		if os.clock() < (u.bayAt or 0) then
			app.note(u, "Площадка освобождается")
			return
		end
		u.bayAt = os.clock() + 1.4
		local n = 1
		while rooms[n] do
			n += 1
		end
		local room = Bay.build(parent, u, n)
		rooms[n] = room
		enter(u, room)
	end
	function app.handlers.ExitGarage(u)
		if u.state == "GarageWalk" then
			app.leaveGarage(u, false)
		end
	end
	function app.handlers.Visit(u, id)
		if u.state ~= "Online" or os.clock() < (u.friendAt or 0) then
			return
		end
		u.friendAt = os.clock() + 2.5
		for _, target in app.players do
			if target.slotId ~= id then
				continue
			end
			local room = target.garage
			if not allowed(app, u, room) then
				break
			end
			local ok, friend = pcall(friendship, u.player, target.id)
			if ok and friend and allowed(app, u, room) then
				enter(u, room)
				return
			end
			break
		end
		if app.players[u.player] == u then
			app.note(u, "Гараж закрыт или доступен только друзьям")
		end
	end
	function app.checkBounds()
		for _, u in app.players do
			local character = u.player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root then
				continue
			end
			if u.garage then
				local point = u.garage.frame:PointToObjectSpace(root.Position)
				if math.abs(point.X) > 48 or math.abs(point.Z) > 35 or point.Y < -6 or point.Y > 29 then
					character:PivotTo(u.garage.spawn)
				end
			elseif root.Position.Z > 760 and (u.state == "Online" or u.state == "Story") then
				app.travel(u, u.pad)
			end
		end
	end
	app.garages = rooms
end
return Garages
