local Shared = game.ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Package = require(Shared.Packaging)
local Store = require(Shared.Store)
local M, F = Enum.Material, Enum.NormalId
local A = CFrame.Angles

local function cooler(root)
	local b = root:section("Cold bank", -36.15, 0, -3, 90)
	b:box("Carcass", 0, 4.12, -0.99, 23.85, 8.24, 1.08, "iron", M.Metal, true)
	b:box("Plinth", 0, 0.68, 0, 23.9, 1.36, 3.06, "ink", M.Metal, true)
	for i, title in { "SODA", "DAIRY", "DAIRY", "FROZEN" } do
		local u = b:section(title, i * 6 - 15, 0, 0)
		u:box("Glass", 0, 4.12, 1.52, 5.93, 5.86, 0.11, "688387", M.Glass, true).Transparency = 0.76
		u:box("Seal", -2.92, 4.2, 1.5, 0.2, 6.15, 0.34, "metal", M.Metal)
		u:round("Handle", -2.35, 4.3, 1.79, 0.069, 2.3, "paper", "y", M.Metal)
		u:sign(title, 0, 7.68, 1.35, 5.94, 1.31, "sky", "paper", Enum.Font.GothamBlack, true)
		u:box("Light", 0, 6.93, 1.27, 5.56, 0.13, 0.28, "C9DAD8", M.Neon):SetAttribute("Circuit", "sales")
		for k = 1, 3 do
			local y = 1.32 + (k - 1) * 1.8
			u:box("Tray", 0, y, 0.55, 5.77, 0.15, 1.78, "tile", M.Metal)
			local product = if i == 4 then "ice" elseif i == 1 or (i == 2 and k == 1) then "soda" else "milk"
			for j = 1, 4 do
				local x = j * 1.22 - 3.05
				local unit = Package(u, product, x, y + 0.09, 0.61, 0, j == 1)
				if j == 3 then
					unit:SetAttribute("Stock", 40 + k)
				end
				if i == 4 then
					Package(u, product, x, y + 0.59, 0.61, 0, false)
				end
			end
			u:sign(
				Store.money(Store.products[product][3]),
				0.4,
				y,
				1.44,
				1.17,
				0.33,
				"paper",
				"coal",
				Enum.Font.Code
			)
		end
		u:box("Vent", 0, 0.63, 1.55, 5.15, 0.65, 0.09, "coal")
		for h = 1, 3 do
			u:box("Fin", 0, 0.26 + h * 0.18, 1.61, 5.15, 0.06, 0.1, "iron")
		end
	end
	b:box("Thermostat", -4, 4.14, 1.8, 1.67, 1.12, 0.36, "tile")
	b:sign("38 F", -4, 4.2, 2.01, 1.31, 0.59, "ink", "led", Enum.Font.Code, true).Name = "Degrees"
end

local function orchard(root)
	local b = root:section("Orchard", 26, 0, -1)
	b:box("Bin", 0, 1.24, 0, 4.78, 2.48, 11.8, "mahogany", M.WoodPlanks, true)
	for n, key in { "apple", "pear", "lemon" } do
		local z = (n - 2) * 3.8
		b:box("Insert", 0, 2.52, z, 4.6, 0.14, 3.51, "moss")
		for side = -1, 1, 2 do
			b:box("Cleat", side * 2.37, 2.62, z, 0.12, 0.71, 3.7, "wood", M.Wood)
			local price = b:box("Price", side * 2.47, 2.12, z, 0.12, 0.94, 2.43, "ink")
			Build.text(
				price,
				string.upper(key) .. "\n" .. Store.money(Store.products[key][3]),
				"paper",
				Enum.Font.Code,
				if side == -1 then F.Left else F.Right
			)
		end
		b:box("Divider", 0, 2.71, z - 1.88, 4.8, 0.64, 0.12, "wood", M.Wood)
		local color = Store.products[key][5]
		for x = -2, 2 do
			for j = -1, 1 do
				local p = b:oval(
					"Orchard",
					x * 0.86 + j * 0.07,
					2.95 + 0.06 * math.cos(x + j),
					z + j * 0.89,
					0.87,
					if n == 3 then 0.69 else 0.89,
					0.92,
					color
				)
				if j == 0 then
					p.Color = p.Color:Lerp(Build.color("mustard"), 0.18)
				end
			end
		end
		for j = 1, 3 do
			local fruit = Package(b, key, j - 2, 3.31, z - 0.45, j * 40, false)
			fruit:SetAttribute("Stock", 60 + n)
		end
	end
	b:sign("FARM  /  DIRECT", 0, 2.1, 5.95, 4.46, 1.16, "moss", "paper")
	b:box("End", 0, 2.69, 5.65, 4.8, 0.64, 0.13, "wood", M.Wood)
	b:round("Scale", 0, 4.5, 5, 0.08, 3.4, "metal", "y", M.Metal)
	b:round("Scale face", 0, 5.68, 5, 0.69, 0.41, "paper", "z")
	b:box("Needle", 0, 5.69, 5.22, 0.055, 1, 0.05, "wine", nil, false, A(0, 0, 0.5))
