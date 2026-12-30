local Shared = game.ReplicatedStorage.Shared
local Build = require(Shared.Build)
local M = Enum.Material
local V = Vector3.new
local A = CFrame.Angles

local function worktop(b, w)
	b:box("Desk", 0, 3.04, 0, w, 0.25, 3.6, "wood", M.Wood, true)
	for _, s in { -1, 1 } do
		local x = (w / 2 - 1.14) * s
		b:box("Steel side", x, 1.47, 0, 2.1, 2.94, 3.5, "sage", M.Metal, true)
		for n = 1, 3 do
			b:box("Drawer", x, n * 0.84, 1.82, 1, 0.09, 0.18, "metal", M.Metal)
		end
	end
end

local function staff(root)
	local b = root:section("Break", 10, 0, -32)
	local side = b:section("Galley", -4.96, 0, 1.5, 90)
	worktop(side, 7)
	side:box("Brewer", 0.64, 4.4, 0.2, 1.64, 2.48, 1.4, "coal")
	side:round("Pot", 0.64, 3.79, 0.99, 0.61, 1, "glass", "y", M.Glass)
	side:box("Grip", 1.33, 3.86, 1, 0.26, 0.68, 0.27, "iron")
	side:box("Pilot", 0.52, 5.19, 0.92, 0.24, 0.1, 0.05, "yellow", M.Neon)
	for n = 1, 2 do
		side:round("Mug", -0.39 - n * 0.99, 3.58, 0.8, 0.38, 0.8, if n == 1 then "wine" else "paper")
		side:round("Coffee", -0.39 - n * 0.99, 3.99, 0.8, 0.32, 0.02, "3D2720")
	end
	local lockers = b:section("Lockers", 4.38, 0, 0.6, -90)
	for i = 1, 4 do
		local x = (i - 2.5) * 2.09
		lockers:box(
			"Locker",
			x,
			3.58,
			0,
			2.04,
			7.16,
			2.31,
			if i == 2 then "6D7B70" else "4B615B",
			M.Metal,
			true
		)
		lockers:sign(
			if i == 3 then "17" else "0" .. (i + 2),
			x,
			5.25,
			1.18,
			0.84,
			0.42,
			"paper",
			"coal",
			Enum.Font.Code
		)
		for j = 1, 3 do
			lockers:box("Vent", x, 5.61 + j * 0.16, 1.175, 1.21, 0.062, 0.063, "iron")
		end
		lockers:box("Latch", x + 0.65, 3.4, 1.23, 0.16, 0.77, 0.18, "metal", M.Metal)
	end
	b:box("Mat", 0, 0.027, 3.1, 5.4, 0.041, 4.2, "50504B", M.Fabric)
	b:sign("STAFF   /   17", 0, 9, -7.62, 6, 0.77, "moss", "paper")
	b:sign("TO SALES  >", 0, 8.95, 8.62, 5.75, 1, "wine", "paper", Enum.Font.ArialBold).CFrame = CFrame.new(
		10,
		8.95,
		-23.38
	) * A(0, math.pi, 0)
end

