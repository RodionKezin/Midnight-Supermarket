local Shared = game.ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Visitors = require(Shared.Visitors)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Figure = {}
Figure.__index = Figure

local function head(body, v)
	local b = body:section("Head", 0, 4.6, 0)
	local skin, hair = v.skin, v.hair
	b:oval("Face", 0, 0, -0.07, 1.29, 1.48, 1.21, skin)
	b:oval("Jaw", 0, -0.26, -0.14, 1.06, 0.93, 1, skin)
	b:oval("Nose", 0, -0.1, -0.68, 0.16, 0.2, 0.17, skin)
	b:box("Lip", 0.02, -0.34, -0.63, 0.28, 0.035, 0.04, "6B4039")
	b:oval("Hair", 0, 0.33, 0.085, 1.36, 0.95, 1.31, hair)
	for _, s in { -1, 1 } do
		b:oval("Ear", s * 0.62, -0.06, 0, 0.19, 0.32, 0.23, skin)
		b:oval("Temple", s * 0.52, 0.24, 0.11, 0.31, 0.81, 0.86, hair)
		b:box(
			"Brow",
			s * 0.244,
			0.16,
			-0.616,
			0.245,
			0.047,
			0.05,
			hair,
			nil,
			false,
			A(0, -s * 0.29, s * v.lean)
		)
		b:oval("Eye", s * 0.238, 0.012, -0.646, 0.085, 0.118, 0.066, "251F20")
		if v.outfit == "glasses" then
			b:round("Rim", s * 0.231, 0.016, -0.687, 0.202, 0.06, "iron", "z")
			b:round("Lens", s * 0.231, 0.016, -0.72, 0.173, 0.036, "B9C7BD", "z")
		end
	end
	if v.outfit == "driver" or v.outfit == "vest" then
		b:round("Cap", 0, 0.67, 0, 0.705, 0.35, v.coat)
		b:oval("Peak", 0, 0.51, -0.54, 1.32, 0.11, 0.99, "ink")
		b:box("Insignia", 0, 0.7, -0.71, 0.43, 0.1, 0.04, "mustard")
	elseif v.outfit == "rain" then
		b:oval("Hood", 0, 0.17, 0.19, 1.63, 1.78, 1.55, v.coat)
		b:oval("Brim", 0, 0.66, -0.41, 1.55, 0.29, 1.03, v.coat)
	elseif v.outfit == "runner" or v.outfit == "scarf" then
		b:oval("Bun", 0, 0.43, 0.72, 0.75, 0.75, 0.77, hair)
		b:oval("Fringe", -0.27, 0.44, -0.43, 0.88, 0.47, 0.51, hair, nil, A(0, 0, 0.26))
	else
		b:box("Parting", 0.21, 0.54, -0.34, 0.7, 0.25, 0.54, hair, nil, false, A(-0.19, 0.08, -0.21))
	end
end

