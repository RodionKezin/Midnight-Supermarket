local Z = game:GetService("ReplicatedStorage").Z
local Finish = require(Z.Config.Finish)
local Cars = require(Z.Config.Cars)
local G = require(Z.Shared.Geometry)
local Vehicle = require(Z.Shared.Vehicle)
local Creature = require(script.Parent.Creature)
local Morph = require(script.Parent.Morph)
local K = require(script.Parent.Kit)
local Workshop = {}
local C, V, A = CFrame.new, Vector3.new, CFrame.Angles
local currencies = { coins = "монет", tokens = "жет.", crystals = "крист.", parts = "дет." }
local carIds = {}
for id in Cars do
	table.insert(carIds, id)
end
table.sort(carIds)
local function carData(app)
	local info = app.workshop
	return { beast = info.beast, car = info.car, look = info.look }
end
local function modelFor(app)
	local info = app.workshop
	local f = info.frame
	local m = G.group(workspace, "Display collection")
	local body = carData(app)
	local pets = {}
	for i = 1, math.min(#info.beasts, 3) do
		local cf = f * C(-33 + (i - 2) * 6.5, 2.76, 20) * A(0, -0.17, 0)
		local pet = Creature.create(m, info.beasts[i], cf, 0.84, "Pet", true)
		table.insert(pets, { actor = pet, at = cf })
	end
	local spot = -1
	for _, id in info.cars do
		if id == info.car then
			continue
		end
		local cf = f * C(spot * 25, 0.29, 7) * A(0, -2.65 * spot, 0)
		Morph.create(m, { car = id, beast = body.beast, look = {} }, cf, 1, false)
		if spot == 1 then
			break
		end
		spot = 1
	end
	for j = 1, math.min(8, info.awards) do
		local at = f * C(22 + 2.1 * j, 2.49, 20)
		G.post(m, at * C(0, 0.13, 0), 1.42, 0.31, K.ink)
		G.post(m, at * C(0, 0.67, 0), 0.29, 1.01, K.gold, Enum.Material.Metal)
		G.orb(m, at * C(0, 1.39, 0), V(1.23, 1.62, 1.23), K.gold, Enum.Material.Metal)
		G.post(m, at * C(0, 1.94, 0), 1.35, 0.24, K.paper, Enum.Material.Metal)
	end
	return {
		model = m,
		info = info,
		pets = pets,
		car = Vehicle.create(body, 1),
		yaw = 2.59,
		zoom = 1,
		time = 0,
		origin = f * C(0, 1.66, -5),
	}
end
local function paintInterior(view, look)
	local options = Finish.resolve(look)
	local model = workspace:FindFirstChild("Bay_" .. view.info.slot)
	if not model then
		return
	end
	for _, part in model:GetDescendants() do
		if part.Name == "Lamp" then
			part.Color = G.color(options.lamp or "F4EDCA")
			local light = part:FindFirstChildOfClass("PointLight")
			if light then
				light.Color = part.Color
			end
		elseif part.Name == "Panel" then
			part.Color = G.color(options.wall or "29567A")
		elseif part.Name == "Deck" then
			part.Color = G.color(options.floor or "485561")
		elseif part.Name == "Emblem" and part:IsA("TextLabel") then
			part.Text = options.emblem or "Z   /   GARAGE"
		end
	end
end
local function inspect(app, view)
	local entry = carData(app)
	local p = app.p
	local owned = app.workshop.owner == app.player.UserId
	if app.page == "Workbench" and owned then
		if app.selectBay == 1 then
			entry.car = carIds[app.carIndex]
		else
			entry.look = table.clone(p.look)
			local socket = Finish.categories[app.socket]
			local choice = socket.items[app.item]
			entry.look[socket.slot] = if choice then choice.id else nil
		end
	end
	local id = entry.car .. entry.beast .. Finish.key(entry.look)
	if view.key == id then
		return
	end
	view.key = id
	if view.rig then
		view.rig.model:Destroy()
	end
	view.rig = Morph.create(view.model, entry, view.origin, 1, true)
	paintInterior(view, entry.look)
end
local function camera(app, s)
	local cam = workspace.CurrentCamera
	local tall = app.vertical
	local space = app.socket
		and Finish.categories[app.socket]
		and Finish.categories[app.socket].room
		and app.selectBay == 2
	local f = s.origin
	local wide = math.min(2.4, cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y))
	local eye = (f * C(0, if space then 9 else 6, math.min(31, (if space or tall then 24 else 16) * s.zoom))).Position
	local target = f * C(0, if space then 5 else 2, 0)
	local angle = if tall
		then 0
		else math.atan(
			(app.panelWidth or 563) / app.w * wide * math.tan(math.rad(if space then 32 else 20.5))
		)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(eye, target.Position)
		* A(if tall then -math.atan(640 / app.h * 0.47) else 0, angle, 0)
	cam.Focus = target
	cam.FieldOfView = if space then 64 elseif tall then 50 else 41
