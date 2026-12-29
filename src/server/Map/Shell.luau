local Build = require(game.ReplicatedStorage.Shared.Build)
local M = Enum.Material
local A = CFrame.Angles
local function divider(b, x, z, w, d)
	b:box("Wall", x, 5.72, z, w, 11.44, d, "B6B399", M.Concrete, true)
	b:box("Wainscot", x, 1.7, z, w + 0.04, 3.4, d + 0.04, "66756C", M.Wood)
	b:box("Dado", x, 3.42, z, w + 0.12, 0.13, d + 0.12, "mahogany", M.Wood)
	b:box("Kick", x, 0.32, z, w + 0.09, 0.64, d + 0.09, "iron", M.Rubber)
end
local function doorway(b, x, z, left, right, w, title)
	local a, c = x - w * 0.5, x + w * 0.5
	divider(b, (left + a) * 0.5, z, a - left, 0.5)
	divider(b, (right + c) * 0.5, z, right - c, 0.5)
	b:box("Lintel", x, 9.95, z, w, 3, 0.5, "tile", M.Concrete, true)
	for _, side in { -1, 1 } do
		b:box("Casing", x + w * 0.5 * side, 4.23, z, 0.22, 8.46, 0.78, "iron", M.Metal, true)
	end
	b:box("Frame", x, 8.44, z, w + 0.2, 0.18, 0.8, "iron")
	b:sign(title, x, 9.25, z + 0.32, w + 0.65, 1.1, "moss", "paper")
end
local function strip(b, x, z, group, color, power, turn)
	local unit = b:section("Ballast", x, 10.8, z, turn)
	unit:box("Casing", 0, 0.13, 0, 6.42, 0.34, 1.44, "metal", M.Metal)
	for _, dz in { -0.34, 0.34 } do
		local p = unit:round("Fluorescent", 0, -0.08, dz, 0.099, 6, color, "x", M.Neon)
		p:SetAttribute("Circuit", group)
		if dz > 0 and power > 0 then
			Build.light(p, color, if group == "sales" then 21 else 14, power, group)
		end
	end
end

