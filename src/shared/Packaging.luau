-- A single unit for the belt, display stacks and shopper baskets.
local Store = require(script.Parent.Store)
local M = Enum.Material

return function(b, key, x, y, z, yaw, detail)
	local product = Store.products[key]
	local kind, paint = product[4], product[5]
	local g = b:section(key, x, y, z, yaw)
	local label = product[2]
	if kind == "tin" or kind == "can" then
		local h = if kind == "tin" then 1.06 else 0.56
		g:round("Steel", 0, h / 2, 0, 0.425, h, "metal", "y", M.Metal)
		g:round("Wrap", 0, h / 2, 0, 0.43, h - 0.1, paint)
		if detail then
			g:sign(label, 0, h / 2, 0.388, 0.62, h * 0.52, paint, "paper", Enum.Font.ArialBold)
		end
	elseif kind == "bottle" then
		g:round("PET", 0, 0.48, 0, 0.355, 0.96, paint)
		g:oval("Shoulder", 0, 0.93, 0, 0.71, 0.44, 0.71, paint)
		g:round("Cap", 0, 1.17, 0, 0.175, 0.24, "paper")
		if detail then
			g:round("Label", 0, 0.53, 0, 0.36, 0.45, "paper")
			g:sign(label, 0, 0.54, 0.318, 0.51, 0.28, "paper", "wine")
		end
	elseif kind == "loaf" then
		g:oval("Crust", 0, 0.33, 0, 0.94, 0.66, 1.3, paint)
		g:box("Sleeve", 0, 0.34, 0, 0.96, 0.64, 0.44, "paper")
		if detail then
			g:sign(label, 0, 0.36, 0.6, 0.59, 0.23, "wine")
		end
	elseif kind == "fruit" then
		g:oval("Fruit", 0, 0.39, 0, 0.76, 0.78, 0.75, paint)
		g:box("Leaf", 0.11, 0.78, 0, 0.32, 0.08, 0.16, "moss", nil, false, CFrame.Angles(0, 0.3, 0.4))
	elseif kind == "wrap" or kind == "tray" then
		g:box("Sleeve", 0, 0.24, 0, 1.12, 0.48, 0.91, paint)
		g:box("Ribbon", 0, 0.25, 0, 0.29, 0.503, 0.94, "paper")
		if detail then
			g:sign(label, 0, 0.25, 0.49, 0.69, 0.31, "wine")
		end
	else
		local milk = kind == "carton"
		local w = if milk then 0.8 else 0.98
		g:box("Pack", 0, 0.655, 0, w, 1.31, 0.77, paint)
		if milk then
			g:wedge("Seam", 0, 1.43, -0.19, w, 0.25, 0.39, paint)
			g:wedge("Seam", 0, 1.43, 0.19, w, 0.25, 0.39, paint, nil, 180)
		end
		g:box("Band", 0, 0.32, 0, w + 0.012, 0.16, 0.79, if milk then "sky" else "paper")
		if detail then
			g:sign(
				label,
				0,
				0.87,
				0.404,
				w * 0.92,
				0.41,
				if milk then "sky" else paint,
				"cream",
				Enum.Font.ArialBold
			)
		end
	end
	return g.parent
end