end
function Workshop.home(app, root)
	local w = app.w
	local info = app.workshop
	if not info then
		return
	end
	local owner = info.owner == app.player.UserId
	local banner = K.box(root, 8, 8, 431, 104, K.ink, 0.09)
	K.flag(banner, 20, 16, 8, K.gold)
	K.text(banner, 76, 5, 339, 43, "Гараж  /  " .. info.name, 23, K.milk, K.heavy)
	K.text(
		banner,
		20,
		51,
		387,
		41,
		#info.cars .. " маш.   •   " .. #info.beasts .. " нап.   •   " .. info.awards .. " нагр.",
		18,
		K.ice
	)
	function app.enterBay()
		app.carIndex = table.find(carIds, info.car) or 1
		app.selectBay, app.socket, app.item = 1, 1, 0
		app.open("Workbench")
	end
	K.button(
		root,
		w - 260,
		9,
		249,
		64,
		if owner then "Мастерская" else "Осмотр",
		app.enterBay,
		"prime"
	)
	if owner then
		K.button(root, w - 260, 216, 249, 58, "Двигатель", function()
			app.open("Motor")
		end)
		K.button(root, w - 260, 82, 249, 58, "Напарники", function()
			app.open("Collection")
		end)
		K.button(
			root,
			w - 260,
			149,
			249,
			58,
			if app.p.settings.guests then "Друзья могут войти" else "Доступ закрыт",
			function()
				app.send("Setting", "guests", not app.p.settings.guests)
			end
		)
	end
	K.button(root, w - 260, if owner then 283 else 82, 249, 61, "Выйти из гаража", function()
		app.send("ExitGarage")
	end, "line")
end
local function pager(panel, x, y, w, title, callback)
	K.button(panel, x, y, 57, 58, "‹", function()
		callback(-1)
	end)
	K.text(panel, x + 67, y, w - 134, 58, title, 26, K.milk, K.heavy, "center")
	K.button(panel, x + w - 57, y, 57, 58, "›", function()
		callback(1)
	end)
