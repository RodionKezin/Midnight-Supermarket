local Shared = game.ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Vehicle = require(Shared.Vehicle)
local M = Enum.Material
local A = CFrame.Angles
local V = Vector3.new

local function cart(root, x, z, yaw)
	local b = root:section("Cart", x, 0, z, yaw)
	b:box("Base", 0, 1.93, 0, 2.16, 0.14, 3.25, "metal", M.DiamondPlate)
	b:box("Bottom", 0, 0.64, 0, 2.01, 0.14, 3.15, "iron", M.Metal)
	for _, side in { -1, 1 } do
		b:rod("Prop", V(side, 0.55, 1.36), V(side, 3.62, 1.96), 0.111, "metal")
		b:rod("Prop", V(side, 0.55, -1.45), V(side, 3.26, -1.7), 0.1, "metal")
		b:box("Rim", side, 3.26, 0, 0.12, 0.11, 3.54, "metal", M.Metal)
		for _, y in { 2.35, 2.8 } do
			b:box("Wire", side, y, 0, 0.06, 0.06, 3.31, "metal", M.Metal)
		end
		for _, dz in { -1.21, 1.21 } do
			b:round("Roller", side, 0.32, dz, 0.28, 0.24, "rubber", "x", M.Rubber)
		end
		for i = -2, 2 do
			b:box("Wire", side, 2.59, i * 0.56, 0.05, 1.33, 0.05, "metal", M.Metal)
		end
		b:box("End", 0, 3.26, side * 1.66, 2.04, 0.11, 0.1, "metal", M.Metal)
	end
	b:round("Handle", 0, 3.62, 1.94, 0.11, 2.29, "wine", "x")
	b:box("Seat", 0, 2.73, 1.21, 1.74, 0.77, 0.14, "wine")
	return b
end

local function lamp(b, x, z, yaw)
	local pole = b:section("Sodium", x, -0.24, z, yaw)
	pole:box("Bollard", 0, 1.1, 0, 1.22, 2.2, 1.22, "tile", M.Concrete, true)
	pole:round("Post", 0, 9.27, 0, 0.174, 16.84, "iron", "y", M.Metal)
	pole:rod("Neck", V(0, 17.5, 0), V(0, 18.47, 2.53), 0.29, "metal")
	pole:box("Case", 0, 18.45, 3.46, 1.52, 0.5, 2.75, "iron", M.Metal)
	local l = pole:oval("Bulb", 0, 18.13, 3.47, 1.33, 0.39, 2.49, "EFC58A", M.Neon)
	Build.light(l, "FFC082", 31, 2.47, "street")
end

local function stop(b)
	local post = b:section("Route 17", 17, -0.22, 43)
	post:round("Stem", 0, 4.58, 0, 0.115, 9.18, "metal", "y", M.Metal)
	post:box("Schedule", 0, 4.73, 0, 2.55, 3.5, 0.27, "iron", M.Metal, true)
	for _, s in { 0, 180 } do
		local board = post:section("Times", 0, 0, 0, s)
		board:sign("17", 0, 8.22, 0.23, 2.85, 2.92, "wine", "paper", Enum.Font.GothamBlack, true)
		board:sign("BIRCH FALLS\n—\nEND OF LINE", 0, 4.73, 0.18, 2.29, 3.18, "paper", "ink", Enum.Font.Code)
	end
	local bench = b:section("Waiting", 22, -0.23, 43)
	for _, x in { -3, 3 } do
		bench:box("Foot", x, 0.84, 0, 0.55, 1.72, 2, "tile", M.Concrete, true)
	end
	for i = -1, 1 do
		bench:box("Slat", 0, 1.69, i * 0.68, 7.61, 0.17, 0.61, "wood", M.Wood, true)
		bench:box("Back", 0, 2.91 + i * 0.63, -1.09, 7.61, 0.54, 0.18, "wood", M.Wood, true, A(-0.16, 0, 0))
	end
	bench:box("Forgotten paper", 1, 1.84, 0, 1.54, 0.14, 1.94, "paper", nil, false, A(0.02, 0.42, 0))
end

