local Z = game:GetService("ReplicatedStorage").Z
local Bestiary = require(Z.Config.Bestiary).byId
local G = require(Z.Shared.Geometry)
local Library = require(script.Parent.Library)
local Native = require(script.Parent.Native)
local Surfaces = require(script.Parent.Surfaces)
local Rig = {}
local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
function Rig.supported(id)
	return script.Parent.Patterns:FindFirstChild(id) ~= nil
end
local function skin(node, root, rig, template)
	local joint = node.source
	if #joint.surfaces == 0 then
		return
	end
	local shell = G.group(root, "Shell")
	node.shell = shell
	if Surfaces.import(shell, node, rig.scale, template) then
		node.detailed = true
		return
	end
	local at = root.PrimaryPart.CFrame
	for _, s in joint.surfaces do
		if s.detail == 0 or rig.detail then
			local outer = if Surfaces.opaque(s) then shell else root
			Native.make(outer, at, rig.scale * joint.scale, s, rig.detail)
		end
	end
	for _, piece in root:GetChildren() do
		if piece:IsA("BasePart") and piece.Material == Enum.Material.Glass and piece.Name ~= "Pivot" then
			piece.Transparency = if rig.entry.beast == "Cryon" then 0.19 else 0.085
		end
	end
end
function Rig.create(parent, entry, frame, form, detail, options, role, scale, quality)
	local sheet = Library.create(entry, form, options)
	local model = G.rig(nil, entry.beast .. "_F" .. form, frame)
	local template = if detail then Surfaces.template(sheet) else nil
	local b = Bestiary[entry.beast]
	local rig = {
		model = model,
		entry = entry,
		form = form,
		b = b,
		trail = sheet.options.trail,
		detail = detail,
		scale = scale or 1,
		panels = {},
		bones = {},
		byName = {},
		axles = {},
		quality = quality or (if detail then 2 else 1),
		imported = template ~= nil,
		role = role or (if form == 4 then "Z" else "Driver"),
	}
	for _, j in sheet.joints do
		local root = if j == sheet.root then model else G.rig(model, j.name, frame * C(j.center * rig.scale))
		local node = {
			model = root,
			source = j,
			kind = j.kind,
			side = j.side,
			offset = C(j.offset * rig.scale),
			parent = j.parent and rig.byName[j.parent.name],
			scale = rig.scale * j.scale,
		}
		table.insert(rig.bones, node)
		rig.byName[j.name] = node
		if j.kind == "panel" then
			table.insert(rig.panels, node)
		end
		if j.kind == "steer" or j.kind == "wheel" then
			table.insert(rig.axles, node)
		end
		skin(node, root, rig, template)
	end
	if form > 0 then
		rig.actor = { model = model, role = rig.role, bones = rig.bones, b = b }
		rig.field = G.orb(model, frame * C(0, 2.9, 0), V(9.8, 8.3, 10.8), b.light, Enum.Material.ForceField)
		rig.field.Transparency = 1
		if form <= 2 and sheet.options.decal then
			for _, s in { -1, 1 } do
				local decal = G.box(
					model,
					frame * C(s * (if form == 1 then 2.595 else 3.236), 1, 0) * A(0, -s * 1.571, 0),
					V(1.017, 0.58, 0.09),
					"1F263E",
					Enum.Material.Metal
				)
				G.sign(decal, decal, sheet.options.decal, "FFF2D6")
			end
		end
	end
	model.Parent = parent
	return rig
end
function Rig.eyelid(node, closed)
	if node.closed == closed then
		return
	end
	node.closed = closed
	for _, p in node.model:GetDescendants() do
		if p:IsA("BasePart") and p ~= node.model.PrimaryPart then
			p.LocalTransparencyModifier = if closed then 1 else 0
		end
	end
end
-- A child joint is solved in its parent's rotated space, never by adding world Euler angles.
function Rig.pose(rig, base, pose, close)
	rig.model:PivotTo(base)
	if not close then
		return
	end
	Surfaces.request(rig)
	for _, j in rig.bones do
		if j.parent then
			local localPose = pose(j)
			j.frame = j.parent.frame * j.offset * (localPose or C())
			j.model:PivotTo(j.frame)
		else
			j.frame = base
		end
	end
end
return Rig
