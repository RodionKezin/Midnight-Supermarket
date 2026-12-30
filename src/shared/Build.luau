-- Local +Z faces the reader. A section is a coordinate frame, not a new
-- physical assembly. Only a fixture's collision hull participates in queries.
local Build = {}
Build.__index = Build
local V, CF, rot = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local M = Enum.Material
Build.palette = {
	coal = "252931",
	iron = "45494A",
	metal = "838A86",
	paper = "DED6BC",
	tile = "AEA998",
	moss = "395853",
	sage = "768580",
	mustard = "C18C47",
	wine = "783938",
	brick = "794C43",
	mahogany = "674836",
	wood = "A38360",
	rubber = "222425",
	brass = "AA8452",
	led = "A0D6B6",
	cream = "EBD9AE",
	glass = "536971",
	yellow = "E7A440",
	ink = "293538",
	sky = "425669",
}
function Build.color(value)
	return Color3.fromHex(Build.palette[value] or value)
end
function Build.new(parent, cf)
	return setmetatable({ parent = parent, cf = cf or CFrame.identity }, Build)
end
function Build:section(name, x, y, z, yaw)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = self.parent
	return Build.new(model, self.cf * CF(x, y, z) * rot(0, rad(yaw or 0), 0))
end
function Build:part(name, size, cf, color, material, solid, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = self.cf * cf
	p.Color = Build.color(color)
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = solid == true
	p.CanQuery = solid == true
	p.CanTouch = false
	p.CastShadow = solid == true
	p.Parent = self.parent
	return p
end
function Build:box(name, x, y, z, w, h, d, color, material, solid, angle)
	return self:part(name, V(w, h, d), CF(x, y, z) * (angle or CFrame.identity), color, material, solid)
end
function Build:wedge(name, x, y, z, w, h, d, color, material, yaw)
	return self:part(
		name,
		V(w, h, d),
		CF(x, y, z) * rot(0, rad(yaw or 0), 0),
		color,
		material,
		false,
		"WedgePart"
	)
end
function Build:round(name, x, y, z, r, length, color, axis, material)
	local turn = if axis == "x"
		then CFrame.identity
		elseif axis == "z" then rot(0, math.pi / 2, 0)
		else rot(0, 0, math.pi / 2)
	local p = self:part(name, V(length, r * 2, r * 2), CF(x, y, z) * turn, color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end
function Build:oval(name, x, y, z, w, h, d, color, mat, angle)
	local p = self:box(name, x, y, z, w, h, d, color, mat, false, angle)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end
function Build:rod(name, a, b, width, color, material)
	local length = (b - a).Magnitude
	return self:part(
		name,
		V(width, width, length),
		CFrame.lookAt((a + b) * 0.5, b),
		color,
		material or M.Metal
	)
end

function Build.text(p, words, tint, font, face, illuminated)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Print"
	gui.Face = face or Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = math.clamp(160 / p.Size.Y, 14, 80)
	gui.LightInfluence = if illuminated then 0.08 else 0.62
	gui.MaxDistance = if p.Size.Y < 0.75 then 21 elseif p.Size.Y < 2 then 65 else 170
	gui.Parent = p
	local l = Instance.new("TextLabel")
	l.Name = "Lettering"
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(0.94, 0.84)
	l.Position = UDim2.fromScale(0.03, 0.08)
	l.Font = font or Enum.Font.GothamBold
	l.TextScaled = true
	l.TextColor3 = Build.color(tint or "paper")
	l.Text = words
	l.Parent = gui
	return l
end
function Build:sign(words, x, y, z, w, h, bg, tint, font, lit)
	local board = self:box("Enamel", x, y, z, w, h, 0.06, bg or "moss")
	Build.text(board, words, tint, font, nil, lit)
	return board
end
function Build.light(p, tint, range, power, group, shadow)
	local light = Instance.new("PointLight")
	light.Name = group
	light.Color = Build.color(tint)
	light.Brightness = power
	light.Range = range
	light.Shadows = shadow == true
	light:SetAttribute("Level", power)
	light.Parent = p
	p:SetAttribute("Circuit", group)
	return light
end
return Build
