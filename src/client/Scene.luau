local Shared = game.ReplicatedStorage.Shared
local Store = require(Shared.Store)
local Visitors = require(Shared.Visitors)
local Paths = require(Shared.Paths)
local Build = require(Shared.Build)
local Package = require(Shared.Packaging)
local Loads = require(script.Parent.Loads)
local Finale = require(script.Parent.Finale)
local Props = require(script.Parent.Props)
local Figure = require(script.Parent.Figure)
local Tween = game:GetService("TweenService")
local CF = CFrame.new
local V = Vector3.new
local Scene = {}
Scene.__index = Scene

-- An item follows one path, including a stop over the reader. Two
-- simultaneous TweenService goals for CFrame would cancel one another.
local function put(unit, goal, duration, delay, via)
	unit.start = unit.current
	unit.target, unit.duration, unit.via = goal, duration, via
	unit.t = -(delay or 0)
end
local function advance(unit, dt)
	if not unit.target then
		return
	end
	unit.t += dt
	if unit.t < 0 then
		return
	end
	local f = math.min(1, unit.t / unit.duration)
	if unit.via then
		if f < 0.32 then
			unit.current = unit.start:Lerp(unit.via, f / 0.32)
		else
			unit.current = unit.via:Lerp(unit.target, 1 - ((1 - f) / 0.68) ^ 2)
		end
	else
		unit.current = unit.start:Lerp(unit.target, 1 - (1 - f) ^ 2)
	end
	if f == 1 then
		unit.target = nil
	end
	for p, offset in unit.offsets do
		p.CFrame = unit.current * offset
	end
