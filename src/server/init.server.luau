local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Route = require(Shared.Route)
local Shift = require(script.Shift)
local world = require(script.World)()

Lighting.ClockTime = 0.4
Lighting.Brightness = 1.3
Lighting.Ambient = Color3.fromRGB(54, 64, 86)
Lighting.OutdoorAmbient = Color3.fromRGB(68, 82, 115)
Lighting.FogColor = Color3.fromRGB(27, 39, 64)
Lighting.FogStart, Lighting.FogEnd = 38, 165
Lighting.GlobalShadows = true
local bloom = Instance.new("BloomEffect")
bloom.Intensity, bloom.Size, bloom.Threshold = 0.35, 28, 1.1
bloom.Parent = Lighting
local grade = Instance.new("ColorCorrectionEffect")
grade.Contrast, grade.Saturation = 0.09, -0.12
grade.Parent = Lighting

local remote = Instance.new("RemoteEvent")
remote.Name = "NightShift"
local workers, lastInput = {}, {}
local round, result
local clock = function()
	return workspace:GetServerTimeNow()
end

local function count()
	local n = 0
	for _ in workers do
		n += 1
	end
	return n
end

local function send(player)
	local w = workers[player]
	if round and w then
		remote:FireClient(player, "play", round.state, w.box, w.radio, count())
	elseif result and w then
		remote:FireClient(player, "result", result)
	else
		remote:FireClient(player, "menu", count(), round ~= nil)
	end
end

local function broadcast()
	for _, player in Players:GetPlayers() do
		send(player)
	end
end

local function place(player, character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root and player.Character == character and workers[player] then
		character:PivotTo(CFrame.new(math.random(-3, 3), 4, 26))
	end
end

local function setup(player)
	player.CameraMaxZoomDistance = 11
	player.RespawnLocation = world.spawn
	player.CharacterAdded:Connect(function(character)
		place(player, character)
	end)
end
Players.PlayerAdded:Connect(setup)
for _, p in Players:GetPlayers() do
	setup(p)
end
Players.PlayerRemoving:Connect(function(p)
	workers[p], lastInput[p] = nil, nil
	if count() == 0 then
		round, result = nil, nil
	end
end)

local function allowed(p, now)
	if now < (lastInput[p] or 0) then
		return false
	end
	lastInput[p] = now + 0.25
	return true
end

local function act(p, kind, index, part)
	local w = workers[p]
	local now = clock()
	if not round or not w or not allowed(p, now) then
		return
	end
	local char = p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local human = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not human or human.Health <= 0 then
		return
	end
	if part then
		if (part.Position - root.Position).Magnitude > 9 then
			return
		end
		-- Don't allow reaching through staff room walls.
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { world.map }
		params.RespectCanCollide = true
		local hit = workspace:Raycast(root.Position, part.Position - root.Position, params)
		if hit and hit.Instance.Name == "Partition" then
			return
		end
	end
	local message = round:act(w, kind, index, now)
	if message then
		remote:FireClient(p, "toast", message)
		broadcast()
	end
end

for _, q in world.prompts do
	q.Triggered:Connect(function(p)
		act(p, q:GetAttribute("Kind"), q:GetAttribute("Index"), q.Parent)
	end)
end

remote.OnServerEvent:Connect(function(player, verb, value)
	local now = clock()
	if verb == "report" then
		if type(value) == "number" and value >= 1 and value <= #Config.events and value % 1 == 0 then
			act(player, "report", value)
		end
	elseif verb == "sync" and allowed(player, now) then
		send(player)
	elseif verb == "join" and allowed(player, now) then
		if round and workers[player] then
			return
		end
		if not round then
			workers, result = {}, nil
			round = Shift.new(Config, Route, now)
			round:tick(now)
		end
		if count() >= Config.capacity then
			remote:FireClient(player, "toast", "Смена заполнена")
			return
		end
		workers[player] = { box = false, radio = 0 }
		if player.Character then
			task.spawn(place, player, player.Character)
		end
		broadcast()
	end
end)
remote.Parent = game.ReplicatedStorage

local opened = false
local function doors(now)
	local open = false
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root and math.abs(root.Position.X) < 9 and math.abs(root.Position.Z - 36) < 8 then
			open = true
		end
	end
	if round then
		local s = round.state
		for _, c in s.customers do
			if c then
				local _, z = Route.sample(c, now)
				if math.abs(z - 36) < 8 then
					open = true
				end
			end
		end
		if s.event == 7 and (now - s.eventAt) % 5 < 3 then
			open = true
		end
	end
	if open ~= opened then
		opened = open
		for _, leaf in world.doors do
			TweenService:Create(leaf.p, TweenInfo.new(0.35), {
				CFrame = if open then leaf.base + leaf.offset else leaf.base,
			}):Play()
		end
	end
end

local nextSync = 0
while true do
	local now = clock()
	if round and not round:tick(now) then
		result, round = round.state, nil
		broadcast()
	elseif round and now >= nextSync then
		nextSync = now + 1
		broadcast()
	end
	doors(now)
	task.wait(0.15)
end
