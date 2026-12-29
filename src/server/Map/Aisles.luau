local Shared = game.ReplicatedStorage.Shared
local Store = require(Shared.Store)
local Build = require(Shared.Build)
local Package = require(Shared.Packaging)
local M = Enum.Material
local F = Enum.NormalId

local function gondola(root, i, row)
	local b = root:section(row.title, row.x, 0, -1.5)
	local products = Store.departments[i].goods
	-- One hull per gondola. Only the front stock samples change on a sale.
	b:box("Core", 0, 2.77, 0, 3.42, 5.54, 14, "iron", M.Metal, true).Transparency = 1
	b:box("Pegboard", 0, 2.92, 0, 0.32, 5.64, 13.8, "8D8875", M.Metal)
	b:box("Toe", 0, 0.24, 0, 3.48, 0.48, 14, "iron")
	for _, z in { -6.84, -2.3, 2.3, 6.84 } do
		b:box("Upright", 0, 3.15, z, 0.48, 5.8, 0.19, "tile", M.Metal)
	end
	for tier = 1, 3 do
		local y = 0.55 + (tier - 1) * 1.77
		b:box("Lip", 0, y, 0, 3.51, 0.19, 14, "paper", M.Metal)
		for _, side in { -1, 1 } do
			local face = if side < 0 then -90 else 90
			local key = products[(tier + (if side == 1 then 1 else 0)) % 3 + 1]
			local key2 = products[(tier + (if side == 1 then 2 else 1)) % 3 + 1]
			for n = 1, 10 do
				local z = (n - 5.5) * 1.31
				local item = if n <= 5 then key else key2
				local pkg = Package(
					b,
					item,
					side * 1.12,
					y + 0.1,
					z,
					face + (if n == 5 then -9 else 0),
					n == 2 or n == 7
				)
				if n == 4 or n == 9 then
					pkg:SetAttribute("Stock", i * 10 + tier)
				end
			end
			for n, keyId in { key, key2 } do
				local z = if n == 1 then -3.2 else 3.2
				local price =
					b:box("Price", side * 1.78, y, z, 0.06, 0.34, 1.1, if n == 1 then "cream" else "paper")
				Build.text(
					price,
					Store.money(Store.products[keyId][3]),
					"ink",
					Enum.Font.Code,
					if side == 1 then F.Right else F.Left
				)
			end
		end
	end
	b:box("Rail", 0, 5.71, 0, 3.45, 0.14, 14, "metal", M.Metal)
	for _, side in { -1, 1 } do
		local cap = b:section("Endcap", 0, 0, side * 7.04, if side == 1 then 0 else 180)
		cap:box("End", 0, 3, 0, 3.58, 5.76, 0.14, row.color)
		cap:sign("0" .. i, 0, 4.62, 0.12, 2.57, 1.41, row.color, "cream", Enum.Font.GothamBlack)
		cap:sign(row.title, 0, 3.4, 0.12, 3.27, 0.72, row.color, "paper")
		cap:box("Keyline", 0, 2.84, 0.11, 2.77, 0.04, 0.04, "paper")
		local feature = Store.products[products[1]]
		cap:sign(
			feature[2] .. "   /   " .. Store.money(feature[3]),
			0,
			1.19,
			0.15,
			2.82,
			0.57,
			"paper",
			row.color,
			Enum.Font.ArialBold
		)
		cap:box("Sampler", 0, 1.58, 0.33, 2.84, 0.13, 0.63, "tile", M.Metal)
		if i == 1 then
			for _, dx in { -0.58, 0.58 } do
				cap:round("Display tin", dx, 2.15, 0.32, 0.455, 1.04, feature[5], "y")
			end
			cap:sign("COFFEE", 0, 2.18, 0.79, 2, 0.44, "wine", "cream")
		elseif i == 2 then
			cap:sign("2 FOR $1.49", 0, 2.13, 0.18, 2.48, 0.85, "mustard", "coal", Enum.Font.GothamBlack)
		else
			for j = -1, 1 do
				cap:box("Blister pack", j * 0.76, 2.18, 0.22, 0.67, 0.94, 0.15, "sky")
				cap:round("Battery", j * 0.76, 2.11, 0.37, 0.16, 0.64, "mustard")
			end
		end
	end
	for _, x in { -2.45, 2.45 } do
		b:round("Hang", x, 10, 4.8, 0.02, 2.8, "iron")
	end
	local sign = b:sign("0" .. i .. "    " .. row.title, 0, 8.35, 4.8, 6.46, 1.26, row.color, "cream")
	Build.text(sign, row.title, "cream", nil, F.Front)
end
return function(root)
	for i, row in Store.rows do
		gondola(root, i, row)
	end
end