local function office(root)
	local b = root:section("Office", 21.5, 0, -37.5)
	worktop(b, 8.4)
	b:box("File", 0, 3.31, 0.75, 2.58, 0.26, 1.7, "wine", M.Fabric)
	b:box("Ledger", 0, 3.5, 0.76, 2.25, 0.13, 1.49, "paper", nil, false, A(0, 0.11, 0))
	b:sign("NOV  1989", 0, 3.58, 1.56, 1.92, 0.46, "cream", "wine", Enum.Font.Code)
	b:round("Lamp base", 2.89, 3.28, 0, 0.7, 0.22, "brass", "y", M.Metal)
	b:round("Stem", 2.89, 4.3, 0, 0.069, 2.12, "brass", "y", M.Metal)
	b:oval("Shade", 2.89, 5.45, 0.24, 2.37, 0.91, 1.59, "moss")
	local light = b:oval("Underside", 2.89, 5.21, 0.24, 2.16, 0.53, 1.32, "E4B876", M.Neon)
	Build.light(light, "FFC37E", 9, 1.1, "warm", true)
	local fax = b:section("Dispatch fax", -2.62, 3.18, 0.39)
	fax:box("Base", 0, 0.41, 0, 2.42, 0.81, 2.21, "tile")
	fax:box("Hood", 0, 1.03, -0.31, 2.42, 0.53, 1.28, "iron")
	fax:box("Outlet", 0, 0.81, 0.67, 1.66, 0.05, 0.14, "coal")
	fax:sign("FAX   /   02", 0, 0.46, 1.12, 1.6, 0.38, "ink", "led", Enum.Font.Code, true).Name = "FaxDisplay"
	fax:box("Ready", 0.93, 0.46, 1.13, 0.14, 0.17, 0.06, "led", M.Neon)
	local wall = root:section("Photos", 26.42, 0, -29, -90)
	wall:box("Pinboard", 0, 5, 0, 6.31, 4.97, 0.22, "8A6E48", M.Wood)
	wall:sign("FLOOR PLAN\n\n A  •  B  •  C", -1.84, 5, 0.19, 1.93, 3.3, "paper", "ink", Enum.Font.Code)
	wall:box("Polaroid", 0.68, 5, 0.19, 2.46, 2.93, 0.07, "paper")
	wall:box("Sky", 0.68, 5.2, 0.24, 2.18, 2.06, 0.05, "sky")
	wall:box("Trees", 0.68, 4.77, 0.28, 2.18, 1.1, 0.05, "moss")
	wall:box("Bus", 0.97, 4.89, 0.32, 1.58, 0.7, 0.04, "tile")
	wall:box("Windows", 0.97, 5.03, 0.36, 1.53, 0.28, 0.04, "ink")
	wall:box("Coat", 0.09, 4.7, 0.39, 0.36, 0.91, 0.04, "mustard")
	wall:round("Head", 0.09, 5.24, 0.43, 0.162, 0.06, "cream", "z").Name = "PhotoFace"
	wall:sign("RUTH   11/06", 0.68, 3.84, 0.29, 2.22, 0.4, "paper", "ink", Enum.Font.Code)
end

local function video(root)
	local b = root:section("Surveillance", 32.5, 0, -37.4)
	worktop(b, 8.62)
	for i = 1, 4 do
		local x, y = if i % 2 == 1 then -1.87 else 1.87, if i <= 2 then 4.58 else 7.32
		b:box("CRT", x, y, -0.12, 3.63, 2.68, 2.45, "iron")
		b:box("Rim", x, y, 1.15, 3.4, 2.46, 0.23, "coal")
		b:sign(
			"CAM  0" .. i .. "\n•   REC",
			x,
			y + 0.1,
			1.295,
			2.97,
			1.89,
			"172726",
			"led",
			Enum.Font.Code,
			true
		).Name = "Channel"
			.. i
		b:round("Knob", x + 1.11, y - 1.1, 1.34, 0.11, 0.17, "metal", "z")
	end
	b:box("Matrix", 0, 3.42, 1.52, 4.62, 0.47, 0.77, "iron")
	for i = 1, 8 do
		b:box("Key", i * 0.5 - 2.25, 3.69, 1.62, 0.37, 0.09, 0.34, if i == 4 then "wine" else "tile")
	end
	local shelf = b:section("Tape library", -4.39, 0, 6.51, 90)
	shelf:box("Library", 0, 3, 0, 5, 6, 1.39, "mahogany", M.Wood, true)
	for k = 1, 2 do
		for i = 1, 7 do
			shelf:box("VHS", i * 0.593 - 2.38, 1.35 + k * 1.84, 0.8, 0.53, 1.48, 0.64, "coal")
			shelf:box(
				"Label",
				i * 0.593 - 2.38,
				1.46 + k * 1.84,
				1.13,
				0.32,
				1.09,
				0.035,
				if i == 4 and k == 2 then "mustard" else "tile"
			)
		end
	end
end

