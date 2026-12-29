local Shared = game.ReplicatedStorage.Shared
local Store = require(Shared.Store)
local Paths = require(Shared.Paths)
local Build = require(Shared.Build)
local Package = require(Shared.Packaging)
local Figure = require(script.Parent.Figure)
local Tween = game:GetService("TweenService")
local CF = CFrame.new
local V = Vector3.new
local Scene = {}
Scene.__index = Scene

-- Local belt units are not replicated physics objects.
local function put(unit, goal, duration, delay)
	for part, offset in unit.offsets do
		Tween:Create(
			part,
			TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay or 0),
			{ CFrame = goal * offset }
		):Play()
	end
end

function Scene.new(app, map)
	local fx = Instance.new("Folder")
	fx.Name = "LocalSet"
	fx.Parent = workspace
	local self = setmetatable(
		{ app = app, fx = fx, actors = {}, stock = {}, stations = {}, lastTime = "", frames = 0 },
		Scene
	)
	for _, p in map:GetDescendants() do
		local stock = p:GetAttribute("Stock")
		if stock then
			local parts = {}
			for _, part in p:GetDescendants() do
				if part:IsA("BasePart") then
					table.insert(parts, part)
				end
			end
			table.insert(self.stock, { tier = stock % 10, dept = math.floor(stock / 10), parts = parts })
		end
	end
	self.clock = map:FindFirstChild("PunchTime", true).Print.Lettering
	for i = 1, 2 do
		local paper = map:FindFirstChild("Paper" .. i, true)
		self.stations[i] = {
			paper = paper,
			cf = paper.CFrame,
			display = map:FindFirstChild("Display" .. i, true).Print.Lettering,
			lamp = map:FindFirstChild("Lamp" .. i, true),
			items = {},
		}
		paper.Transparency = 1
		paper.Print.Enabled = false
	end
	return self
end

function Scene:checkout(i, c, s)
	local counter = self.stations[i]
	local x = Store.counters[i]
	local id = c and c.id
	if id ~= counter.id then
		for _, unit in counter.items do
			unit.model:Destroy()
		end
		table.clear(counter.items)
		counter.id = id
		counter.scanned = 0
		if c then
			for j, key in c.items do
				local model = Package(Build.new(self.fx), key, 0, 0, 0, 8 * (j % 3 - 1), true)
				local unit = { model = model, offsets = {} }
				for _, p in model:GetDescendants() do
					if p:IsA("BasePart") then
						unit.offsets[p] = p.CFrame
						p.CFrame = CF(x - 2, 4, 13.8) * p.CFrame
					end
				end
				counter.items[j] = unit
				put(unit, CF(x - 0.87 - (j - 1) * 1.1, 3.22, 15.9), 0.42, (j - 1) * 0.17)
			end
		end
	end
	if c then
		local amount = Store.money(c.total)
		counter.display.Text = if c.mode == "thanks"
			then "PAID\n" .. amount
			elseif c.scanned == 0 then "OPEN   0" .. i
			else "SUB TOTAL\n" .. amount
		counter.lamp.Color = Build.color(if c.owner then "moss" else "mustard")
		if counter.scanned ~= c.scanned then
			for j, unit in counter.items do
				local delta = j - c.scanned
				if delta > 0 then
					put(unit, CF(x - 0.87 - (delta - 1) * 1.1, 3.22, 15.9), 0.24)
				elseif j > counter.scanned then
					put(unit, CF(x + 0.35, 3.25, 15.6), 0.11)
					put(
						unit,
						CF(x + 1.6 + ((j - 1) % 3) * 1.14, 3.22, 15.45 + math.floor((j - 1) / 3) * 1.13),
						0.28,
						0.12
					)
				end
			end
			counter.scanned = c.scanned
		end
	else
		counter.lamp.Color = Build.color("wine")
		counter.display.Text = "READY   0" .. i
	end
	local receipt = s and s.receipts[i]
	local printed = (receipt and receipt.at) or (i == 1 and s and s.carbon)
	if printed ~= counter.printed then
		counter.printed = printed
		local p = counter.paper
		p.Transparency = if printed then 0 else 1
		p.Print.Enabled = printed and true or false
		if printed then
			p.CFrame = counter.cf - V(0, 0.71, 0)
			Tween:Create(p, TweenInfo.new(0.52, Enum.EasingStyle.Linear), { CFrame = counter.cf }):Play()
		end
	end
end

function Scene:sync(s)
	local seen, lanes = {}, {}
	if s and s.phase ~= "result" then
		for _, c in s.customers do
			local actor = self.actors[c.id]
			if not actor then
				actor = Figure.new(c.key, self.fx)
				self.actors[c.id] = actor
			end
			actor.customer = c
			seen[c.id] = true
			if c.mode == "till" or c.mode == "unload" or c.mode == "thanks" then
				lanes[c.lane] = c
			end
		end
	end
	for id, actor in self.actors do
		if not seen[id] then
			actor.model:Destroy()
			self.actors[id] = nil
		end
	end
	for i = 1, 2 do
		self:checkout(i, lanes[i], s)
	end
	for _, group in self.stock do
		local empty = s and s.stock[group.dept] < group.tier
		if empty ~= group.empty then
			group.empty = empty
			for _, part in group.parts do
				part.LocalTransparencyModifier = if empty then 1 else 0
			end
		end
	end
end

function Scene:step(now, dt)
	self.frames += dt
	if self.frames < (if self.app.options.low then 1 / 20 else 1 / 45) then
		return
	end
	for _, actor in self.actors do
		local c = actor.customer
		local x, z, dx, dz, walk = Paths.sample(c, now)
		actor:pose(x, z, dx, dz, walk, now - c.since, c.mode, c.speed, self.frames)
	end
	self.frames = 0
	local s = self.app.state
	local time = if s then Store.time(s, now) else "23:47"
	if time ~= self.lastTime then
		self.clock.Text = time
		self.lastTime = time
	end
end
return Scene
