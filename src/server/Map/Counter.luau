local Shared = game.ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Store = require(Shared.Store)
local M = Enum.Material
local A = CFrame.Angles

return function(root, lane)
	local b = root:section("Lane" .. lane, Store.counters[lane], 0, 16)
	b:box("Kick", 0, 0.25, 0, 9.7, 0.5, 3, "rubber")
	b:box("Plinth", 0, 1.62, 0, 10, 2.82, 3.3, "wine", M.Metal, true)
	b:box("Bumper", 0, 2.74, 0, 10.18, 0.19, 3.45, "iron", M.Rubber)
	b:box("Top", 0, 3.02, 0, 10.15, 0.17, 3.48, "metal", M.Metal, true)
	for _, z in { -1.55, 1.55 } do
		b:round("Rail", 0, 3.23, z, 0.078, 9.84, "paper", "x", M.Metal)
	end
	b:box("Belt", -2.45, 3.13, 0, 4.8, 0.09, 2.73, "rubber", M.Fabric)
	b:box("Scanner", 0.35, 3.14, -0.5, 1.34, 0.11, 1.5, "ink", M.Glass)
	b:box("Reader" .. lane, 0.35, 3.205, -0.5, 0.09, 0.025, 1.22, "AB483A", M.Neon)
	b:box("Bagging", 2.96, 3.13, -0.23, 3.65, 0.07, 2.1, "sage", M.Metal)
	-- CRT, keyboard and the receipt slot leave space for the belt.
	b:box("Foot", 1.48, 3.43, 1.04, 1.85, 0.54, 1, "iron")
	local tray = b:section("CashTray" .. lane, 1.48, 3.41, 1.55)
	tray:box("Front", 0, 0, 0, 1.79, 0.36, 0.08, "tile")
	tray:box("Grip", 0, 0, 0.06, 0.58, 0.1, 0.06, "iron")
	tray:box("Insert", 0, -0.05, -0.45, 1.69, 0.24, 0.89, "rubber")
	for i = 0, 2 do
		tray:box("Notes", i * 0.53 - 0.53, 0.095, -0.45, 0.42, 0.05, 0.72, if i == 1 then "sage" else "paper")
		tray:box("Clip", i * 0.53 - 0.53, 0.14, -0.64, 0.055, 0.052, 0.4, "metal", M.Metal)
	end
	b:box("Cabinet", 1.48, 4.1, 1.01, 2.29, 1.26, 1.05, "tile", nil, false, A(-0.09, 0, 0))
	b:box("Bezel", 1.48, 4.11, 1.58, 2.12, 1.04, 0.12, "iron")
	local screen =
		b:sign("READY   0" .. lane, 1.48, 4.12, 1.66, 1.93, 0.83, "172928", "led", Enum.Font.Code, true)
	screen.Name = "Display" .. lane
	for i = 0, 5 do
		b:box("Slot", 2.642, 4.2, 1.37 - i * 0.12, 0.035, 0.42, 0.055, "iron")
	end
	b:box("Thermal", 3.87, 3.51, 1.08, 1.36, 0.74, 1.07, "tile")
	b:box("Feed", 3.87, 3.89, 1.08, 0.94, 0.03, 0.095, "coal")
	local slip = b:box("Paper" .. lane, 3.87, 4.21, 1.1, 0.8, 0.7, 0.024, "paper", nil, false, A(0.15, 0, 0))
	Build.text(slip, "M / 17\n||||| | ||", "ink", Enum.Font.Code)
	if lane == 1 then
		local stub = b:box("Stub", 3.97, 3.5, 1.77, 1.3, 1.02, 0.028, "cream", nil, false, A(-0.17, 0, 0.13))
		Build.text(stub, "RTE  17\n00:17", "wine", Enum.Font.Code)
	end
	b:box("Pin pad", -1.22, 3.38, -1.22, 1, 0.5, 0.65, "iron", nil, false, A(0.4, 0, 0))
	b:box("LCD", -1.22, 3.62, -1.29, 0.75, 0.06, 0.34, "led", nil, false, A(0.4, 0, 0))
	b:round("Mast", -4.65, 5.5, 1.44, 0.09, 4.9, "metal", "y", M.Metal)
	local flag = b:box("Lamp" .. lane, -4.65, 8.15, 1.44, 1.65, 1.83, 1.12, "wine")
	Build.text(flag, "0" .. lane, "cream", Enum.Font.ArialBold, nil, true)
	Build.text(flag, "0" .. lane, "cream", Enum.Font.ArialBold, Enum.NormalId.Front, true)
	b:box("Hood", -4.65, 9.11, 1.44, 1.8, 0.15, 1.24, "coal")
	b:box("Strip", -4.65, 7.18, 1.44, 1.66, 0.12, 1.14, "D9BF87", M.Neon)
	local sign = b:box("Cashier", 1.8, 1.64, -1.69, 5.2, 1.1, 0.05, "paper")
	Build.text(sign, "NEXT CUSTOMER", "wine", Enum.Font.GothamBold, Enum.NormalId.Front)
end
