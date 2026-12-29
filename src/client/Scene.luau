local Shared = game.ReplicatedStorage.Shared
local Route = require(Shared.Route)
local Kit = require(Shared:WaitForChild("Kit"))
local Figure = require(script.Parent:WaitForChild("Figure"))
local map = workspace:WaitForChild("Midnight")
local Scene = {}
local lamps, goods, prompts = {}, {}, {}
local actors = {}
local dummy = Figure.new(0)
local guest, bubble, state
local slips = {}
local currentEvent
local markers = {}
local function marker(q, kind, i)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Objective"
	gui.Size = UDim2.fromOffset(106, 24)
	gui.StudsOffset = Vector3.new(0, 3.1, 0)
	gui.MaxDistance = if kind == "job" then 95 else 50
	gui.AlwaysOnTop = true
	gui.Enabled = false
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = Color3.fromHex("102433")
	l.TextColor3 = Color3.fromHex(if kind == "cash" then "FFBF65" else "60F6C6")
	l.TextSize = 13
	l.Font = Enum.Font.GothamBold
	l.Text = if kind == "cash"
		then "КАССА 0" .. i
		elseif kind == "job" then "ПОРУЧЕНИЕ"
		else "КОРОБКИ"
	l.Parent = gui
	Instance.new("UICorner", l)
	gui.Parent = q.Parent
	markers[q] = gui
end
local V, CF = Vector3.new, CFrame.new

local function register(p)
	if p.Name == "Goods" then
		table.insert(
			goods,
			{ p = p, base = p.CFrame, index = p:GetAttribute("Shelf"), batch = p:GetAttribute("Batch") }
		)
	elseif p.Name == "Strip" then
		table.insert(lamps, p)
	elseif p:IsA("ProximityPrompt") then
		p.Enabled = false
		table.insert(prompts, p)
		local kind = p:GetAttribute("Kind")
		if kind ~= "stock" then
			marker(p, kind, p:GetAttribute("Index"))
		end
	end
end
map.DescendantAdded:Connect(register)
for _, p in map:GetDescendants() do
	register(p)
end

local function changeEvent(id)
	if guest then
		guest.model:Destroy()
	end
	guest, bubble = nil, nil
	for _, p in slips do
		p:Destroy()
	end
	table.clear(slips)
	if id == 1 or id == 2 or id == 8 then
		guest = Figure.new(3)
		if id == 8 then
			bubble = guest:speech()
		end
	elseif id == 5 then
		for i = 1, 8 do
			local p = Kit.part(workspace, "Receipt", V(1, 0.06, 2.3), CF(), "FFFFEC")
			p.CanQuery = false
			Kit.sign(p, "TOTAL\n00.00", Enum.NormalId.Top, "282C36")
			table.insert(slips, p)
		end
	end
	currentEvent = id
end

function Scene.sync(s, box)
	state = s
	local event = s and s.event
	local resetGoods = currentEvent == 3 and event ~= 3
	if currentEvent ~= event then
		changeEvent(event)
	end
	for i = 1, 2 do
		local c = s and s.customers[i]
		local actor = actors[i]
		if actor and (not c or actor.start ~= c.start) then
			actor.model:Destroy()
			actors[i] = nil
		end
		if c and not actors[i] then
			actors[i] = Figure.new(c.style)
			actors[i].start = c.start
		end
	end
	for _, g in goods do
		g.p.LocalTransparencyModifier = if s and event ~= 3 and s.stock[g.index] < g.batch then 1 else 0
		if resetGoods then
			g.p.CFrame = g.base
		end
	end
	for _, q in prompts do
		local kind, i = q:GetAttribute("Kind"), q:GetAttribute("Index")
		local enabled = false
		if s then
			if kind == "cash" then
				local c = s.customers[i]
				enabled = c and not c.left and workspace:GetServerTimeNow() >= c.start + Route.ready
			elseif kind == "stock" then
				enabled = s.stock[i] < 2
			elseif kind == "box" then
				enabled = not box
			elseif kind == "job" then
				enabled = s.job == i
			end
		end
		q.Enabled = enabled == true
		if markers[q] then
			markers[q].Enabled = q.Enabled and (kind ~= "box" or table.find(s.stock, 0) ~= nil)
		end
	end
end

local lastLight, lastGoods, lastDummy
local function ambiance(t, id, reduced)
	local dim = if id == 4
		then (if reduced
			then 1 - 0.58 * math.min(1, t / 2, math.max(0, (26 - t) / 2))
			else 0.5 + 0.42 * math.sin(t * 5))
		else 1
	local level = math.floor(dim * 12)
	if level ~= lastLight then
		lastLight = level
		for _, p in lamps do
			p.Color = Color3.fromRGB(221 * dim, 252 * dim, 245 * dim)
			local l = p:FindFirstChildOfClass("PointLight")
			if l then
				l.Brightness = 1.65 * dim
			end
		end
	end
	local position = if id == 6 then math.floor(t / 3) % 4 + 1 else 0
	if lastDummy ~= position then
		lastDummy = position
		local x = ({ 34, 7, -7, -33, 4 })[position + 1]
		dummy:pose(x, if position == 0 then 22 else 12, -x, 12, false, 0)
	end
	if id == 3 and lastGoods ~= math.floor(t * 8) then
		lastGoods = math.floor(t * 8)
		for _, g in goods do
			local sign = if g.batch == 1 then -1 else 1
			g.p.CFrame = g.base + V(0, 1.8 + math.sin(t * 2 + g.index), sign * math.cos(t) * 3)
		end
	end
end
function Scene.step(now, reduced)
	local t = if currentEvent then now - state.eventAt else now
	ambiance(t, currentEvent, reduced)
	for i, actor in actors do
		local x, z, dx, dz, walk = Route.sample(state.customers[i], now)
		actor:pose(x, z, dx, dz, walk, now)
	end
	if guest then
		local phase = t % 12
		local dir = if phase < 6 then 1 else -1
		local vanish = currentEvent == 2 and t % 6 > 3
		guest:pose(
			24 - math.abs(phase - 6) * 8,
			11,
			if currentEvent == 1 then -dir else dir,
			0,
			true,
			t,
			vanish
		)
		if bubble then
			bubble.Enabled = t % 2.4 < 1.8
		end
	end
	for i, p in slips do
		local u = (t * 0.35 + i / 8) % 1
		p.CFrame = CF(-13, 4.3 + math.sin(u * math.pi) * 5 - u * 3, 23 + u * 5)
			* CFrame.Angles(u * 5, 0, u * 2)
	end
end
return Scene
