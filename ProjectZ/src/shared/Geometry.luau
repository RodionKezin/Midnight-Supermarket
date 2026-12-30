-- Small procedural modelling vocabulary. Everything is decorative unless solid is explicit.
local G = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local colors = {}
function G.color(value)
	if typeof(value) == "Color3" then
		return value
	end
	if not colors[value] then
		colors[value] = Color3.fromHex(value)
	end
	return colors[value]
end
function G.group(parent, name)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end
local function shape(kind, parent, cf, size, col, mat, solid, name)
	local part = Instance.new(if kind == "Wedge" then "WedgePart" else "Part")
	if kind == "Round" then
		part.Shape = Enum.PartType.Cylinder
	elseif kind == "Orb" then
		part.Shape = Enum.PartType.Ball
	end
	part.Name = name or kind
	part.Anchored = true
	part.CanCollide = solid == true
	part.CanTouch = false
	part.CanQuery = solid == true
	part.CastShadow = mat ~= M.Neon and size.Magnitude > 1.2
	part.Material = mat or M.SmoothPlastic
	part.Size = size
	part.Color = G.color(col)
	part.CFrame = cf
	part.Parent = parent
	return part
end
for method, kind in { box = "Plate", wedge = "Wedge", orb = "Orb", round = "Round" } do
	G[method] = function(parent, cf, size, col, mat, solid, name)
		return shape(kind, parent, cf, size, col, mat, solid, name)
	end
end
function G.rig(parent, name, cf)
	local model = G.group(parent, name)
	local root = G.box(model, cf or C(), V(0.1, 0.1, 0.1), "FFFFFF", nil, false, "Pivot")
	root.Transparency = 1
	model.PrimaryPart = root
	return model
end
function G.post(parent, cf, d, height, col, mat, solid, name)
	return G.round(parent, cf * A(0, 0, math.pi / 2), V(height, d, d), col, mat, solid, name)
end
function G.rod(parent, p, q, d, col, mat, solid)
	return G.round(
		parent,
		CFrame.lookAt((p + q) / 2, q) * A(0, math.pi / 2, 0),
		V((p - q).Magnitude, d, d),
		col,
		mat,
		solid
	)
end
function G.beam(parent, p, q, w, h, col, mat, solid)
	return G.box(parent, CFrame.lookAt((p + q) / 2, q), V(w, h, (p - q).Magnitude + 0.06), col, mat, solid)
end
function G.ring(parent, cf, radius, depth, width, segments, col, mat)
	for n = 1, segments do
		G.box(
			parent,
			cf * A(0, 0, 2 * math.pi * n / segments) * C(0, radius, 0),
			V((radius + depth * 0.4) * math.tan(math.pi / segments) * 2, depth, width),
			col,
			mat
		)
	end
end
-- Wedge pairs meet on the altitude to the longest side. Road shoulders don't leave holes on cambers.
function G.triangle(parent, a, b, c, thickness, col, mat, solid)
	local ab, ac, bc = b - a, c - a, c - b
	local l1, l2, l3 = ab.Magnitude, ac.Magnitude, bc.Magnitude
	if l1 >= l2 and l1 >= l3 then
		a, c = c, a
	elseif l2 >= l3 then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local back = bc.Unit
	local up = bc:Cross(right).Unit
	local height = math.abs(ab:Dot(up))
	local bias = right * (if right.Y > 0 then -thickness / 2 else thickness / 2)
	G.wedge(
		parent,
		CFrame.fromMatrix((a + b) * 0.5 + bias, right, up, back),
		V(thickness, height + 0.02, math.abs(ab:Dot(back)) + 0.02),
		col,
		mat,
		solid
	)
	G.wedge(
		parent,
		CFrame.fromMatrix((a + c) * 0.5 + bias, -right, up, -back),
		V(thickness, height + 0.02, math.abs(ac:Dot(back)) + 0.02),
		col,
		mat,
		solid
	)
end
function G.sign(parent, part, caption, ink, back, side)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Typeset"
	gui.Adornee = part
	gui.Face = side or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	gui.LightInfluence = 0.18
	gui.MaxDistance = 250
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = if back then 0 else 1
	if back then
		label.BackgroundColor3 = G.color(back)
	end
	label.TextColor3 = G.color(ink)
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = caption
	label.Parent = gui
	gui.Parent = parent
	return gui
end
return G