local function dock(b)
	Vehicle.truck(b)
	for x = -10, 10, 4 do
		b:box("Safety hatch", x, -0.22, -48.83, 0.21, 0.027, 5.25, "9F8751", M.Concrete, false, A(0, -0.6, 0))
	end
	b:box("Bay line", 0, -0.22, -51, 23, 0.028, 0.19, "B79968", M.Concrete)
	b:box("Retaining wall", 0, 2.74, -67, 157, 6.21, 0.67, "384448", M.Concrete)
	for i = -3, 3 do
		local x = i * 21
		b:box(
			"Freight building",
			x,
			5,
			-92 + math.sin(i * 5) * 7,
			23,
			20 + i % 3 * 6,
			21,
			"272E36",
			M.Concrete
		)
	end
	b:box("Embankment", 0, -1.47, -93, 304, 1.47, 81, "283539", M.Grass)
	b:box("Dock", -1, -0.24, -43, 23, 0.47, 6, "iron", M.Concrete, true)
	b:box("Carton", -6, 1.35, -47.7, 3.4, 3.18, 2.19, "wood", M.Wood, true)
	b:box("Tape", -6, 1.35, -47.7, 0.38, 3.26, 2.24, "tile")
	b:sign("B F   /   IN", -5.34, 2.27, -46.55, 1.16, 0.49, "paper", "ink", Enum.Font.Code).Name = "Manifest"
	b:box("Clipboard", -6, 3.04, -47.45, 1.34, 0.17, 1.75, "paper", nil, false, A(-0.1, -0.25, 0))
	local light = b:box("Porch", 1.2, 8.58, -40.66, 3.23, 0.35, 0.38, "ECC894", M.Neon)
	Build.light(light, "F5BC81", 20, 2, "service")
	for _, x in { -32, -23 } do
		b:box("Dumpster", x, 1.79, -44, 6.78, 3.92, 5.11, "364D46", M.Metal, true)
		b:box("Lid", x, 3.94, -44, 7.05, 0.46, 5.23, "ink", M.DiamondPlate, false, A(-0.09, 0, 0))
		for _, s in { -1, 1 } do
			b:box("Socket", x + 3.44 * s, 2.05, -44, 0.31, 0.61, 4.84, "iron", M.Metal)
		end
	end
	b:box("Fence", 24, 3.7, -47, 21, 7.56, 0.25, "iron", M.Metal, true)
	for i = 1, 9 do
		b:box("Post", i * 2.32 + 12, 4, -47, 0.17, 8.13, 0.39, "metal", M.Metal)
	end
end

local function horizon(b)
	b:box("Cut bank", 0, -1.59, 8, 348, 1.16, 321, "202A30", M.Grass)
	-- Sparse, fixed skyline. No gameplay random draws at construction time.
	for i = -4, 4 do
		local h = ({ 23, 13, 29, 34, 21, 42, 18, 16, 28 })[i + 5]
		local x = i * 22
		b:box("Industrial", x, h / 2 - 1, 110 + 6 * (i % 3), 21.5, h, 22, "232934", M.Concrete)
		for j = 1, 3 do
			b:box(
				"Windows",
				x - 7 + 4 * j,
				h - 5 - 4 * ((i * j) % 3),
				98.85 + 6 * (i % 3),
				2.94,
				1.46,
				0.32,
				if j == 1 then "75624C" else "3D464B",
				M.Neon
			)
		end
	end
	for i = 0, 3 do
		for j = -5, 5 do
			local h = 15 + ((i + 1) * 7 + j * 11) % 17
			local along = j * 15 + math.sin(j * 7) * 4
			local far = 74 + 5 * math.cos(j * 9)
			local x = if i < 2 then along else (if i == 2 then -far else far)
			local z = if i < 2 then (if i == 0 then 16 + far else -far) else along
			local tree = b:section("Fir", x, -0.5, z, j * 49)
			tree:round("Trunk", 0, h * 0.23, 0, 0.53, h * 0.47, "352F2A", "y", M.Wood)
			for n = 1, 2 do
				local width = if n == 1 then 6.43 else 4.51
				local y = if n == 1 then h * 0.48 else h * 0.75
				for _, turn in { 0, 180 } do
					tree:wedge(
						"Bough",
						0,
						y,
						if turn == 0 then -width / 2 else width / 2,
						width * 1.43,
						h * 0.55,
						width,
						if n == 1 then "1F3030" else "243735",
						M.Grass,
						turn
					)
				end
			end
		end
	end
	for _, x in { -61, -20, 22, 65 } do
		b:round("Utility pole", x, 11.77, 78, 0.29, 24, "mahogany", "y", M.Wood)
		b:box("Crossarm", x, 22, 78, 0.37, 0.3, 5.9, "wood", M.Wood)
		if x < 65 then
			local nextX = if x == -61 then -20 elseif x == -20 then 22 else 65
			for _, z in { 76, 80 } do
				local mid = V((x + nextX) * 0.5, 19.87, z)
				b:rod("Wire", V(x, 22, z), mid, 0.074, "rubber")
				b:rod("Wire", mid, V(nextX, 22, z), 0.074, "rubber")
			end
		end
	end
