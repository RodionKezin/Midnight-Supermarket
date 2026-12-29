local Shared = game.ReplicatedStorage.Shared
local Vehicle = require(Shared.Vehicle)
local Build = require(Shared.Build)
local Figure = require(script.Parent.Figure)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Finale = {}
Finale.__index = Finale
local function progress(t, start, length)
	return math.clamp((t - start) / length, 0, 1)
end
local function smooth(value)
	return value * value * (3 - 2 * value)
end
function Finale.shot(s, now, motion, portrait)
	local t = math.max(0, now - s.lastScene)
	local move = if motion then smooth(progress(t, 0, 13)) else 0.4
	local eye, target, fov
	if s.outcome == "ride" then
		eye, target, fov = V(27.7 - 3 * move, 4.77, 48.6 - move), V(15.2, 4.04, 60), 54
	elseif s.outcome == "copy" then
		eye, target, fov = V(21.75 - move, 6.58, -32.98), V(19.49, 4.24, -36.9), 45
	elseif s.outcome == "seal" then
		eye, target, fov = V(32.3 + 1.28 * move, 5.93, -27.91 - move * 2.1), V(32.5, 5.86, -36.2), 55
	else
		eye, target, fov = V(8.6 + move, 5.14, -32.8 - move), V(10, 5, -39), 50
	end
	return CFrame.lookAt(eye, target), if portrait then fov + 21 else fov
end
local function makeBus(set)
	local model = Vehicle.bus(Build.new(set))
	local bus = { bind = {}, parts = {}, frames = {}, leaves = {} }
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(bus.parts, p)
			table.insert(bus.bind, p.CFrame)
			local side = if p.Parent.Name == "Left leaf"
				then -1
				elseif p.Parent.Name == "Right leaf" then 1
				else 0
			table.insert(bus.leaves, side)
		end
	end
	return bus
end
local function service(self, t, dt)
	local u = progress(t, 0, 5)
	local shift = 5.12 - 48 * (1 - u) ^ 2 + 34 * progress(t, 10, 4) ^ 2
	local motor = CF(shift, -0.15, 63.2) * A(0, math.pi / 2, 0)
	local open = smooth(progress(t, 4.84, 0.78)) - smooth(progress(t, 9, 0.74))
	local bus = self.bus
	for i, cf in bus.bind do
		bus.frames[i] = motor * CF(0, 0, 1.59 * open * bus.leaves[i]) * cf
	end
	workspace:BulkMoveTo(bus.parts, bus.frames, Enum.BulkMoveMode.FireCFrameChanged)
	if self.ruth then
		if t < 8.8 then
			local step = progress(t, 5.2, 3.6)
			self.ruth:pose(
				16.72,
				48.32 + step * 11.42,
				-0.035,
				1,
				step > 0,
				t,
				"exit",
				3.24,
				dt,
				-0.24 + progress(t, 8.03, 0.77) * 1.25
			)
		else
			self.ruth.model:Destroy()
			self.ruth = nil
		end
	end
end
function Finale.new(parent, map, s)
	local set = Instance.new("Folder")
	set.Name = "Departure"
	set.Parent = parent
	local self = setmetatable({ set = set, mode = s.outcome, at = s.lastScene, monitors = {} }, Finale)
	if s.outcome == "ride" then
		self.bus = makeBus(set)
		self.ruth = Figure.new("ruth", set)
	elseif s.outcome == "copy" then
		self.fax = map:FindFirstChild("FaxDisplay", true).Print.Lettering
		local b = Build.new(set)
		self.sheet = b:box("Proof", 0, 0, 0, 1.48, 0.1, 0.051, "paper")
		Build.text(self.sheet, "COUNTY POST\n\nRUTH HALL\n\nIN   1989\nOUT     —", "ink", Enum.Font.Code)
	elseif s.outcome == "seal" then
		for i = 1, 4 do
			self.monitors[i] = map:FindFirstChild("Channel" .. i, true).Print.Lettering
		end
	else
		self.clock = map:FindFirstChild("PunchTime", true).Print.Lettering
	end
	return self
end
function Finale:step(now, dt)
	local t = now - self.at
	if self.bus then
		service(self, t, dt)
	elseif self.fax then
		local h = 0.07 + 1.91 * math.floor(progress(t, 1, 7) * 18) / 18
		self.sheet.Size = V(1.48, h, 0.051)
		self.sheet.CFrame = CF(18.88, 3.997, -36.44) * A(-0.24, 0, 0) * CF(0, h * 0.5, 0)
		self.fax.Text = if t < 8.3 then "SENDING..." else "COPY  02   /   OK"
	elseif self.clock then
		local n = math.floor((17 - 30 * smooth(progress(t, 1.5, 7.1))) % 1440)
		self.clock.Text = string.format("%02d:%02d", math.floor(n / 60), n % 60)
	else
		for i, p in self.monitors do
			if t > i * 1.9 then
				p.Text = if i == 4 and t > 10 then "R. HALL\nIN  23:47" else "NO TAPE"
			end
		end
	end
end
function Finale:destroy()
	self.set:Destroy()
	if self.fax then
		self.fax.Text = "FAX   /   02"
	end
	for i, p in self.monitors do
		p.Text = "CAM  0" .. i .. "\n•   REC"
	end
end
return Finale