local function utilities(root)
	local b = root:section("Breaker bank", -32, 0, -39.14)
	for _, i in { -1, 1 } do
		b:round("Conduit", i * 2.4, 6.52, 0, 0.145, 9.8, "metal", "y", M.Metal)
		b:round("Coupler", i * 2.4, 8.77, 0, 0.22, 0.38, "iron", "y", M.Metal)
		b:box("Meter", i * 3.63, 4.94, 0, 1.87, 3.13, 0.94, "sage", M.Metal, true)
		b:round("Gauge", i * 3.63, 5.44, 0.5, 0.61, 0.24, "paper", "z")
		b:box("Needle", i * 3.63, 5.5, 0.65, 0.055, 0.69, 0.08, "coal", nil, false, A(0, 0, 0.43 * i))
	end
	b:box("Panel", 0, 4.65, 0, 4, 5.31, 0.92, "iron", M.Metal, true)
	b:sign("MAIN  /  110V", 0, 6.58, 0.51, 3.58, 0.65, "mustard", "ink")
	for i = 1, 3 do
		local x = (i - 2) * 1.16
		b:box("Bank", x, 4.72, 0.5, 0.96, 2.37, 0.18, "coal")
		b:box("Lever" .. i, x, 4.93, 0.78, 0.78, 0.52, 0.47, "wine")
		b:round("Relay" .. i, x, 5.61, 0.66, 0.132, 0.18, "led", "z", M.Neon)
		b:sign(({ "ICE", "HALL", "BAY" })[i], x, 3.06, 0.51, 1, 0.51, "paper", "ink", Enum.Font.Code)
	end
	local u = root:section("Utility", -20, 0, -38.38)
	u:box("Sink", -2.93, 2.47, 0.42, 3.59, 1.49, 1.97, "metal", M.Metal, true)
	u:round("Tap", -2.93, 3.92, 0, 0.101, 1.91, "iron", "y", M.Metal)
	u:box("Spout", -2.93, 4.82, 0.34, 0.21, 0.18, 0.81, "metal", M.Metal)
	u:round("Bucket", 0.24, 0.84, 1.15, 1.1, 1.68, "mustard")
	u:round("Water", 0.24, 1.69, 1.15, 0.97, 0.05, "sky")
	local mop = u:section("Mop", 0, 0, 1.12)
	mop:rod("Shaft", V(0.11, 1.35, 0), V(-0.56, 6.4, 0.37), 0.15, "wood", M.Wood)
	mop:box("Grip", -0.52, 6.19, 0.32, 0.24, 0.67, 0.26, "moss")
	u:box("Out of order", 3.44, 2, 0.38, 2.14, 4, 0.46, "mustard", nil, false, A(0.13, 0, 0))
	u:sign("CAUTION\nWET FLOOR", 3.44, 2.83, 0.8, 1.87, 1.31, "mustard", "ink")
end

local function stock(root)
	local b = root:section("Receiving", -7, 0, -36.3)
	b:box("Pallet", 0, 0.34, 0, 7, 0.68, 3.46, "wood", M.WoodPlanks, true)
	for j = 1, 2 do
		for i = -1, 1 do
			local x, y = i * 2.17, 1.31 + (j - 1) * 1.72
			b:box("Carton", x, y, 0, 2.1, 1.69, 2.82, "A67F54", M.Wood, true)
			b:box("Tape", x, y, 0, 0.24, 1.72, 2.87, "BCA67B")
			b:sign("MS  •  17", x - 0.32, y + 0.22, 1.46, 1.22, 0.48, "paper", "coal", Enum.Font.Code)
		end
	end
	b:sign("STORE  SUPPLIES", 0, 6, -3.16, 7.81, 1.16, "moss")
	local rack = b:section("Shelving", -5.6, 0, 5.4, 90)
	rack:box("Bins", 0, 3.59, 0, 10.27, 7.18, 1.78, "iron", M.Metal, true)
	for k = 1, 3 do
		rack:box("Shelf", 0, (k - 1) * 2 + 0.69, 0.91, 10.3, 0.13, 1.61, "mustard", M.Metal)
		for i = -1, 1 do
			rack:box(
				"Tub",
				i * 3.3,
				(k - 1) * 2 + 1.61,
				1.07,
				3.14,
				1.48,
				1.12,
				if k == 2 then "sage" else "sky"
			)
			rack:box("Grip", i * 3.3, (k - 1) * 2 + 1.82, 1.65, 1.1, 0.26, 0.09, "ink")
		end
	end
	for _, z in { -39.49, -40.53 } do
		local key = b:box("Door bell", 10.54, 4.26, z + 36.3, 0.6, 1.3, 0.19, "coal")
		b:round("Switch", 10.54, 4.26, key.CFrame.Position.Z + 36.3, 0.207, 0.33, "mustard", "z")
	end
end
return function(root)
	staff(root)
	office(root)
	video(root)
	utilities(root)
	stock(root)
	local b = root:section("Staff hall", 0, 0, -19.5)
	for i, x in { -12, 17 } do
		local sign = b:section("Directions", x, 8.14, 0, if i == 1 then 90 else -90)
		sign:sign(if i == 1 then "POWER  /  MOPS" else "OFFICE  /  CCTV", 0, 0, 0, 5.41, 1, "moss", "cream")
	end
	local guide = b:section("Wayfinding", 10, 6.17, 3.13, 180)
	guide:sign("SALES FLOOR    >", 0, 0, 0, 6.6, 1.26, "moss", "paper")
	for z = -1, 1 do
		b:box("Utility run", 0, 10.98, z * 0.29 + 2.21, 75, 0.12, 0.13, "metal", M.Metal)
	end
end
