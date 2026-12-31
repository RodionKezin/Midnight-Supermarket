local Z = game:GetService("ReplicatedStorage").Z
local Atlas = require(Z.Config.Atlas)
local Kingdom = require(script.Parent.Kingdom)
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
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.Anchored = not mobile
	local h = char:FindFirstChildOfClass("Humanoid")
	if h then
		h.WalkSpeed = 21
	end
end
function World.install(app)
	Kingdom.build(workspace)
	function app.near(u)
		if not walking(u.state) then
			return nil
		end
		local root = rootOf(u)
		if not root then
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
		u.pad, u.region = id, site.region
		u.player:SetAttribute("Region", u.region)
		place(u)
		app.send(u, "Region", u.region, id)
	end
	function app.onState(u, prev, state)
		u.player:SetAttribute("ZState", state)
		if walking(prev) then
			local root = rootOf(u)
			if root then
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
		if
			not u.p.story.flags["visit_" .. id]
			and id ~= "Academy"
			and id ~= "Station"
			and id ~= "Landing"
			and id ~= "Stadium"
		then
			app.note(u, "Сначала доберись до этого места пешком")
			return
		end
		app.travel(u, id)
	end
	function app.handlers.Interact(u, id)
		if app.near(u) ~= id then
			return
		end
		local visited = "visit_" .. id
		if not u.p.story.flags[visited] then
			u.p.story.flags[visited] = true
			u.p.stats.visits = (u.p.stats.visits or 0) + 1
			app.sync(u)
		end
		app.note(u, "На карте открыта точка «" .. Atlas.sites[id].name .. "»")
	end
	function app.spawn(u)
		u.region, u.pad = "Capital", "Academy"
		u.player:SetAttribute("Region", u.region)
		local function character(char)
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