end

return function(root)
	local b = root:section("Route 17", 0, 0, 0)
	local road = b:box("Highway", 0, -0.23, 67, 183, 0.12, 18, "20272D", M.Asphalt)
	road.Reflectance = 0.11
	for i = -7, 7 do
		b:box("Dash", i * 12, -0.16, 67, 6, 0.021, 0.17, "9B8143")
	end
	for _, z in { 59, 75 } do
		b:box("Edge", 0, -0.16, z, 182, 0.023, 0.18, "9B988F")
	end
	for _, x in { -51, -40, -29, -18, -7, 31, 42, 53 } do
		b:box("Stripe", x, -0.217, 45, 0.19, 0.028, 18.4, "A09D86", M.Concrete)
		b:box("Stop", x + 5.5, 0.02, 36.4, 6.64, 0.48, 0.75, "817E73", M.Concrete, true)
	end
	for i = 0, 4 do
		b:box("Crossing", 5, -0.199, 35 + i * 4, 7.16, 0.03, 1.21, "87867E")
	end
	-- Smooth, broken patches catch sky and the sodium light.
	for i, p in
		{
			{ -22, 49, 10, 4 },
			{ -2, 36, 9, 2.1 },
			{ 8, 54, 17, 5 },
			{ 29, 36, 6, 3 },
			{ -31, 37, 10, 2.7 },
			{ 1, -49, 9, 3 },
			{ -46, 6, 6, 12 },
			{ 42, 14, 5, 16 },
		}
	do
		local puddle = b:oval(
			"Water",
			p[1],
			-0.218,
			p[2],
			p[3],
			0.058,
			p[4],
			"3B4850",
			M.SmoothPlastic,
			A(0, i * 0.17, 0)
		)
		puddle.Reflectance = 0.22
		puddle.Transparency = 0.26
	end
	Vehicle.car(b, -34, 45, 178, "663D40", true)
	Vehicle.car(b, 36.5, 46, 183, "365263", false)
	Vehicle.car(b, -45.5, 45, 3, "A49578", false)
	for _, v in
		{
			{ -29, 36, 0 },
			{ 28, 34, 0 },
			{ -45, -21, 95 },
			{ 47, -15, -90 },
			{ 13, 77, 180 },
			{ -39, 77, 180 },
		}
	do
		lamp(b, table.unpack(v))
	end
	for i = 1, 3 do
		cart(b, -25 + i * 2.7, 29.63, 0)
	end
	cart(b, -10, 35.47, 36).parent.Name = "LooseCart"
	for _, x in { -24, -14 } do
		b:box("Barrier", x, 0.96, 29.47, 0.21, 2.05, 5, "metal", M.Metal, true)
	end
	b:sign("CARTS", -19, 3.9, 28, 7, 1.11, "wine", "cream")
	stop(b)
	dock(b)
	horizon(b)
	for _, wall in { { 0, 57, 120, 1 }, { 0, -65, 120, 1 }, { -60, -4, 1, 122 }, { 60, -4, 1, 122 } } do
		b:box("Boundary", wall[1], 14, wall[2], wall[3], 29, wall[4], "iron", nil, true).Transparency = 1
	end
end
