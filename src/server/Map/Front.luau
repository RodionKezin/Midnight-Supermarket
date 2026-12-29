local Build = require(game.ReplicatedStorage.Shared.Build)
local M = Enum.Material
local F = Enum.NormalId

local function window(b, x, w)
	b:box("Brick", x, 1, 26, w, 2, 0.72, "brick", M.Brick, true)
	b:box("Sill", x, 2, 26, w, 0.2, 0.98, "tile", M.Concrete)
	b:box("Glass", x, 5.64, 26, w, 7.2, 0.12, "687A7C", M.Glass, true).Transparency = 0.69
	local bays = math.ceil(w / 7)
	for i = 0, bays do
		b:box("Mullion", x - w / 2 + i * w / bays, 5.6, 26, 0.18, 7.2, 0.4, "iron", M.Metal)
	end
	b:box("Tint", x, 7.86, 26, w, 0.165, 0.16, "wine")
	b:box("Gold", x, 7.67, 26, w, 0.055, 0.16, "mustard")
end
local function door(parent, index, side)
	local b = parent:section("Door" .. index, 5 + side * 2.5, 0, 25.52)
	b:box("Pane", 0, 4.48, 0, 4.97, 8.96, 0.19, "618082", M.Glass, true).Transparency = 0.69
	for _, x in { -2.41, 2.41 } do
		b:box("Mullion", x, 4.5, 0, 0.18, 9, 0.3, "iron", M.Metal)
	end
	b:box("Foot", 0, 0.48, 0, 5, 0.95, 0.32, "metal", M.Metal)
	b:box("Rail", 0, 3.57, 0, 5, 0.34, 0.28, "metal", M.Metal)
	local sign = b:sign("AUTO", 0, 4.33, 0.12, 1.54, 0.66, "mustard", "coal", Enum.Font.ArialBold)
	Build.text(sign, "AUTO", "coal", Enum.Font.ArialBold, F.Front)
	return { model = b.parent, offset = side * 4.94 }
end
return function(root)
	local b = root:section("Storefront", 0, 0, 0)
	window(b, -19, 38)
	window(b, 24, 28)
	b:box("Header", 0, 10.6, 26, 76, 3.18, 0.8, "brick", M.Brick, true)
	b:box("Motor", 5, 9.28, 25.6, 10.52, 0.68, 1.37, "iron", M.Metal)
	b:box("Pressure mat", 5, 0.057, 23, 9.75, 0.07, 5.15, "34373A", M.Fabric)
	b:box("Awning", 0, 10, 28.5, 77, 0.44, 6, "B5A584", M.Concrete, true)
	b:box("Marquee", 0, 10.39, 31.52, 77, 1.36, 0.34, "wine", M.Metal)
	b:box("Trim", 0, 10, 31.7, 77, 0.11, 0.09, "mustard", M.Metal)
	for _, x in { -33, -6, 14, 34 } do
		b:box("Column", x, 4.9, 30.7, 0.64, 9.8, 0.64, "metal", M.Metal, true)
		b:box("Base", x, 0.92, 30.7, 1.23, 1.84, 1.23, "brick", M.Brick, true)
		local light = b:box("Downlight", x + 1.22, 9.73, 29, 1.5, 0.12, 1.5, "F1C592", M.Neon)
		Build.light(light, "FFD69E", 15, 1.58, "warm")
	end
	-- Original pole-and-disc insignia, repeated on the bus stop and receipts.
	b:box("Sign box", 3, 13.92, 29, 37, 5.94, 1.1, "coal", M.Metal)
	b:box("Lip", 3, 13.92, 29.59, 36.5, 5.6, 0.12, "E9D7AB")
	b:box("Paint", 3, 13.92, 29.68, 36, 5.17, 0.12, "wine")
	b:round("Disc", -11.5, 13.92, 29.77, 2.16, 0.15, "cream", "z")
	b:round("Moon", -11.12, 14.33, 29.9, 1.71, 0.15, "wine", "z")
	b:sign("M I D N I G H T", 5.5, 14.67, 29.81, 28, 3.7, "wine", "cream", Enum.Font.GothamBlack, true)
	b:sign(
		"S   U   P   E   R   M   A   R   K   E   T",
		5.5,
		12.27,
		29.82,
		24,
		1.13,
		"wine",
		"cream",
		Enum.Font.GothamBold,
		true
	)
	-- Window cards are painted on both sides of the glass.
	local promo = b:section("Weekend", -15.9, 5, 26.17)
	promo:box("Poster", 0, 0, 0, 4.37, 4.91, 0.07, "paper")
	promo:sign("NORTH", 0, 1.61, 0.09, 4.01, 0.94, "wine", "paper", Enum.Font.GothamBlack)
	promo:sign("HOT COFFEE", 0, 0.5, 0.09, 3.93, 0.65, "paper", "wine")
	promo:sign("49¢", 0, -0.71, 0.09, 3.61, 1.62, "paper", "wine", Enum.Font.GothamBlack)
	promo:sign("6 AM  /  10 AM", 0, -1.91, 0.09, 4, 0.55, "wine", "paper")
	Build.text(
		promo.parent.Poster,
		"WEEKEND\n SPECIAL  /  49¢",
		"wine",
		Enum.Font.GothamBlack,
		Enum.NormalId.Front
	)
	local decal = b:section("Service", -3.4, 6.02, 26.19)
	decal:round("Badge", 0, 0, 0, 1.63, 0.13, "mustard", "z")
	decal:round("Field", 0, 0, 0.077, 1.47, 0.12, "moss", "z")
	decal:sign("24", 0, 0.15, 0.162, 2.4, 1.55, "moss", "cream", Enum.Font.GothamBlack, true)
	decal:sign("HOURS", 0, -0.74, 0.162, 2.1, 0.52, "moss", "paper", nil, true)
	b:box("Sidewalk", 0, -0.25, 29, 83, 0.5, 6.5, "90908A", M.Concrete, true)
	b:box("Curb", 0, -0.18, 32.3, 83, 0.36, 0.36, "A69372", M.Concrete, true)
	local back = b:section("StockDoor", 0.5, 0, -40)
	back:box("Door", 0, 4.15, 0, 4.78, 8.3, 0.32, "596259", M.Metal, true)
	back:box("Kick", 0, 0.64, 0, 4.77, 1.28, 0.37, "metal", M.Metal)
	back:box("Panic bar", 0, 3.86, 0.28, 4, 0.24, 0.32, "iron")
	back:sign("PUSH", 0, 5.4, 0.22, 1.83, 0.7, "wine", "paper")
	return { door(b, 1, -1), door(b, 2, 1), { model = back.parent, offset = -5.15 } }
end