return function(root)
	local b = root:section("Building", 0, 0, 0)
	b:box("Floor", 0, -0.42, -7, 76, 0.84, 66, "A5A69C", M.Concrete, true)
	b:box("Vinyl", 0, -0.085, 5, 75.5, 0.2, 41.5, "B9B8AA", M.SmoothPlastic)
	for x = -36, 36, 4 do
		b:box("Grout", x, 0.018, 5, 0.025, 0.015, 41.2, "8F9189")
	end
	for z = -14, 25, 4 do
		b:box("Grout", 0, 0.018, z, 75.4, 0.015, 0.025, "8F9189")
	end
	for _, x in { -24, 16 } do
		b:box("Inlay", x, 0.033, -1, 0.3, 0.016, 29, "7B5046")
		b:box("Pin", x + 0.28, 0.033, -1, 0.09, 0.016, 29, "7B5046")
	end
	b:box("Ceiling", 0, 11.86, -7, 77, 0.86, 67, "888B80", M.Concrete, true)
	for x = -36, 37, 6 do
		b:box("T-bar", x, 11.39, 5, 0.085, 0.11, 41, "6C7269", M.Metal)
	end
	for z = -15, 26, 6 do
		b:box("T-bar", 0, 11.39, z, 75, 0.11, 0.09, "6C7269", M.Metal)
	end
	for _, x in { -38, 38 } do
		divider(b, x, -7, 0.62, 66)
	end
	doorway(b, 0, -16, -38, 38, 8, "EMPLOYEES  ONLY")
	local exit = b:box("Exit", 0, 8.96, -16.38, 6.5, 1, 0.1, "wine")
	Build.text(exit, "SALES  FLOOR", "cream", Enum.Font.GothamBold, Enum.NormalId.Front, true)
	local rooms = {
		{ -38, -26, -32, "POWER" },
		{ -26, -14, -20, "SUPPLY" },
		{ -14, 4, -5, "STOCK" },
		{ 4, 16, 10, "STAFF" },
		{ 16, 27, 21.5, "OFFICE" },
		{ 27, 38, 32.5, "CCTV" },
	}
	for i, r in rooms do
		doorway(b, r[3], -23, r[1], r[2], if i == 3 then 7 else 5, r[4])
		if i > 1 then
			divider(b, r[1], -31.5, 0.5, 17)
		end
		strip(
			b,
			r[3],
			-31,
			if i == 4 or i == 5 then "warm" else "service",
			if i == 4 or i == 5 then "FFCD93" else "CBD8CD",
			1.75,
			90
		)
	end
	doorway(b, 0.5, -40, -38, 38, 5, "RECEIVING")
	for _, x in { -28, -10, 10, 28 } do
		strip(b, x, -19.5, "service", "D6D1B6", 1.22)
	end
	for i, x in { -28, -12, 3, 19, 32 } do
		for j, z in { -9, 3, 17 } do
			local color = if i == 5 then "FBD9A4" elseif i == 1 then "C4D6DF" else "E2E1D0"
			strip(b, x, z, "sales", if j == 2 then "DBE4D9" else color, 1.5, if j == 3 then 0 else 90)
		end
	end
	-- Amber pilot lamps keep evacuation paths legible during a brownout.
	for _, x in { -21, 2, 24 } do
		local p = b:box("Pilot", x, 7, -15.55, 1.6, 0.43, 0.38, "D9995D", M.Neon)
		Build.light(p, "FFC182", 16, 0.16, "backup")
	end
	local time = b:section("TimeOffice", 10, 0, -39)
	time:box("Punch clock", 0, 4.55, 0, 2.23, 2.95, 0.71, "5B695E", M.Metal, true)
	time:box("Trim", 0, 5.18, 0.37, 1.88, 1.12, 0.09, "paper")
	local p = time:sign("23:47", 0, 5.2, 0.44, 1.63, 0.68, "ink", "led", Enum.Font.Code, true)
	p.Name = "PunchTime"
	time:box("Slot", 0, 4.22, 0.36, 1.28, 0.2, 0.22, "coal")
	time:box("PunchCard", 0, 4.56, 0.54, 0.88, 0.85, 0.052, "cream", nil, false, A(0.24, 0, 0))
	time:round("Key", 0.75, 3.67, 0.37, 0.14, 0.2, "wine", "z")
	time:sign("PUNCH  IN", 0, 6.69, 0.13, 3.4, 0.69, "wine", "cream")
	local frame = time:box("Cork", -3.6, 5, -0.3, 3.52, 3.1, 0.24, "wood", M.Wood)
	frame.CastShadow = true
	time:sign(
		"NIGHT SHIFT\n11 / 1999\nR. HALL   17",
		-3.6,
		5,
		-0.1,
		2.42,
		2.1,
		"paper",
		"ink",
		Enum.Font.Code
	)
	time:round("Tack", -3.6, 5.94, -0.03, 0.065, 0.1, "wine", "z")
	local rack = time:section("Time cards", 2.97, 5, -0.2)
	rack:box("Index", 0, 0, 0, 2.32, 3.85, 0.2, "iron", M.Metal)
	rack:sign("NIGHT", 0, 1.64, 0.15, 1.98, 0.46, "wine", "cream")
	for i = 0, 3 do
		local y = 1.07 - i * 0.78
		rack:box("Pocket", 0, y - 0.22, 0.24, 2.2, 0.43, 0.25, "sage", M.Metal)
		local slip = rack:sign(
			({ "E. LEE", "M. DALE", "R. HALL", "17" })[i + 1],
			0,
			y + 0.05,
			0.2,
			1.79,
			0.45,
			if i == 2 then "mustard" else "paper",
			"ink",
			Enum.Font.Code
		)
		if i == 2 then
			slip.CFrame *= A(0, 0, 0.076)
		end
	end
	local tab = time.parent.PunchCard
	Build.text(tab, "17\n| ||| ||", "ink", Enum.Font.Code)
end
