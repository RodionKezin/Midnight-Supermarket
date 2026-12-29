-- Mutable set dressing. The server decides what happened. Every client
-- reconstructs the props, even if it connected in the middle of the event.
local Shared = game.ReplicatedStorage.Shared
local Store = require(Shared.Store)
local Build = require(Shared.Build)
local Jobs = require(Shared.Assignments)
local Tween = game:GetService("TweenService")
local CF, A = CFrame.new, CFrame.Angles
local Props = {}
Props.__index = Props

local function slide(p, goal, duration, delay)
	Tween:Create(
		p,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay or 0),
		goal
	):Play()
end
local function show(part, on)
	part.Transparency = if on then 0 else 1
	local print = part:FindFirstChild("Print")
	if print then
		print.Enabled = on
	end
end

function Props.new(map)
	local self = setmetatable(
		{ orig = {}, tracks = {}, cart = {}, mop = {}, labels = {}, phone = {}, last = {} },
		Props
	)
	for _, key in
		{
			"Second",
			"Minute",
			"Hour",
			"PunchCard",
			"Notice",
			"PunchTime",
			"PhotoFace",
			"Fare",
			"Degrees",
			"Manifest",
			"Stub",
			"RouteSwitch",
			"StopLamp",
			"Clipboard",
			"Lever1",
			"Lever2",
			"Lever3",
			"Relay1",
			"Relay2",
			"Relay3",
		}
	do
		local p = assert(map:FindFirstChild(key, true), key)
		self[key] = p
		self.orig[p] = p.CFrame
	end
	self.normal = self.Notice.Print.Lettering.Text
	for _, p in map:GetDescendants() do
		if p:IsA("BasePart") then
			if p.Name == "Track" then
				table.insert(self.tracks, p)
			elseif p.Parent.Name == "Payphone" and (p.Name == "Receiver" or p.Name == "Bell") then
				self.phone[p] = p.CFrame
			elseif p.Parent.Name == "Mop" then
				table.insert(self.mop, p)
			elseif p.Parent.Name == "LooseCart" then
				table.insert(self.cart, p)
			end
		elseif p:IsA("TextLabel") and p.Text == "FIZZ" then
			table.insert(self.labels, p)
		end
	end
	self:sync(nil)
	return self
end

function Props:sync(s)
	local function changed(id, value)
		if self.last[id] == value then
			return false
		end
		self.last[id] = value
		return true
	end
	local e = if s and s.incident then s.incident.key else ""
	if changed("incident", e) then
		self.Notice.Print.Lettering.Text = if e == "notice"
			then "HELP WANTED\n\nRELIEF FOR\nR. HALL\n\n10 YEARS"
			else self.normal
		self.PhotoFace.Transparency = if e == "blank" then 1 else 0
		show(self.Fare, e == "fare")
		if e == "fare" then
			self.Fare.CFrame = self.orig[self.Fare]
			slide(self.Fare, { CFrame = self.orig[self.Fare] * CF(0, 0.43, 0) * A(1.1, 0, 0.03) }, 0.51)
		end
		for _, p in self.labels do
			p.Text = if e == "cold" then "HOME" else "FIZZ"
		end
		if e ~= "ring" then
			for p, cf in self.phone do
				p.CFrame = cf
			end
		end
	end
	local stub = s and s.carbon == true or false
	if changed("stub", stub) then
		show(self.Stub, stub)
		if stub then
			self.Stub.CFrame = self.orig[self.Stub] * CF(0, 0.39, -0.27) * A(1.42, 0, 0)
			slide(self.Stub, { CFrame = self.orig[self.Stub] }, 0.83, 0.27)
		end
	end
	local active = s and s.phase ~= "intro" or false
	if changed("punch", active) then
		local goal = self.orig[self.PunchCard]
		if active then
			slide(self.PunchCard, { CFrame = goal * CF(0, -0.49, 0) }, 0.13)
		else
			self.PunchCard.CFrame = goal
		end
	end
	local spill = s and Jobs.isOpen(s, "clean") or false
	if changed("clean", spill) then
		for _, p in self.tracks do
			local step = p:GetAttribute("Step")
			slide(
				p,
				{ Transparency = if spill then 0.28 else 1 },
				if spill then 0.39 else 0.17,
				if spill then step * 0.34 else (8 - step) * 0.036
			)
		end
	end
	local hasCart = s and Jobs.isOpen(s, "collect") and not s.cart or false
	if changed("cart", hasCart) then
		for _, p in self.cart do
			show(p, hasCart)
		end
	end
	local mop = s and s.mop ~= nil or false
	if changed("mop", mop) then
		for _, p in self.mop do
			show(p, not mop)
		end
	end
	local truck = s and Jobs.isOpen(s, "truck") and not s.freight or false
	self.Manifest.Print.Lettering.Text = if truck then "BF  " .. s.bill else "BF  /  IN"
	show(self.Clipboard, truck)
	self.Degrees.Print.Lettering.Text = if e == "cold"
		then "11.89"
		else tostring(if s then s.temp else 38) .. " F"
	local lamp = s and s.beacon == true or false
	if changed("lamp", lamp) then
		slide(
			self.RouteSwitch,
			{ CFrame = self.orig[self.RouteSwitch] * A(if lamp then -1 else 0, 0, 0) },
			0.15
		)
		self.StopLamp.Color = Build.color(if lamp then "mustard" else "504735")
		self.StopLamp.Material = if lamp then Enum.Material.Neon else Enum.Material.Metal
	end
	local power = s and s.power
	for i = 1, 3 do
		local on = not power or table.find(power.order, i) < power.step
		local key = "Lever" .. i
		if changed(key, on) then
			local p = self[key]
			self["Relay" .. i].Color = Build.color(if on then "led" else "coal")
			slide(
				p,
				{
					CFrame = self.orig[p]
						* CF(0, if on then 0 else -0.63, 0)
						* A(if on then 0 else -0.75, 0, 0),
				},
				0.19
			)
		end
	end
end

function Props:step(now, s)
	if self.last.incident == "ring" then
		local pulse = if now % 3.8 < 0.93 then 0.037 * math.sin(now * 28) else 0
		for p, cf in self.phone do
			p.CFrame = cf * CF(0, pulse, 0)
		end
	end
	local time = if s then Store.time(s, now) else "23:47"
	if time ~= self.lastTime then
		self.PunchTime.Print.Lettering.Text = time
		self.lastTime = time
	end
	local reverse = self.last.incident == "minute"
	local minute = if reverse then 17 else tonumber(time:sub(4, 5))
	local hour = if reverse then 0 else tonumber(time:sub(1, 2)) % 12
	local second = math.floor(if s and s.outcome == "loop" then -now else now)
	if self.lastSecond == second and self.lastMinute == minute then
		return
	end
	self.lastSecond, self.lastMinute = second, minute
	local function hand(p, angle)
		local z = self.orig[p].Position.Z
		local pivot = CF(-18, 7.25, z)
		p.CFrame = pivot * A(0, 0, -angle * math.pi * 2) * pivot:ToObjectSpace(self.orig[p])
	end
	hand(self.Second, second / 60 * (if reverse then -1 else 1))
	hand(self.Minute, minute / 60)
	hand(self.Hour, (hour + minute / 60) / 12)
end
return Props
