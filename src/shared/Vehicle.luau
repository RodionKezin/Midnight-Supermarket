-- Fictional 1990s vehicles. +Z is the nose; build from a wheelbase rather
-- than scaling a single body to fit every parking space.
local Vehicle = {}
local Build = require(script.Parent.Build)
local M = Enum.Material
local A = CFrame.Angles

local function wheels(b, track, rear, front, r)
	for _, side in { -1, 1 } do
		for _, z in { rear, front } do
			local x = track * 0.5 * side
			b:round("Tyre", x, r, z, r, 0.81, "191B1E", "x", M.Rubber)
			b:round("Steel", x + 0.415 * side, r, z, r * 0.63, 0.089, "metal", "x", M.Metal)
			b:round("Hub", x + 0.48 * side, r, z, r * 0.32, 0.12, "iron", "x", M.Metal)
		end
	end
end
local function trim(b, width, z, y)
	b:box("Grille", 0, y, z, width, 0.91, 0.15, "rubber")
	for h = -1, 1 do
		b:box("Louvre", 0, y + h * 0.21, z + 0.098, width - 0.21, 0.058, 0.08, "metal", M.Metal)
	end
end

function Vehicle.car(parent, x, z, yaw, color, wagon)
	local b = parent:section(if wagon then "Estate" else "Saloon", x, -0.23, z, yaw)
	b:box("Hull", 0, 2.07, 0, 6.63, 1.98, 14.63, color, M.Metal, true)
	b:box("Belt", 0, 2.84, 0, 6.86, 0.43, 14.94, color, M.Metal)
	b:box("Hood", 0, 3.06, 5.51, 6.5, 0.21, 3.83, color, M.Metal, false, A(0.048, 0, 0))
	local roof = if wagon then 8.92 else 6.35
	local mid = 2.09 - roof / 2
	b:box("Cab", 0, 3.95, mid, 5.97, 1.85, roof, "202A32", M.Glass, true)
	b:box("Roof", 0, 4.97, mid, 6.18, 0.24, roof + 0.34, color, M.Metal)
	b:wedge("Windscreen", 0, 3.97, 3.14, 5.94, 1.82, 2.12, "283641", M.Glass, 180)
	b:wedge(
		"Hatch",
		0,
		3.97,
		mid - roof / 2 - (if wagon then 0.28 else 1.08),
		5.93,
		1.82,
		if wagon then 0.56 else 2.16,
		"202B36",
		M.Glass
	)
	for _, s in { -1, 1 } do
		b:box("Bumper", 0, 1.54, s * 7.36, 6.95, 0.51, 0.53, "rubber", M.Rubber)
		b:box("Chrome", 0, 1.75, s * 7.63, 6.36, 0.086, 0.032, "metal", M.Metal)
		b:box("Headlamp", s * 2.38, 2.45, 7.35, 1.65, 0.74, 0.22, "B1AC93", M.Glass)
		b:box("Signal", s * 3.21, 2.42, 7.29, 0.21, 0.64, 0.35, "mustard")
		b:box("Tail", s * 2.24, 2.47, -7.37, 2.14, 0.75, 0.21, "802E2A", M.Glass)
		b:box("Casing", s * 3.34, 2.11, 0, 0.16, 0.18, 14.51, "iron", M.Rubber)
		b:box("Post", s * 2.99, 3.95, -1.04, 0.15, 1.89, 0.24, color, M.Metal)
		b:box("Pillar", s * 2.94, 3.97, 3.14, 0.18, 0.2, 2.94, color, M.Metal, false, A(0.72, 0, 0))
		for _, dz in { -3.7, -0.49 } do
			b:box("Pull", s * 3.38, 2.67, dz, 0.15, 0.12, 0.75, "metal", M.Metal)
		end
		b:oval("Mirror", s * 3.37, 3.27, 2.4, 0.94, 0.51, 0.57, color, M.Metal)
		if wagon then
			b:box("Roof rack", s * 2.38, 5.24, mid, 0.12, 0.33, roof - 0.71, "iron")
		end
	end
	trim(b, 2.98, 7.39, 2.39)
	wheels(b, 6.22, -4.65, 4.69, 1.19)
	b:sign(if wagon then "WGT  993" else "CFN  386", 0, 1.6, 7.7, 1.76, 0.71, "paper", "sky", Enum.Font.Code)
	return b.parent
end

