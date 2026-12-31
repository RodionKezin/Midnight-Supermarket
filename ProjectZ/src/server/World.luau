local Z = game:GetService("ReplicatedStorage").Z
local Atlas = require(Z.Config.Atlas)
local Kingdom = require(script.Parent.Kingdom)
local Trails = require(script.Parent.Trails)
local World = {}
local function walking(state)
	return state == "Story" or state == "Online"
end
local function rootOf(u)
	local character = u.player.Character
	if not character or not character.Parent then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart")
end
-- Clients own avatar motion on foot. Near checks use a short server-observed travel budget
-- so one replicated position jump cannot collect a rune, speak to an NPC or unlock a station.
function World.validMotion(u, pos, now, spend)
	local last = u.anchor
	local center = Atlas.regions[u.region].center
	if not ((pos - center).Magnitude <= 210 and pos.Y >= -10 and pos.Y < 108) then
		return false
	end
	if not last then
		return false
	end
	local distance = Vector3.new(pos.X - last.X, 0, pos.Z - last.Z).Magnitude
	local allowance = math.min(26, (u.stride or 12) + math.max(0, now - u.at) * 32)
	if not (distance <= allowance) then
		return false
	end
	if spend then
		u.anchor, u.at, u.stride = pos, now, allowance - distance
	end
	return true
end
local function place(u)
	local root = rootOf(u)
	if not root then
		return
	end
	local room = u.garage
	local mobile = walking(u.state) or room ~= nil
	root.Anchored = true
	local cf = if room
		then room.spawn * CFrame.new((u.slotId % 3 - 1) * 4, 0, 0)
		elseif mobile then Atlas.sites[u.pad].spawn
		else CFrame.new(0, 360 + u.id % 51 * 9, 0)
	local char = u.player.Character
	char:PivotTo(cf)
	u.anchor, u.at, u.stride = cf.Position, os.clock(), 12
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.Anchored = not mobile
	local h = char:FindFirstChildOfClass("Humanoid")
	if h then
		h.WalkSpeed = 21
	end
end
function World.visit(p, id)
	if not Atlas.sites[id] then
		return false
	end
	local key = "visit_" .. id
	if p.story.flags[key] then
		return false
	end
	p.story.flags[key] = true
	local count = 0
	for _, site in Atlas.order do
		if p.story.flags["visit_" .. site] then
			count += 1
		end
	end
	p.stats.visits = count
	return true
end
function World.install(app)
	app.visit = World.visit
	Kingdom.build(workspace)
	function app.discover(now)
		for _, u in app.players do
			if not walking(u.state) or not u.ready then
				continue
			end
			local root = rootOf(u)
			if not root then
				continue
			end
			if not World.validMotion(u, root.Position, now, true) then
				place(u)
				u.ring = 0
				continue
			end
			local site, distance = Atlas.closest(root.Position, u.region)
			local fresh = distance <= 15 and not Atlas.available(u.p, site.id)
			local marked = distance <= 15 and World.visit(u.p, site.id)
			local message, found = Trails.sample(u, root.Position, now)
			if found then
				if app.progress then
					app.progress(u)
				end
				app.send(u, "Bond")
			end
			if marked or found then
				app.sync(u)
			end
			if fresh and not message then
				message = "Открыт переход • " .. site.name
			end
			if message then
				app.note(u, message)
			end
		end
	end
	local physics = game:GetService("PhysicsService")
	if not physics:IsCollisionGroupRegistered("Pilots") then
		physics:RegisterCollisionGroup("Pilots")
	end
	physics:CollisionGroupSetCollidable("Pilots", "Pilots", false)
	function app.profileChanged(u)
		u.player:SetAttribute("Buddy", u.p.beast)
		u.player:SetAttribute("BuddySkin", u.p.look.skin)
	end
	function app.handlers.Bond(u)
		if not walking(u.state) or not rootOf(u) or not u.p.beasts[u.p.beast] or os.clock() < (u.petAt or 0) then
			return
		end
		u.petAt = os.clock() + 3
		local key = "greet_" .. u.p.beast
		if not u.p.stats[key] then
			u.p.stats[key] = 1
			u.p.beasts[u.p.beast].trust += 1
			if app.progress then
				app.progress(u)
			end
			app.sync(u)
			app.note(u, "Напарник отозвался. Доверие +1")
		end
		app.send(u, "Bond")
	end
	function app.near(u)
		if not walking(u.state) then
			return nil
		end
		local root = rootOf(u)
		if not root then
			return nil
		end
		if not World.validMotion(u, root.Position, os.clock()) then
			return nil
		end
		local loc, distance = Atlas.closest(root.Position, u.region)
		if loc and distance <= 16 then
			return loc.id
		end
		return nil
	end
	function app.travel(u, id)
		local site = Atlas.sites[id]
		if not site then
			return
		end
		u.ring = 0
		u.pad, u.region = id, site.region
		u.player:SetAttribute("Region", u.region)
		place(u)
		app.send(u, "Region", u.region, id)
	end
	function app.onState(u, prev, state)
		u.player:SetAttribute("ZState", state)
		if walking(prev) then
			local root = rootOf(u)
			if root and World.validMotion(u, root.Position, os.clock()) then
				local loc, d = Atlas.closest(root.Position, u.region)
				if loc and d <= 20 then
					u.pad = loc.id
				end
			end
		end
		if walking(state) then
			app.travel(u, u.pad or "Academy")
		else
			place(u)
		end
	end
	function app.handlers.Travel(u, id)
		local dest = Atlas.sites[id]
		if not walking(u.state) or not dest then
			return
		end
		if os.clock() < (u.travelAt or 0) then
			return
		end
		u.travelAt = os.clock() + 0.7
		local localStop = app.near(u)
		local station = localStop == "Station" or localStop == "Landing"
		if dest.region ~= u.region and not station then
			app.note(u, "Перейди на вокзал, чтобы сменить регион")
			return
		end
		if dest.region ~= u.region and dest.kind ~= "station" then
			return
		end
		if not Atlas.available(u.p, id) then
			app.note(u, "Сначала доберись до этого места пешком")
			return
		end
		app.travel(u, id)
	end
	function app.handlers.Interact(u, id)
		if app.near(u) ~= id then
			return
		end
		if World.visit(u.p, id) then
			app.sync(u)
		end
		app.note(u, "На карте открыта точка «" .. Atlas.sites[id].name .. "»")
	end
	function app.spawn(u)
		u.region, u.pad = "Capital", "Academy"
		u.player:SetAttribute("Region", u.region)
		local function character(char)
			local function assign(piece)
				if piece:IsA("BasePart") then
					piece.CollisionGroup = "Pilots"
				end
			end
			if u.partsConn then
				u.partsConn:Disconnect()
			end
			u.partsConn = char.DescendantAdded:Connect(assign)
			for _, piece in char:GetDescendants() do
				assign(piece)
			end
			local root = char:WaitForChild("HumanoidRootPart", 12)
			local h = char:WaitForChild("Humanoid", 12)
			if root and h and app.players[u.player] == u and u.player.Character == char then
				place(u)
			end
		end
		u.spawnConn = u.player.CharacterAdded:Connect(character)
		if u.player.Character then
			task.spawn(character, u.player.Character)
		end
	end
end
return World