function Figure.new(key, parent)
	local v = Visitors[key]
	local model = Instance.new("Model")
	model.Name = v.name
	local b = Build.new(model)
	local chest = b:section("Chest", 0, 3, 0)
	local jacket = v.coat
	chest:box("Jacket", 0, 0.02, 0, 1.57, 1.74, 0.88, jacket, Enum.Material.Fabric)
	chest:oval("Yoke", 0, 0.76, 0, 1.96, 0.51, 0.93, jacket)
	chest:box("Shirt", 0, 0.26, -0.461, if v.outfit == "vest" then 0.72 else 0.27, 1.33, 0.03, v.shirt)
	chest:round("Collar", 0, 0.98, 0, 0.39, 0.33, v.shirt)
	chest:box("Pocket", 0.48, 0.36, -0.461, 0.41, 0.39, 0.066, jacket)
	if v.outfit == "scarf" then
		chest:oval("Wrap", 0, 0.97, 0, 1.52, 0.49, 1.23, v.shirt)
		chest:box("Tassel", -0.35, 0.34, -0.58, 0.4, 1.23, 0.11, v.shirt, nil, false, A(0.05, 0, 0.1))
	elseif v.outfit == "coat" or v.outfit == "rain" then
		chest:box("Hem", 0, -0.88, 0, 1.73, 0.84, 1, jacket)
		for i = 0, 3 do
			chest:round("Snap", 0.1, 0.56 - i * 0.33, -0.5, 0.048, 0.06, "brass", "z")
		end
	elseif v.outfit == "driver" then
		chest:box("Badge", 0.49, 0.46, -0.51, 0.43, 0.15, 0.03, "cream")
	elseif v.outfit == "runner" then
		chest:box("Stripe", 0, 0.48, 0, 1.6, 0.15, 0.94, "paper")
	end
	head(b, v)
	for _, side in { -1, 1 } do
		local leg = b:section("Leg" .. side, 0.416 * side, 0, 0)
		leg:box("Denim", 0, 1.67, 0, 0.735, 1.1, 0.74, "323C46", Enum.Material.Fabric)
		local shin = b:section("Shin" .. side, 0.416 * side, 0, 0)
		shin:box("Cuff", 0, 0.82, 0.01, 0.706, 1.02, 0.68, "323C46", Enum.Material.Fabric)
		shin:oval("Shoe", 0, 0.27, -0.167, 0.78, 0.525, 1.14, "392E2A")
		shin:box("Sole", 0, 0.113, -0.16, 0.733, 0.15, 1, "rubber")
		local arm = b:section("Arm" .. side, side * 0.99, 3.22, 0)
		arm:oval("Sleeve", 0, 0.07, 0, 0.58, 1.35, 0.75, jacket)
		local wrist = b:section("Wrist" .. side, side * 0.99, 2.42, 0)
		wrist:box("Sleeve", 0, 0.02, 0, 0.49, 0.82, 0.56, jacket)
		wrist:box("Cuff", 0, -0.35, 0, 0.51, 0.14, 0.58, v.shirt)
		wrist:oval("Hand", 0, -0.6, 0, 0.42, 0.51, 0.48, v.skin)
		if side == 1 and v.outfit == "coat" then
			wrist:round("Handle", 0.16, -0.77, 0, 0.051, 0.84, "mahogany")
			wrist:oval("Umbrella", 0.16, -1.69, 0, 0.53, 1.49, 0.47, "coal")
		end
	end
	local basket = b:section("Basket", 1.26, 1.24, -0.15)
	basket:box("Basket", 0, 0, 0, 0.95, 0.67, 1.65, "wine")
	basket:box("Edge", 0, 0.33, 0, 1.02, 0.1, 1.75, "iron")
	basket:box("Handle", 0, 0.51, 0, 0.06, 0.3, 1.62, "metal")
	for n = -2, 2 do
		basket:box("Slot", 0, 0, n * 0.27, 0.966, 0.28, 0.16, "473438")
	end
	local self = setmetatable(
		{ profile = v, model = model, parts = {}, frames = {}, bind = {}, groups = {}, yaw = nil },
		Figure
	)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(self.parts, p)
			local pos = p.CFrame.Position
			local scale = V(v.width, v.height, 1)
			p.Size = p.Size * scale
			table.insert(self.bind, CF(pos * scale) * p.CFrame.Rotation)
			table.insert(self.groups, p.Parent.Name)
		end
	end
	model.Parent = parent
	return self
end

local function joint(y, z, a, b, c)
	return CF(0, y, z) * A(a, b or 0, c or 0) * CF(0, -y, -z)
end

function Figure:pose(x, z, dx, dz, walk, t, mode, speed, dt, baseY)
	local v = self.profile
	local h = v.height
	local yaw = math.atan2(-dx, -dz)
	if self.yaw then
		local d = yaw - self.yaw
		yaw = self.yaw + math.atan2(math.sin(d), math.cos(d)) * math.min(1, dt * 10)
	end
	self.yaw = yaw
	local cycle = t * math.pi * speed / v.stride
	local swing = if walk then math.sin(cycle) * 0.4 else 0
	local bob = if walk then math.abs(swing) * 0.23 else math.sin(t * 2) * 0.012
	local root = CF(x, 0.04 + bob + (baseY or 0), z) * A(0, yaw, 0)
	local reach = if mode == "choose" or mode == "unload" then 0.5 - 0.5 * math.cos(t * 4) else 0
	local looking = if mode == "queue" or mode == "till" then math.sin(t * 1.37) * 0.31 else 0
	local chest = root * joint(h * 2.12, 0, -v.lean - 0.16 * reach, -swing * 0.25, 0.04 * swing)
	local frames = {
		Chest = chest,
		Head = chest * joint(h * 4, 0, v.lean * 0.6 - reach * 0.19 + 0.035 * math.sin(t * 2.5), looking),
	}
	for _, side in { -1, 1 } do
		local step = swing * side
		local leg = root * joint(h * 2.18, 0, step)
		frames["Leg" .. side] = leg
		frames["Shin" .. side] = leg
			* joint(h * 1.22, 0, -math.max(0, -math.cos(cycle) * side) * (if walk then 0.46 else 0))
		local lifting = if mode == "pay" and side == 1 then 1.25 elseif side < 0 then reach else 0.08
		local arm = chest * joint(h * 3.75, 0, -step * 0.59 + lifting * 0.96)
		frames["Arm" .. side] = arm
		frames["Wrist" .. side] = arm * joint(h * 2.8, 0, 0.14 + lifting * 0.58)
	end
	frames.Basket = frames.Wrist1 * joint(h * 1.82, 0, swing * 0.49 - 0.2)
	if
		mode == "enter"
		or mode == "exit"
		or mode == "till"
		or mode == "pay"
		or mode == "thanks"
		or v.outfit == "coat"
	then
		frames.Basket = CF(0, -50, 0)
	end
	for i, cf in self.bind do
		self.frames[i] = frames[self.groups[i]] * cf
	end
	workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
end
return Figure