function Vehicle.truck(parent)
	local b = parent:section("Delivery", -13, -0.23, -56, 180)
	b:box("Chassis", 0, 1.84, 0.5, 7.79, 0.96, 22.61, "iron", M.Metal, true)
	b:box("Body", 0, 6.61, -2.8, 8.57, 8.73, 16.16, "B5AD90", M.Metal, true)
	b:box("Cab", 0, 4.07, 8.5, 8.06, 3.9, 6.17, "moss", M.Metal, true)
	b:box("Window", 0, 6.96, 8.02, 7.74, 2.1, 4.86, "ink", M.Glass)
	b:box("Cap", 0, 8.22, 8.11, 8.19, 0.55, 5.23, "moss", M.Metal)
	b:box("Roller", 0, 6.59, -10.95, 8, 8.11, 0.14, "metal", M.Metal)
	b:box("Board", 0, 2.52, -11.47, 8.51, 0.44, 1.6, "iron", M.DiamondPlate, true)
	for i = 1, 8 do
		b:box("Rib", 0, i * 0.9 + 2.53, -11.04, 7.77, 0.083, 0.09, "iron", M.Metal)
	end
	for _, s in { -1, 1 } do
		b:box("Latch", s * 2.63, 6.43, -11.16, 0.13, 7.41, 0.21, "ink")
		b:box("Stripe", s * 4.3, 5, -2.8, 0.082, 0.81, 16.14, "moss")
		b:box("Stop", s * 3.38, 2.89, -11.17, 1.11, 0.43, 0.16, "wine", M.Neon)
	end
	local paint = b:section("Fleet", -4.32, 7.58, -2.83, -90)
	paint:sign("N O R T H", 0, 0.53, 0, 12.43, 2.33, "B5AD90", "wine", Enum.Font.GothamBlack)
	paint:sign("COFFEE     •     PORTLAND", 0, -0.98, 0, 11.92, 0.66, "B5AD90", "moss")
	wheels(b, 7.45, -6.35, 8.88, 1.55)
end

function Vehicle.bus(parent)
	local b = parent:section("Last bus", 0, 0, 0)
	b:box("Body", 0, 3.13, 0, 8.85, 4.12, 30, "B0A282", M.Metal)
	b:box("Windows", 0, 6.76, 0, 8.78, 3.2, 29.75, "243440", M.Glass)
	b:box("Roof", 0, 8.81, 0, 9, 0.93, 30.06, "9B9684", M.Metal)
	b:box("Band", 0, 4.18, 0, 8.94, 0.97, 30.09, "wine")
	for i = -4, 4 do
		b:box("Pillar", 0, 6.76, i * 3.24, 8.92, 3.2, 0.19, "metal", M.Metal)
	end
	for _, s in { -1, 1 } do
		b:box("High beam", s * 3, 2.71, 15.08, 1.71, 0.79, 0.16, "F7DB92", M.Neon)
		b:box("Tail", s * 3, 3.07, -15.09, 1.1, 0.64, 0.17, "A4352B", M.Neon)
	end
	wheels(b, 8.32, -9.15, 7.19, 1.6)
	local near = b:section("Passenger side", 4.53, 0, 0, 90)
	near:sign("B I R C H    F A L L S    T R A N S I T", 1.54, 3.04, 0, 14.84, 1.03, "B0A282", "wine")
	near:sign("17   SALEM", -5.75, 7.53, 0.03, 5.41, 1.27, "ink", "yellow", Enum.Font.Code, true)
	near:box("Vestibule", -11.63, 4.69, 0, 3.66, 7.42, 0.15, "coal")
	for j = 1, 3 do
		near:box("Step", -11.63, 0.83 + j * 0.43, 0.15, 3.49, 0.15, 0.21, "metal")
	end
	local bulb = near:box("Step light", -11.63, 7.92, 0.12, 3.28, 0.33, 0.31, "cream", M.Neon)
	Build.light(bulb, "FFD38B", 13, 1.45, "bus")
	for _, side in { -1, 1 } do
		local leaf =
			near:section(if side == 1 then "Left leaf" else "Right leaf", -11.63 + side * 0.9, 4.59, 0.31)
		leaf:box("Door", 0, 0, 0, 1.8, 7.37, 0.14, "iron", M.Metal)
		leaf:box("Pane", 0, 1.12, 0.09, 1.51, 4.53, 0.08, "ink", M.Glass)
		leaf:box("Stripe", 0, -1.81, 0.09, 1.71, 0.36, 0.07, "mustard")
	end
	for i = -4, 2 do
		near:box(
			"Glass",
			i * 3.24 + 1.62,
			6.64,
			-0.078,
			2.94,
			2.67,
			0.058,
			if i % 3 == 0 then "70654C" else "3F4643",
			M.Glass
		)
		near:box("Rail", i * 3.24 + 1.62, 6.43, 0.003, 3.14, 0.105, 0.09, "iron")
	end
	b:box("Front bumper", 0, 1.66, 15.16, 9.1, 0.6, 0.5, "metal", M.Metal)
	b:box("Split", 0, 6.48, 15, 0.23, 3.45, 0.26, "metal")
	b:box("Plate", 0, 2.72, 15.09, 2.3, 0.95, 0.13, "paper")
	b:sign("17  /  BIRCH FALLS", 0, 8.51, 15.13, 8.15, 1.21, "coal", "yellow", Enum.Font.Code, true)
	return b.parent
end
return Vehicle