end

local function bakery(root)
	local b = root:section("River bakery", 36, 0, -3, -90)
	b:box("Back", 0, 4, -1.42, 22, 8, 0.4, "mahogany", M.Wood, true)
	b:box("Cabinet", 0, 1.33, 0, 21.98, 2.66, 3.14, "wood", M.WoodPlanks, true)
	b:sign(
		"R I V E R     B A K E H O U S E",
		0,
		7.53,
		0.5,
		19.6,
		1.53,
		"mahogany",
		"cream",
		Enum.Font.ArialBold
	)
	for i = -6, 6 do
		b:box(
			"Awning",
			i * 1.61,
			6.5,
			0.31,
			1.61,
			0.13,
			3.6,
			if i % 2 == 0 then "wine" else "paper",
			M.Fabric,
			false,
			A(0.29, 0, 0)
		)
	end
	for i = 1, 3 do
		local u = b:section("Breadcase", i * 7 - 14, 0, 0.14)
		local key = ({ "bread", "bagel", "pie" })[i]
		u:box("Shade", 0, 5.86, 0.51, 6.57, 0.11, 0.34, "E2B47D", M.Neon):SetAttribute("Circuit", "warm")
		u:box("Glass", 0, 4.19, 1.31, 6.93, 2.96, 0.08, "ACADA6", M.Glass, true).Transparency = 0.81
		u:box("Side", -3.45, 4.26, 0, 0.14, 3.26, 3.06, "mahogany", M.Wood)
		for level = 1, 2 do
			local y = 2.61 + (level - 1) * 1.3
			u:box("Tray", 0, y, 0, 6.83, 0.14, 2.46, "metal", M.Metal)
			for j = 1, 5 do
				local pkg = Package(u, key, (j - 3) * 1.21, y + 0.08, 0.25, if j == 1 then 11 else 0, j == 2)
				if j == 4 then
					pkg:SetAttribute("Stock", 50 + i)
				end
			end
		end
		u:sign(
			string.upper(key) .. "  /  " .. Store.money(Store.products[key][3]),
			0,
			2,
			1.6,
			4.6,
			0.95,
			"paper",
			"mahogany"
		)
	end
end

local function backWall(root)
	local b = root:section("Transit mural", 0, 0, -15.5)
	b:box("Border", -21, 6, 0, 33, 3.85, 0.12, "moss")
	b:box("Stripe", -21, 4.37, 0.1, 33, 0.12, 0.16, "mustard")
	b:sign("B I R C H     F A L L S", -27, 6.1, 0.14, 13.7, 1.84, "moss", "cream", Enum.Font.ArialBold)
	b:sign("OREGON  /  EST. 1962", -11, 6.1, 0.14, 10.6, 1.1, "moss", "cream")
	b:round("Clock rim", -18, 7.25, 0.14, 1.83, 0.36, "coal", "z")
	b:round("Face", -18, 7.25, 0.35, 1.65, 0.07, "cream", "z")
	for i = 0, 11 do
		local angle = i * math.pi / 6
		b:box(
			"Mark",
			-18 + math.sin(angle) * 1.38,
			7.25 + math.cos(angle) * 1.38,
			0.419,
			0.085,
			if i % 3 == 0 then 0.38 else 0.17,
			0.03,
			"ink",
			nil,
			false,
			A(0, 0, -angle)
		)
	end
	b:box("Minute", -18, 7.83, 0.45, 0.075, 1.35, 0.045, "wine")
	b:box("Hour", -18, 7.59, 0.47, 0.12, 0.94, 0.04, "ink")
	b:box("Second", -18, 7.71, 0.495, 0.037, 1.87, 0.028, "mustard")
	b:round("Boss", -18, 7.25, 0.51, 0.115, 0.1, "coal", "z")
	-- Small end-of-night sale next to the office passage.
	local endcap = root:section("Clearance", 19, 0, -14)
	endcap:box("Case", 0, 1.28, 0, 9, 2.56, 3.35, "mahogany", M.Wood, true)
	endcap:sign("LAST  CHANCE   /   2 FOR 1", 0, 1.64, 1.7, 8.4, 1.18, "wine", "cream")
	for n = -3, 3 do
		Package(endcap, "oats", n * 1.1, 2.57, 0.6, 0, n % 2 == 0)
	end
	b:sign("BAKED HERE    •    EVERY MORNING", 21, 6.58, 0, 23, 1.72, "wine", "cream", Enum.Font.ArialBold)
end
return function(root)
	cooler(root)
	orchard(root)
	bakery(root)
	backWall(root)
end
