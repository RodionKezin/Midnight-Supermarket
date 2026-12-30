local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Physics = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local Store = require(RS.Shared.Store)
local Access = require(script.Access)
local Session = require(script.Session)
local world = require(script.Map)()
local doors = require(script.Doors).new(world.doors)

local remote = Instance.new("RemoteEvent")
remote.Name = "NightShift"
local buckets, avatars = {}, {}
local round
local epoch, revision = 0, -1
local function uid(p)
	return "u" .. p.UserId
end
local function clock()
	return workspace:GetServerTimeNow()
end

local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Include
sight.FilterDescendantsInstances = { world.map }
sight.RespectCanCollide = true
local function clear(origin, p)
	return not workspace:Raycast(origin, Vector3.new(p.x, p.y, p.z) - origin, sight)
end
local function head(p)
	local char = p.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local face = char and char:FindFirstChild("Head")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if
		not hum
		or hum.Health <= 0
		or not face
		or not root
		or (face.Position - root.Position).Magnitude > 5
	then
		return nil
	end
	return face.Position
end
local function send(p, force)
	local link = buckets[p]
	if not link or not link.ready then
		return
	end
	local w = round and round.staff[uid(p)]
	if w then
		remote:FireClient(p, "state", epoch, round.s, w)
	else
		local active = round and round.s.phase ~= "result"
		local count = if active then round.s.team else 0
		if force or link.view ~= epoch or link.count ~= count then
			link.view, link.count = epoch, count
			remote:FireClient(p, "lobby", epoch, count)
		end
	end
end
local function publish()
	if not round then
		return
	end
	local all = revision ~= round.revision
	if all or next(round.pending) then
		revision = round.revision
		for _, p in Players:GetPlayers() do
			if all or round.pending[uid(p)] then
				send(p)
			end
		end
		table.clear(round.pending)
	end
	for _, line in round.out do
		for _, p in Players:GetPlayers() do
			local id = uid(p)
			if round.staff[id] and (not line.to or line.to == id) then
				remote:FireClient(p, "line", epoch, line)
			end
		end
	end
	table.clear(round.out)
end

if not Physics:IsCollisionGroupRegistered("Clerks") then
	Physics:RegisterCollisionGroup("Clerks")
end
Physics:CollisionGroupSetCollidable("Clerks", "Clerks", false)
local function collision(p)
	if p:IsA("BasePart") then
		p.CollisionGroup = "Clerks"
	end
end
local function position(p, char)
	local root = char:WaitForChild("HumanoidRootPart", 12)
	if not root or p.Character ~= char then
		return
	end
	local w = round and round.staff[uid(p)]
	local active = w and round.s.phase ~= "result" and round.s.phase ~= "departure"
	root.Anchored = not active
	if active then
		local x = Store.spawn[1] + ((w.slot - 1) % 2 - 0.5) * 2.75
		local z = Store.spawn[2] - math.floor((w.slot - 1) / 2) * 2.6
		char:PivotTo(CFrame.new(x, 3.65, z))
		local h = char:FindFirstChildOfClass("Humanoid")
		if h then
			h.WalkSpeed = 12
		end
	else
		char:PivotTo(CFrame.new(0, -32, 0))
	end
end
local function setup(p)
	buckets[p] = {}
	p.RespawnLocation = world.spawn
	local function spawnCharacter(char)
		if avatars[p] then
			avatars[p]:Disconnect()
		end
		avatars[p] = char.DescendantAdded:Connect(collision)
		for _, v in char:GetDescendants() do
			collision(v)
		end
		position(p, char)
	end
	p.CharacterAdded:Connect(spawnCharacter)
	if p.Character then
		task.spawn(spawnCharacter, p.Character)
	end
end
Players.PlayerAdded:Connect(setup)
for _, p in Players:GetPlayers() do
	setup(p)
end
Players.PlayerRemoving:Connect(function(p)
	if avatars[p] then
		avatars[p]:Disconnect()
	end
	buckets[p], avatars[p] = nil, nil
	if round then
		round:leave(uid(p))
		if round.s.team == 0 then
			round = nil
			for _, other in Players:GetPlayers() do
				if other ~= p then
					send(other)
				end
			end
		else
			publish()
		end
	end
end)

local function join(p, now)
	if not round or round.s.phase == "result" then
		local seed = math.random(1, 2147483646)
		local forced = workspace:GetAttribute("ShiftSeed")
		if RunService:IsStudio() and type(forced) == "number" and forced > 0 and forced < 2147483647 then
			seed = math.floor(forced)
		end
		round = Session.new(seed, now)
		epoch += 1
		revision = -1
	end
	if round.staff[uid(p)] then
		send(p)
		return
	end
	if round:join(uid(p)) then
		if p.Character then
			task.spawn(position, p, p.Character)
		end
		publish()
	else
		send(p)
		remote:FireClient(p, "line", epoch, {
			text = if round.s.phase == "departure"
				then "Последний рейс. Смена вот-вот закончится."
				else "Все четыре места заняты.",
		})
	end
end

remote.OnServerEvent:Connect(function(p, verb, id, arg, clientEpoch)
	local now = clock()
	if not buckets[p] or not Access.accept(buckets[p], now, verb, id, arg, clientEpoch) then
		return
	end
	buckets[p].ready = true
	if verb == "sync" then
		send(p, true)
		return
	end
	if
		verb == "join"
		and (epoch == clientEpoch or (clientEpoch == epoch - 1 and round and now - round.s.start < 3))
	then
		join(p, now)
	elseif clientEpoch ~= epoch then
		send(p, true)
	elseif round and round.staff[uid(p)] then
		local ok, why = round:act(uid(p), verb, id, arg, now, head(p), clear)
		if not ok and why then
			local payment = verb == "cash" or verb == "card"
			remote:FireClient(p, "line", epoch, { text = why, tone = if payment then "reject" else nil })
		end
		publish()
	end
end)
remote.Parent = RS

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.12 then
		return
	end
	elapsed = 0
	local now = clock()
	local poses = {}
	if round and round.s.phase ~= "result" then
		for _, p in Players:GetPlayers() do
			if round.staff[uid(p)] then
				poses[uid(p)] = head(p)
			end
		end
		local wasDeparting = round.s.phase == "departure"
		round:tick(now, poses)
		publish()
		if not wasDeparting and round.s.outcome then
			for _, p in Players:GetPlayers() do
				if p.Character then
					task.spawn(position, p, p.Character)
				end
			end
			table.clear(poses)
		end
	end
	doors:update(now, poses, round and round.s)
end)
