-- A held tool is visual only. The server keeps its reservation and destination.
local Players = game:GetService("Players")
local Shared = game.ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Store = require(Shared.Store)
local CF, A, V = CFrame.new, CFrame.Angles, Vector3.new
local Loads = {}
Loads.__index = Loads
local function shape(b, kind, dept)
	if kind == "mop" then
		b:round("Handle", 0, 0, 0, 0.058, 3.48, "wood")
		b:round("Grip", 0, 0.67, 0, 0.086, 0.56, "moss")
		b:box("Wiper", 0, -1.71, 0, 1.27, 0.15, 0.33, "iron")
		for n = -3, 3 do
			b:oval("Yarn", n * 0.177, -1.85, -0.05, 0.25, 0.29, 0.63, "tile", Enum.Material.Fabric)
		end
	elseif kind == "cart" then
		b:round("Grip", 0, 0.17, 0.25, 0.084, 2.32, "wine", "x")
		b:box("Seat", 0, -0.25, -0.25, 1.83, 0.63, 0.12, "wine")
		for _, side in { -1, 1 } do
			b:rod("Rod", V(side, -1.21, -2.44), V(side, 0.14, 0.22), 0.087, "metal")
			b:rod("Rim", V(side, -0.1, -2.57), V(side, 0.13, 0.24), 0.091, "metal")
			for i = 0, 2 do
				b:box("Mesh", side, -0.36 - i * 0.31, -1.23, 0.043, 0.055, 2.43, "metal")
				b:box("End", 0, -0.12 - i * 0.32, -2.54, 2, 0.065, 0.05, "metal")
			end
			for j = 1, 4 do
				b:box("Upright", side, -0.62, -j * 0.62, 0.04, 1.12, 0.056, "metal")
				if j == 1 or j == 4 then
					b:round("Wheel", side, -2.45, if j == 1 then -0.33 else -2.02, 0.23, 0.18, "rubber", "x")
				end
			end
			b:rod("Frame", V(side, -2.4, -0.27), V(side, 0.14, 0.22), 0.092, "metal")
			b:rod("Frame", V(side, -2.4, -2), V(side, -0.76, -1.88), 0.092, "metal")
		end
		b:box("Floor", 0, -1.14, -1.31, 2, 0.12, 2.56, "iron")
	else
		local heavy = kind == "freight"
		local width = if heavy then 2.35 else 1.9
		b:box("Case", 0, 0, 0, width, 1.31, 1.38, if heavy then "8D6948" else "A68051", Enum.Material.Fabric)
		b:box("Tape", 0, 0.006, 0, 0.21, 1.335, 1.39, "tile")
		b:box("Staple", 0, 0.41, 0.71, width, 0.095, 0.045, "mahogany")
		local sticker = b:box("Label", -0.34, 0.688, 0, 0.91, 0.028, 0.89, "paper")
		Build.text(
			sticker,
			if heavy then "IN" else Store.departments[dept].name,
			"ink",
			Enum.Font.Code,
			Enum.NormalId.Top
		)
	end
end
local function create(parent, kind, dept, owner, localId)
	local model = Instance.new("Model")
	model.Name = "Carry_" .. owner
	local b = Build.new(model)
	shape(b, kind, dept)
	local mine = owner == localId
	if mine then
		for _, side in { -1, 1 } do
			if kind == "mop" and side < 0 then
				continue
			end
			local x = if kind == "mop"
				then 0.04
				elseif kind == "cart" then side * 0.74
				else side * (if kind == "freight" then 1.18 else 0.96)
			local y = if kind == "mop" then 0.45 elseif kind == "cart" then 0.18 else -0.03
			local z = if kind == "cart" then 0.22 elseif kind == "mop" then 0.08 else 0.25
			b:oval("Glove", x, y, z, 0.35, 0.34, 0.48, "A78C64", Enum.Material.Fabric)
			b:box(
				"Sleeve",
				x + side * 0.05,
				y - 0.17,
				z + 0.51,
				0.38,
				0.42,
				0.87,
				"moss",
				Enum.Material.Fabric,
				false,
				A(0.29, 0, 0.07 * side)
			)
		end
	end
	local unit =
		{ model = model, mine = mine, kind = kind, dept = dept, bind = {}, parts = {}, frames = {}, age = 0 }
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(unit.parts, p)
			table.insert(unit.bind, p.CFrame)
			p.CFrame = CF(0, -100, 0)
		end
	end
	model.Parent = parent
	return unit
end
function Loads.new(fx)
	return setmetatable({ fx = fx, active = {} }, Loads)
end
function Loads:sync(s, w)
	local needed = {}
	local function add(id, kind, dept)
		if not id then
			return
		end
		needed[id] = true
		local old = self.active[id]
		if not old or old.lowering or old.kind ~= kind or old.dept ~= dept then
			if old then
				old.model:Destroy()
			end
			self.active[id] = create(self.fx, kind, dept, id, w.id)
		end
	end
	if s and w and not s.outcome then
		for i, id in s.reserved do
			add(id, "box", i)
		end
		for _, kind in { "mop", "freight", "cart" } do
			add(s[kind], kind)
		end
	end
	for id, unit in self.active do
		if not needed[id] then
			if unit.mine and s and not s.outcome then
				unit.lowering = unit.lowering or 0
			else
				unit.model:Destroy()
				self.active[id] = nil
			end
		end
	end
end
local function pose(unit, app, id)
	if not unit.mine then
		local player = Players:GetPlayerByUserId(tonumber(id:sub(2)))
		local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then
			return CF(0, -100, 0)
		end
		if unit.kind == "mop" then
			return root.CFrame * CF(1.23, -0.45, -0.81) * A(0.22, 0, 0.12)
		end
		return root.CFrame * CF(0, if unit.kind == "cart" then -0.3 else 0.02, -1.58)
	end
	if app.mode == "video" then
		return CF(0, -100, 0)
	end
	local cam = workspace.CurrentCamera
	local scale = math.tan(math.rad(cam.FieldOfView * 0.5))
	local ratio = math.min(1, cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1))
	local heavy = unit.kind == "freight"
	local t = math.clamp(unit.age / (if heavy then 0.52 else 0.25), 0, 1)
	local drop = math.clamp((unit.lowering or 0) / 0.29, 0, 1)
	local swing = if app.options.motion then math.sin(unit.age * (if heavy then 2.2 else 3.7)) * 0.016 else 0
	local lift = -(1 - t) ^ 2 * 1.11 - drop ^ 2 * 1.5 + swing
	local base = cam.CFrame * CF(0, lift, -drop * 0.42)
	if unit.kind == "cart" then
		return base * CF(0, -scale * 1.27, -2.06) * A(-0.04, 0, 0)
	end
	if unit.kind == "mop" then
		return base * CF(ratio * 1.12, -scale * 1.86, -1.98) * A(-0.18, 0, 0.12)
	end
	return base * CF(0.15 * ratio, -scale * 2.46, -2.72) * A(0.12, -0.09, -0.023)
end
function Loads:step(dt, app)
	for id, unit in self.active do
		unit.age += dt
		if unit.lowering then
			unit.lowering += dt
			if unit.lowering >= 0.29 then
				unit.model:Destroy()
				self.active[id] = nil
				continue
			end
		end
		local base = pose(unit, app, id)
		for i, cf in unit.bind do
			unit.frames[i] = base * cf
		end
		workspace:BulkMoveTo(unit.parts, unit.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
return Loads
