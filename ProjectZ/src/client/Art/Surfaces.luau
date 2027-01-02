-- Two optional upgrades over the immediate native LOD. No asset IDs or publication calls.
local RS = game:GetService("ReplicatedStorage")
local Weave = require(script.Parent.Weave)
local G = require(RS.Z.Shared.Geometry)
local Surfaces = {}
local V, C = Vector3.new, CFrame.new
local names = { [0] = "Companion", "Monkart", "Megakart", "Gigakart", "ZEvolution" }
local M = Enum.Material
local function setup(part)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.CastShadow = part.Material ~= M.Neon
	part.PivotOffset = C()
end
local function fits(sheet)
	local library = RS:FindFirstChild("ZArt")
	local family = library and library:FindFirstChild(sheet.id)
	return family and family:FindFirstChild(names[sheet.form])
end
function Surfaces.template(sheet)
	if not sheet.stock then
		return
	end
	local model = fits(sheet)
	if not model then
		return
	end
	local byName = {}
	for _, obj in model:GetDescendants() do
		if obj:IsA("MeshPart") then
			local name = obj:GetAttribute("Socket") or obj.Name
			if byName[name] then
				return
			end
			byName[name] = obj
		end
	end
	for _, j in sheet.joints do
		if #j.surfaces > 0 and not byName[j.name] then
			return
		end
	end
	return byName
end
local function contours(joint, scale, high, include)
	local min, max = V(1e5, 1e5, 1e5), V(-1e5, -1e5, -1e5)
	local surfaces = {}
	for _, s in joint.surfaces do
		if not include or include(s) then
			local rings, caps = Weave.rings(s, joint.scale * scale, high)
			for _, ring in rings do
				for _, p in ring do
					min = min:Min(p)
					max = max:Max(p)
				end
			end
			table.insert(surfaces, { s = s, rings = rings, caps = caps })
		end
	end
	return surfaces, (min + max) * 0.5, max - min
end
function Surfaces.import(parent, node, scale, template)
	local mesh = template and template[node.source.name]
	if not mesh then
		return false
	end
	local _, anchor, size = contours(node.source, scale, true)
	local part = mesh:Clone()
	for _, child in part:GetChildren() do
		if not child:IsA("SurfaceAppearance") then
			child:Destroy()
		else
			child:ClearAllChildren()
		end
	end
	setup(part)
	part.Size = size
	part.CFrame = node.model.PrimaryPart.CFrame * C(anchor)
	part.Parent = parent
	return true
end

-- Stable vertex IDs are opaque. Never assume contiguous indices or shared palette IDs.
function Surfaces.fill(mesh, shapes, anchor)
	local colors = {}
	for _, item in shapes do
		local s = item.s
		local color = colors[s.color]
		if not color then
			local id = mesh:AddColor(G.color(s.color), 1)
			color = { id, id, id }
			colors[s.color] = color
		end
		local normals = {}
		local function vertex(p)
			local id = mesh:AddVertex(p - anchor)
			if s.style ~= "cut" then
				normals[id] = mesh:AddNormal()
			end
			return id
		end
		local function triangle(i, j, k, cap)
			local face = mesh:AddTriangle(i, j, k)
			mesh:SetFaceColors(face, color)
			if cap or s.style == "cut" then
				local n = mesh:AddNormal()
				mesh:SetFaceNormals(face, { n, n, n })
			else
				mesh:SetFaceNormals(face, { normals[i], normals[j], normals[k] })
			end
		end
		Weave.faces(item.rings, item.caps, vertex, triangle)
	end
end
local function opaque(s)
	return s.finish ~= "light" and s.finish ~= "ice" and s.finish ~= "glass"
end
Surfaces.opaque = opaque

local unavailable = false
local function dynamic(service, rig, node, high)
	local joint = node.source
	local shapes, anchor, size = contours(joint, rig.scale, high, opaque)
	if #shapes == 0 then
		return true
	end
	local volume, metal = 0, 0
	for _, item in shapes do
		local a = item.s.sections
		local row = a[math.ceil(#a * 0.5)]
		local weight = row[4] * row[5]
		volume += weight
		if item.s.finish == "alloy" or item.s.finish == "gold" then
			metal += weight
		end
	end
	local mesh = service:CreateEditableMesh()
	if not mesh then
		return false
	end
	local ok, part = pcall(function()
		Surfaces.fill(mesh, shapes, anchor)
		return service:CreateMeshPartAsync(Content.fromObject(mesh), {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = Enum.RenderFidelity.Automatic,
		})
	end)
	if not ok or not part or not node.shell.Parent or not node.model.PrimaryPart then
		if ok and part then
			part:Destroy()
		end
		mesh:Destroy()
		return false
	end
	part.Name = joint.name
	part.Material = if metal > volume * 0.56 then M.Metal else M.SmoothPlastic
	part.Color = G.color("FFFFFF")
	setup(part)
	part.Size = size
	part.CFrame = node.model.PrimaryPart.CFrame * C(anchor)
	if node.closed then
		part.LocalTransparencyModifier = 1
	end
	part.Destroying:Connect(function()
		mesh:Destroy()
	end)
	part.Parent = node.model
	node.shell:Destroy()
	node.shell = part
	node.detailed = true
	return true
end
-- Serial preparation is cosmetic. A parked or destroyed rig cancels the remaining work.
local queue = {}
local running = false
local function work()
	while #queue > 0 do
		local rig = table.remove(queue, 1)
		if unavailable or not rig.model.Parent then
			rig.queued = false
			continue
		end
		local service = game:GetService("AssetService")
		for _, node in rig.bones do
			if node.detailed or not node.shell then
				continue
			end
			if not rig.model.Parent then
				break
			end
			local ok, built = pcall(dynamic, service, rig, node, rig.quality == 3)
			if not ok then
				unavailable = true
				break
			end
			if not built then
				break
			end
			task.wait()
		end
		rig.queued = false
		rig.tried = rig.model.Parent ~= nil
	end
	running = false
end
function Surfaces.request(rig)
	if
		not rig.detail
		or rig.quality == 1
		or unavailable
		or rig.imported
		or rig.tried
		or rig.queued
		or not task
		or not task.wait
		or not Content
		or not Content.fromObject
		or #queue >= 3
	then
		return
	end
	rig.queued = true
	table.insert(queue, rig)
	if not running then
		running = true
		task.defer(work)
	end
end
return Surfaces
