local Build = require(game.ReplicatedStorage.Shared.Build)
local Store = require(game.ReplicatedStorage.Shared.Store)
local M = Enum.Material
local V, CF = Vector3, CFrame
local A = CFrame.Angles

local function lobby(root)
	local b = root:section("Window", 0, 0, 25.5, 180)
	-- Interior payphone. The loose receiver and coin return each have a home.
	local t = b:section("Payphone", 31, 0, 0)
	t:box("Kiosk", 0, 3, 0.25, 2.98, 6, 0.86, "sky", M.Metal, true)
	t:sign("PHONE", 0, 6.16, 0.75, 2.96, 0.82, "sky", "paper")
	t:box("Plate", 0, 4.05, 0.73, 2.28, 2.95, 0.24, "metal", M.Metal)
	t:box("Receiver", -0.81, 4.3, 1.01, 0.26, 1.7, 0.35, "coal")
	for _, h in { 3.55, 5.05 } do
		t:oval("Bell", -0.81, h, 1.13, 0.52, 0.58, 0.58, "rubber")
	end
	for n = 0, 8 do
		t:box("Key", 0.06 + n % 3 * 0.32, 3.88 + math.floor(n / 3) * 0.31, 0.89, 0.22, 0.19, 0.09, "ink")
	end
	t:sign("25¢", 0.4, 5.09, 0.93, 0.87, 0.51, "paper", "ink")
	t:box("Slot", 0.32, 3.18, 0.91, 0.76, 0.16, 0.09, "ink")
	t:rod("Cord", V.new(-0.87, 3.5, 1), V.new(-0.75, 2.26, 1.2), 0.08, "rubber")
	t:rod("Cord", V.new(-0.75, 2.26, 1.2), V.new(0.15, 2.91, 0.88), 0.08, "rubber")
	local lost = b:section("Lost & found", 4.5, 0, 1.4)
	lost:box("Stand", 0, 1.18, 0, 3.2, 2.36, 1.61, "wood", M.Wood, true)
	lost:box("Basket", 0, 2.81, 0, 3.4, 1, 1.79, "wine")
	lost:sign("LOST & FOUND", 0, 2.81, 0.94, 3, 0.62, "paper", "ink")
	lost:box("Mitten", -0.91, 3.34, 0.04, 0.83, 0.23, 1.1, "mustard", M.Fabric, false, A(0, 0.4, 0.03))
	lost:box("Pass", 0.54, 3.36, 0.4, 0.73, 0.09, 1.05, "paper", nil, false, A(0, -0.24, 0)).Name = "Fare"
	Build.text(lost.parent.Fare, "17   BF", "wine", Enum.Font.Code, Enum.NormalId.Top)
	local notice = b:section("Bulletin", -28, 0, 0.19)
	notice:box("Backing", 0, 5, 0, 4.65, 5.8, 0.19, "mahogany", M.Wood)
	notice:sign(
		"NIGHT BUS\nDISCONTINUED\n\n11 / 1989",
		0,
		5,
		0.14,
		4.2,
		5.3,
		"paper",
		"wine",
		Enum.Font.ArialBold
	).Name =
		"Notice"
	local beacon = b:section("Dispatch", -12, 0, 0.34)
	beacon:box("Mast", 0, 5, 0, 1.75, 7.45, 0.42, "iron", M.Metal)
	beacon:box("Switch box", 0, 4.47, 0.38, 1.7, 2, 0.44, "tile", M.Metal)
	beacon:sign("BUS", 0, 4.99, 0.61, 1.37, 0.53, "ink", "paper")
	beacon:box("Toggle", 0, 4.23, 0.77, 0.48, 0.58, 0.48, "wine", nil, false, A(0.37, 0, 0)).Name =
		"RouteSwitch"
	local lamp = beacon:box("StopLamp", 0, 7.87, 0, 3.33, 1.38, 0.6, "504735")
	Build.text(lamp, "17", "cream", Enum.Font.ArialBold, Enum.NormalId.Front, true)
	Build.text(lamp, "17", "cream", Enum.Font.ArialBold, Enum.NormalId.Back, true)
	Build.light(lamp, "F7B354", 19, 0, "beacon")
	-- Footprints are shown in a staggered sequence when the water comes in.
	for i = 1, 7 do
		local p = root:oval(
			"Track",
			4 - i * 0.45 + (i % 2) * 0.44,
			0.115,
			24 - i * 0.74,
			0.56,
			0.028,
			1.03,
			"47545A",
			M.SmoothPlastic,
			A(0, 0.38 + i % 2 * 0.29, 0)
		)
		p.Transparency = 1
		p:SetAttribute("Step", i)
	end
end
return function(root)
	lobby(root)
	for index, cam in Store.cameras do
		local eye, target = V.new(table.unpack(cam.eye)), V.new(table.unpack(cam.aim))
		local pose = CF.lookAt(eye, target)
		local part = root:part("Camera", V.new(0.85, 0.71, 1.44), pose * CF.new(0, 0, 0.92), "tile", M.Metal)
		root:part("CCD", V.new(0.64, 0.56, 0.14), pose * CF.new(0, 0, 0.18), "coal")
		root:part("REC", V.new(0.123, 0.08, 0.06), pose * CF.new(0.21, 0.15, 0.1), "BC4A3F", M.Neon)
		local from = part.CFrame.Position
		local mount = if index == 4
			then V.new(from.X, 9.88, -40.1)
			else V.new(from.X, if index == 1 then 9.88 else 11.49, from.Z)
		root:rod("Bracket", from + V.new(0, 0, 0.03), mount, 0.145, "iron")
	end
end