end
function Workshop.work(app, root)
	local info = app.workshop
	local p = app.p
	local owner = app.player.UserId == info.owner
	local panel, w =
		app.sheet(root, if owner then "Мастерская" else info.name, "ПОДЪЁМНИК    /    01", 563)
	if owner then
		for i, label in { "Машины", "Оформление" } do
			K.button(panel, 26 + (i - 1) * (w / 2 - 20), 133, w / 2 - 33, 56, label, function()
				app.selectBay = i
				app.draw()
			end, if i == app.selectBay then "light" else "line")
		end
	end
	local desired, slot, cost, asset, currency, held, isOwned
	if app.selectBay == 1 then
		desired = carIds[app.carIndex]
		slot = "car"
		asset = Cars[desired]
		cost, currency = asset.cost or 500, "coins"
		isOwned = p.cars[desired] ~= nil
		held = p.car == desired
		if owner then
			pager(panel, 26, 205, w - 52, asset.name, function(d)
				app.carIndex = (app.carIndex - 1 + d) % #carIds + 1
				app.draw()
			end)
		else
			K.text(panel, 27, 145, w - 54, 70, asset.name, 34, K.milk, K.heavy)
		end
		for i, def in
			{
				{ "Скорость", "speed" },
				{ "Разгон", "drive" },
				{ "Поворот", "turn" },
				{ "Сцепление", "grip" },
			}
		do
			local y = 277 + (i - 1) * 39
			local base, value = Cars[p.car][def[2]], asset[def[2]]
			K.text(panel, 26, y, 218, 37, def[1], 19, K.ice)
			K.text(
				panel,
				247,
				y,
				w - 280,
				37,
				if held then value else tostring(base) .. "   →   " .. value,
				22,
				if value > base then K.mint elseif value < base then K.orange else K.milk,
				K.code,
				"right"
			)
		end
	else
		local socket = Finish.categories[app.socket]
		pager(panel, 26, 204, w - 52, socket.name, function(d)
			app.socket = (app.socket - 1 + d) % #Finish.categories + 1
			app.item = 0
			app.draw()
		end)
		local function choice(i, item)
			local name = if item then item.name else "Заводской"
			K.button(
				panel,
				26 + (i % 2) * (w / 2 - 19),
				281 + math.floor(i / 2) * 65,
				w / 2 - 33,
				57,
				name,
				function()
					app.item = i
					app.draw()
				end,
				if i == app.item then "light" else "line"
			)
		end
		choice(0, nil)
		for i, item in socket.items do
			choice(i, item)
		end
		local item = socket.items[app.item]
		slot = socket.slot
		desired = if item then item.id else "Default"
		currency, cost = if item then item.currency else "coins", if item then item.cost else 0
		isOwned = not item or p.owned[desired]
		held = (p.look[slot] or "Default") == desired
		K.text(
			panel,
			27,
			415,
			w - 54,
			36,
			if socket.room
				then "Отделка личной мастерской"
				else "Подходит для любого шасси",
			18,
			K.ice
		)
	end
	if owner then
		K.text(
			panel,
			27,
			466,
			w - 54,
			34,
			"Баланс   " .. p.wallet[currency] .. " " .. currencies[currency],
			20,
			K.gold,
			K.code
		)
		if held then
			K.text(panel, 26, 511, w - 52, 53, "УСТАНОВЛЕНО", 21, K.mint, K.heavy, "center")
		else
			K.button(
				panel,
				26,
				506,
				w - 52,
				62,
				if isOwned
					then "Установить"
					else "Купить и установить   /   " .. cost .. " " .. currencies[currency],
				function()
					if isOwned then
						app.send("Equip", slot, desired)
					else
						app.send("Buy", desired)
					end
				end,
				"prime"
			)
		end
	end
	K.button(panel, 26, 578, w - 52, 54, "К гаражу", app.back, "line")
	local y = if app.vertical then 18 else app.h - 80
	K.button(root, app.w - 164, y, 68, 65, "−", function()
		app.zoom(0.15)
	end)
	K.button(root, app.w - 87, y, 68, 65, "+", function()
		app.zoom(-0.15)
	end)
end
function Workshop.install(app, pages)
	pages.Workbench, pages.GarageWalk = Workshop.work, Workshop.home
	function app.events.Workshop(info)
		app.workshop = info
		if app.state == "GarageWalk" then
			app.draw()
		end
	end
	function app.bayScene(enabled)
		if app.showroom and (not enabled or app.showroom.info ~= app.workshop) then
			app.showroom.model:Destroy()
			app.showroom = nil
		end
		if not enabled or not app.workshop then
			return
		end
		if not app.showroom then
			app.showroom = modelFor(app)
		end
		inspect(app, app.showroom)
		app.walk(not app.page)
		if not app.page then
			app.pivot = true
		end
	end
	function app.bayStep(dt)
		local s = app.showroom
		if not s then
			return
		end
		s.time += dt
		if not s.grab then
			s.yaw += dt * 0.23
		end
		Morph.pose(s.rig, s.origin * A(0, s.yaw, 0), s.car, s.time, true)
		for i, pet in s.pets do
			Creature.pose(pet.actor, pet.at, s.time + i, if i == 1 then "Greet" else "Rest", 0, true)
		end
		if app.page == "Workbench" then
			camera(app, s)
		elseif app.pivot and app.player.Character then
			local char = app.player.Character
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not hum then
				return
			end
			local cam = workspace.CurrentCamera
			cam.CameraSubject = hum
			cam.CameraType = Enum.CameraType.Custom
			cam.CFrame = s.info.frame * C(0, 7.5, 26) * A(-0.22, 0, 0)
			cam.FieldOfView = 70
			app.pivot = nil
		end
	end
end
return Workshop
