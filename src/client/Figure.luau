local Kit = require(game.ReplicatedStorage.Shared.Kit)
local V, CF = Vector3.new, CFrame.new
local Figure = {}
Figure.__index = Figure

function Figure.new(style)
	local dummy = style == 0
	local skin = if dummy then "D8DFDB" else ({ "DEA071", "925D49", "F4C6A4", "B37452" })[style]
	local coat = if dummy then "B8C8CB" else ({ "E28247", "4B8CC9", "CF5271", "87A94D" })[style]
	local dark = if dummy then skin else "242B40"
	local model = Instance.new("Model")
	model.Name = if dummy then "Display" else "Shopper"
	local self = setmetatable({ model = model, parts = {} }, Figure)
	local function piece(x, y, z, w, h, d, color, limb)
		local p = Kit.part(model, "Detail", V(w, h, d), CF(x, y, z), color)
		p.CanQuery = false
		table.insert(self.parts, { p = p, base = p.CFrame, limb = limb })
		return p
	end
	for _, side in { -1, 1 } do
		piece(side * 0.47, 1.2, 0, 0.83, 1.95, 0.86, dark, side)
		piece(side * 0.47, 0.28, -0.1, 0.87, 0.46, 1.14, if dummy then skin else "E0E7E4", side)
		piece(side * 1.22, 3.14, 0, 0.57, 1.67, 0.76, coat, side * 2)
		piece(side * 1.22, 2.21, 0, 0.52, 0.4, 0.63, skin, side * 2)
	end
	piece(0, 3.05, 0, 1.8, 2, 1, coat)
	piece(0, 4.75, 0, 1.42, 1.38, 1.37, skin)
	if not dummy then
		piece(0, 5.37, 0.03, 1.51, 0.43, 1.47, dark)
		piece(0, 4.98, 0.59, 1.5, 0.73, 0.32, dark)
		for _, side in { -1, 1 } do
			piece(side * 0.32, 4.8, -0.7, 0.13, 0.19, 0.05, dark)
		end
		piece(0, 3.81, -0.51, 1.81, 0.32, 0.1, "FBE3A6")
		if style % 2 == 1 then
			piece(0, 5.25, -0.74, 1.58, 0.15, 0.86, coat)
		end
		piece(1.36, 1.46, 0, 0.88, 0.74, 1.54, "BD4532", 2)
		piece(1.36, 1.9, 0, 0.94, 0.14, 1.62, "FFBC65", 2)
	end
	model.Parent = workspace
	return self
end

function Figure:pose(x, z, dx, dz, walk, t, vanished)
	local swing = if walk then math.sin(t * 9) * 0.41 else 0
	local pos = V(x, 0.04 + math.abs(swing) * 0.28, z)
	local cf = CFrame.lookAt(pos, pos + V(dx, 0, dz))
	for i, item in self.parts do
		local limb = item.limb
		local offset = item.base
		if limb then
			local leg = math.abs(limb) == 1
			local pivot = if leg then 2.1 else 3.9
			offset = CF(0, pivot, 0)
				* CFrame.Angles(swing * limb * (if leg then 1 else -0.34), 0, 0)
				* CF(0, -pivot, 0)
				* offset
		end
		item.p.Transparency = if vanished and i <= #self.parts - 2 then 1 else 0
		item.p.CFrame = cf * offset
	end
end

function Figure:speech()
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(183, 34)
	gui.StudsOffset = V(0, 3.6, 0)
	gui.MaxDistance = 60
	gui.Parent = self.parts[9].p
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Color3.fromHex("E3F6E9")
	text.TextColor3 = Color3.fromHex("152534")
	text.Font = Enum.Font.GothamBold
	text.TextSize = 14
	text.Text = "А у вас есть вчера?"
	text.Parent = gui
	Instance.new("UICorner", text)
	return gui
end
return Figure
