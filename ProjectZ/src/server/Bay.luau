local Z = game:GetService("ReplicatedStorage").Z
local G = require(Z.Shared.Geometry)
local Finish = require(Z.Config.Finish)
local Bay = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local dark, silver, gold, cream = "142941", "9BBDC4", "F9BA44", "F6E8CA"
local function light(p, color)
	local l = Instance.new("PointLight")
	l.Shadows = false
	l.Range = 32
	l.Brightness = 1.35
	l.Color = G.color(color)
	l.Parent = p
	return l
end
function Bay.update(room, look)
	local options = Finish.resolve(look)
	for _, part in room.interior do
		if part.Name == "Lamp" then
			part.Color = G.color(options.lamp or "F4EDCA")
			if part:FindFirstChildOfClass("PointLight") then
				part.PointLight.Color = part.Color
			end
		elseif part.Name == "Deck" then
			part.Color = G.color(options.floor or "485561")
		else
			part.Color = G.color(options.wall or "29567A")
		end
	end
	room.logo.Text = options.emblem or "Z   /   GARAGE"
end
function Bay.build(parent, home, n)
	local f = C(1200 + ((n - 1) % 5) * 316, 45, 1160 + math.floor((n - 1) / 5) * 250)
	local m = G.group(parent, "Bay_" .. n)
	local room =
		{ host = home, frame = f, model = m, interior = {}, spawn = f * C(0, 4, 20), users = {}, slot = n }
	local function box(x, y, z, w, h, d, col, mat, solid, key)
		local part = G.box(m, f * C(x, y, z), V(w, h, d), col, mat, solid, key)
		if key then
			table.insert(room.interior, part)
		end
		return part
	end
	local function board(label, x, y, z, w)
		local bg = box(x, y, z, w, 2.37, 0.25, dark, M.Metal)
		return G.sign(bg, bg, label, cream, nil, Enum.NormalId.Back)
	end
	box(0, -1, 0, 89, 2, 61, dark, M.DiamondPlate, true, "Deck")
	box(0, 23, 0, 89, 1, 61, "394459", M.Metal, true)
	for _, sign in { -1, 1 } do
		box(0, 11, sign * 30, 89, 24, 1, dark, M.Concrete, true, "Panel")
		box(sign * 44, 11, 0, 1, 24, 61, dark, M.Concrete, true, "Panel")
		box(0, 2, sign * 29.36, 87, 4, 0.48, silver, M.Metal)
		box(0, 4.3, sign * 29.36, 87, 0.37, 0.48, gold, M.Metal)
		box(sign * 43.31, 2, 0, 0.5, 4, 59, silver, M.Metal)
		for j = -2, 2 do
			box(20 * j, 11, sign * 28.84, 1.26, 23, 1.32, dark, M.Metal, true)
			G.wedge(
				m,
				f * C(j * 20, 19, sign * 25) * A(0, if sign > 0 then math.pi else 0, math.pi),
				V(1.24, 6, 7.7),
				silver,
				M.Metal
			)
		end
		for row = -1, 1 do
			local strip = box(sign * 17, 20.31, row * 16, 24.6, 0.49, 1.3, cream, M.Neon, false, "Lamp")
			light(strip, cream)
			box(sign * 17, 20.85, row * 16, 25, 0.67, 1.94, dark, M.Metal)
		end
		local offset = sign * 25
		box(offset, 0.12, 7, 16, 0.25, 17, "223049", M.Metal, true)
		for _, side in { -1, 1 } do
			box(offset + side * 6, 0.26, 7, 0.32, 0.08, 16, gold)
			box(side * 12, 0.17, -4, 0.55, 0.35, 31, gold)
		end
		for i = 1, 3 do
			local y = 2.26 * i
			box(36 * sign, y, -26, 13, 0.52, 4, dark, M.Metal, true)
			for j = 1, 4 do
				box(
					(28.7 + j * 2.94) * sign,
					y + 1,
					-26,
					2.62,
					1.71,
					2.58,
					if (i + j) % 2 == 0 then "AF634A" else gold,
					M.WoodPlanks,
					true
				)
			end
		end
		for _, d in { -1, 1 } do
			G.round(m, f * C(37.5 * sign, 1.49, 4.2 * d), V(3.21, 3, 3), dark, M.Rubber, true)
			G.round(m, f * C(35.93 * sign, 1.49, 4.2 * d), V(0.22, 2.32, 2.32), silver, M.Metal)
		end
	end
	for j = -2, 2 do
		box(j * 19.2, 21.72, 0, 1.36, 1.97, 57.1, dark, M.Metal)
		box(j * 19.2, 21.3, 0, 1.52, 0.23, 57.2, silver, M.Metal)
	end
	for i = -3, 3 do
		box(i * 6.2, 12, 29.11, 5.9, 9, 0.29, "2C415B", M.Glass)
		box(i * 6.2, 11.6, 28.9, 0.21, 9.1, 0.29, cream, M.Metal)
	end
	-- Mechanical scissor lift on the centreline.
	for _, s in { -1, 1 } do
		for _, dir in { -1, 1 } do
			G.rod(m, f * V(4 * s, 0.07, -5 + dir * 3.7), f * V(4 * s, 1.22, -5 - dir * 3.7), 0.53, gold, M.Metal)
		end
	end
	G.post(m, f * C(0, 0.27, -5), 16, 0.54, dark, M.Metal, true)
	G.post(m, f * C(0, 1.29, -5), 14, 0.45, silver, M.Metal, true)
	G.post(m, f * C(0, 1.57, -5), 13.1, 0.17, "262F48", M.DiamondPlate, true)
	G.ring(m, f * C(0, 12, -27.79), 6.74, 0.77, 0.53, 24, gold, M.Metal)
	room.logo = board("Z   /   GARAGE", 0, 12, -27.1, 13).TextLabel
	room.logo.Name = "Emblem"
	board("01  /  WORKSHOP", -22, 9, -27.13, 14)
	board("02  /  CORE LAB", 22, 9, -27.13, 14)
	for _, x in { -22, 22 } do
		box(x, 2, -23, 14, 4, 5, silver, M.Metal, true)
		box(x, 4, -23, 15, 0.35, 5.31, gold, M.Metal, true)
	end
	for j = 1, 5 do
		box(-28.93 + 2.4 * j, 2, -20.4, 1.95, 3.25, 0.24, dark, M.Metal)
		box(-28.93 + 2.4 * j, 3, -20.21, 1, 0.17, 0.22, silver, M.Metal)
		G.rod(m, f * V(-29 + 2.31 * j, 4.14, -22), f * V(-28.8 + 2.31 * j, 6.4, -22), 0.29, dark, M.Metal)
	end
	G.post(m, f * C(22, 6, -23), 3.6, 3.5, "48BCDF", M.Glass).Transparency = 0.47
	G.post(m, f * C(22, 7.8, -23), 4.15, 0.33, silver, M.Metal)
	G.orb(m, f * C(22, 6, -23), V(2.2, 2.2, 2.2), "4CEADD", M.Neon)
	for j = -1, 1 do
		G.post(m, f * C(-33 + j * 6.5, 1.24, 20), 5.49, 2.5, dark, M.Metal, true)
		G.post(m, f * C(-33 + j * 6.5, 2.55, 20), 5.9, 0.3, silver, M.Metal)
	end
	box(31, 1.1, 21, 20, 2.2, 6, dark, M.Metal, true)
	box(31, 2.3, 21, 20.6, 0.4, 6.5, gold, M.Metal)
	board("PODIUM", 31, 6.43, 17.26, 11)
	Bay.update(room, home.p.look)
	return room
end
return Bay