end
function Scene.new(app, map)
	local fx = Instance.new("Folder")
	fx.Name = "LocalSet"
	fx.Parent = workspace
	local self = setmetatable(
		{ app = app, map = map, fx = fx, actors = {}, stock = {}, stations = {}, frames = 0 },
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
	self.props = Props.new(map)
	self.loads = Loads.new(fx)
	for i = 1, 2 do
		local paper = map:FindFirstChild("Paper" .. i, true)
		local drawer = {}
		for _, part in map:FindFirstChild("CashTray" .. i, true):GetChildren() do
			drawer[part] = part.CFrame
		end
		local reader = map:FindFirstChild("Reader" .. i, true)
		self.stations[i] = {
			paper = paper,
			drawer = drawer,
			reader = reader,
			red = reader.Color,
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
	local sameShopper = id == counter.id
	if not sameShopper then
		counter.scan = nil
		counter.reader.Color = counter.red
		for _, unit in counter.items do
			unit.model:Destroy()
		end
		table.clear(counter.items)
		counter.id = id
		counter.scanned = 0
		if c then
			for j, key in c.items do
				local model = Package(Build.new(self.fx), key, 0, 0, 0, 8 * (j % 3 - 1), true)
				local unit = { model = model, offsets = {}, current = CF(x - 0.88, 3.8, 13.36) }
				for _, p in model:GetDescendants() do
					if p:IsA("BasePart") then
						unit.offsets[p] = p.CFrame
						p.CFrame = unit.current * p.CFrame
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
			if sameShopper and c.scanned > counter.scanned and self.app.options.effects then
				counter.scan = 0.22
				counter.reader.Color = Build.color("6CDA8E")
			end
			for j, unit in counter.items do
				local delta = j - c.scanned
				if delta > 0 then
					put(unit, CF(x - 0.87 - (delta - 1) * 1.1, 3.22, 15.9), 0.24)
				elseif j > counter.scanned then
					local goal =
						CF(x + 1.56 + ((j - 1) % 3) * 1.14, 3.22, 15.32 + math.floor((j - 1) / 3) * 1.06)
					if j == 4 then
						goal = CF(x + 4.32, 3.22, 15.33) * CFrame.Angles(0, math.pi / 2, 0)
					end
					put(unit, goal, 0.4, 0, CF(x + 0.35, 3.25, 15.55))
				end
			end
			counter.scanned = c.scanned
		end
	else
		counter.lamp.Color = Build.color("wine")
		counter.display.Text = "READY   0" .. i
	end
	local tender = c and c.mode == "till" and c.scanned == #c.items
	if counter.token and not tender then
		counter.token:Destroy()
		counter.token = nil
	end
	if tender and not counter.token then
		local card = c.tender == "card"
		local token = Build.new(self.fx):box(
			"Tender",
			x - 0.6,
			3.12,
			13.37,
			if card then 0.81 else 1.26,
			0.046,
			0.59,
			if card then "sky" else "79956F"
		)
		Build.text(token, if card then "CARD" else "$", "paper", Enum.Font.GothamBold, Enum.NormalId.Top)
		counter.token = token
		Tween:Create(
			token,
			TweenInfo.new(0.29, Enum.EasingStyle.Quad),
			{ CFrame = CF(x - 1, 3.72, 14.39) * CFrame.Angles(0.18, 0.28, 0.03) }
		):Play()
	end
	local receipt = s and s.receipts[i]
	local printed = receipt and receipt.at
	if printed ~= counter.printed then
		counter.printed = printed
		local p = counter.paper
		p.Transparency = if printed then 0 else 1
		p.Print.Enabled = printed and true or false
		if printed then
			p.Print.Lettering.Text = Store.money(receipt.total) .. "\n ||||| | ||"
			if workspace:GetServerTimeNow() - printed < 1.5 then
				if Visitors[receipt.guest].pay == "cash" then
					counter.open = 0
				end
				p.CFrame = counter.cf - V(0, 0.71, 0)
				local feed = TweenInfo.new(
					0.52,
					Enum.EasingStyle.Linear,
					Enum.EasingDirection.Out,
					0,
					false,
					Store.printDelay
				)
				Tween:Create(p, feed, { CFrame = counter.cf }):Play()
			else
				p.CFrame = counter.cf
			end
		elseif counter.open then
			counter.open = nil
			for part, cf in counter.drawer do
				part.CFrame = cf
			end
		end
	end
end

function Scene:sync(s)
	if self.final and (not s or s.phase ~= "departure") then
		self.final:destroy()
		self.final = nil
	end
	if s and s.phase == "departure" and not self.final then
		self.final = Finale.new(self.fx, self.map, s)
	end
	if s and s.phase == "result" then
		s = nil
	end
	self.props:sync(s)
	self.loads:sync(s, self.app.me)
	-- Only this operator sees what was on the old tape.
	local w = self.app.me
	if s and s.trace and not s.erased and w and w.feed == 4 and not s.power then
		if not self.echo then
			self.echo = Figure.new("ruth", self.fx)
			local b = Build.new(self.echo.model, CF(-2, 3.09, -47) * CFrame.Angles(0, 1.33, 0))
			self.sign = b:sign("LIGHT   17", 0, 0, 0.8, 2.51, 1.08, "paper", "ink", Enum.Font.Code, true)
		end
	elseif self.echo then
		self.echo.model:Destroy()
		self.echo = nil
	end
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
	self.loads:step(dt, self.app)
	self.frames += dt
	if self.frames < (if self.app.options.low then 1 / 20 else 1 / 45) then
		return
	end
	for _, lane in self.stations do
		if lane.scan then
			lane.scan -= self.frames
			if lane.scan <= 0 or not self.app.options.effects then
				lane.scan = nil
				lane.reader.Color = lane.red
			end
		end
		if lane.open then
			local t = lane.open + self.frames
			local fraction = math.clamp(math.min(t / 0.2, (0.59 - t) / 0.17), 0, 1)
			local offset = V(0, 0, 0.84 * fraction * (2 - fraction))
			for part, cf in lane.drawer do
				part.CFrame = cf + offset
			end
			lane.open = if t < 0.59 then t else nil
		end
		for _, unit in lane.items do
			advance(unit, self.frames)
		end
	end
	for _, actor in self.actors do
		local c = actor.customer
		local x, z, dx, dz, walk = Paths.sample(c, now)
		local paying = c.mode == "till" and c.scanned == #c.items
		local mode = if paying then "pay" else c.mode
		actor:pose(x, z, dx, dz, walk, now - c.since, mode, c.speed, self.frames, if z > 32 then -0.23 else 0)
	end
	local duration = self.frames
	self.frames = 0
	if self.echo then
		self.echo:pose(-2, -47, 1, 0.25, false, now, "enter", 1, duration, -0.22)
	end
	local s = self.app.state
	self.props:step(now, if s and s.phase == "result" then nil else s)
	if self.final then
		self.final:step(now, duration)
	end
end
return Scene
