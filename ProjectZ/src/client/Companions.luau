local Players = game:GetService("Players")
local Z = game:GetService("ReplicatedStorage").Z
local Finish = require(Z.Config.Finish)
local Beasts = require(Z.Config.Bestiary).byId
local Creature = require(script.Parent.Creature)
local Companions = {}
local V = Vector3.new
local up = V(0, 1, 0)
local function flat(v)
	local projected = V(v.X, 0, v.Z)
	return if projected.Magnitude < 0.01 then V(0, 0, -1) else projected.Unit
end
-- Spring-free follow with a ground probe. No animation can change the player's assembly.
function Companions.move(b, owner, dt, ground, action)
	local resting = action == "Greet" or action == "Joy"
	local facing = flat(owner.LookVector)
	local target = owner.Position + owner.RightVector * 3.3 - facing * (if resting then -1.5 else 2.7)
	local contact = ground(target) or ground(owner.Position)
	if not contact then
		return false
	end
	local old = b.pose
	local pos = if old then old.Position else contact
	local displacement = contact - pos
	local length = displacement.Magnitude
	if length > 30 then
		pos = contact
		displacement = V()
		length = 0
		action = "Surprise"
	end
	local pace = math.min(29, math.max(0, length - 0.22) * 5.1)
	if pace > 1.3 then
		pos += displacement.Unit * math.min(length, pace * dt)
		b.rest = 0
	else
		b.rest = (b.rest or 0) + dt
	end
	local support = ground(pos + up * 2)
	if support then
		pos = V(pos.X, support.Y, pos.Z)
	end
	local aim = if resting then flat(owner.Position - pos) elseif pace > 1.3 then flat(displacement) else facing
	if old then
		aim = flat(old.LookVector:Lerp(aim, math.min(1, dt * 10)))
	end
	b.pose = CFrame.lookAt(pos, pos + aim)
	b.state = action
		or (if pace > 13 then "Run" elseif pace > 1.3 then "Walk" elseif b.rest > 7 then "Rest" else "Idle")
	b.pace = pace
	return true
end
local function root(player)
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end
local function ray(params, origin)
	local hit = workspace:Raycast(origin + up * 2.5, -up * 13, params)
	if hit then
		return hit.Position
	end
	return nil
end
function Companions.install(app)
	local active = {}
	local elapsed, refresh = 0, 0
	local function clear(player)
		active[player].actor.model:Destroy()
		active[player] = nil
	end
	local function updateRoster(me)
		local list, exclude = {}, {}
		for _, p in Players:GetPlayers() do
			local owner = root(p)
			if not owner then
				continue
			end
			table.insert(exclude, p.Character)
			local id = if p == app.player then app.p.beast else p:GetAttribute("Buddy")
			if not id or not Beasts[id] then
				continue
			end
			local distance = (owner.Position - me.Position).Magnitude
			if distance > 76 then
				continue
			end
			local skin = if p == app.player then app.p.look.skin else p:GetAttribute("BuddySkin")
			table.insert(list, {
				p = p,
				distance = if p == app.player then -1 else distance,
				id = id,
				skin = skin,
				owner = owner,
			})
		end
		table.sort(list, function(a, b)
			return a.distance < b.distance
		end)
		local valid = {}
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = exclude
		for i, info in list do
			if i > 1 + app.p.settings.quality then
				break
			end
			local p = info.p
			local current = active[p]
			if current and (current.id ~= info.id or current.skin ~= info.skin) then
				clear(p)
				current = nil
			end
			if not current then
				local tone = Finish.byId[info.skin]
				local actor = Creature.create(
					workspace,
					info.id,
					info.owner.CFrame,
					0.82,
					"Pet",
					i == 1,
					tone and tone.value,
					app.p.settings.quality
				)
				current = { actor = actor, id = info.id, skin = info.skin, nextFrame = 0, rest = 0 }
				active[p] = current
			end
			current.distance = info.distance
			current.ground = function(pos)
				return ray(params, pos)
			end
			valid[p] = true
		end
		for p in active do
			if not valid[p] then
				clear(p)
			end
		end
	end
	function app.events.Bond()
		app.petTime = elapsed
		app.cue("beast")
	end
	function app.companions(dt)
		elapsed += dt
		local me = root(app.player)
		if (not app.hubActive and not app.showroom) or not me or app.page == "Workbench" then
			for player in active do
				clear(player)
			end
			refresh = 0
			return
		end
		if elapsed >= refresh then
			refresh = elapsed + 0.34
			updateRoster(me)
		end
		for player, b in active do
			local owner = root(player)
			if not owner or elapsed < b.nextFrame then
				continue
			end
			local close = player == app.player or b.distance < 37
			local action
			if player == app.player then
				local since = elapsed - (app.petTime or -10)
				if since < 1.25 then
					action = "Greet"
				elseif since < 2.4 or app.page == "After" then
					action = "Joy"
				elseif app.page == "Dialogue" then
					action = "Surprise"
				elseif app.page == "Photo" then
					action = "Greet"
				elseif app.nearby and app.nearby.kind == "park" and b.rest > 3 then
					action = "Greet"
				end
			end
			local step = math.min(0.12, elapsed - (b.last or elapsed - dt))
			b.last = elapsed
			b.nextFrame = elapsed + (if close then 1 / 41 else 0.085)
			if Companions.move(b, owner.CFrame, step, b.ground, action) then
				b.actor.model.Parent = workspace
				Creature.pose(b.actor, b.pose, elapsed, b.state, b.pace, close)
			else
				b.actor.model.Parent = nil
			end
		end
	end
end
return Companions
