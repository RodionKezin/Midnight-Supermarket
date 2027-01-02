-- Production lofts, LOD profiles and transforms from the built place. No engine rendering.
return function(T, test)
	local Art = T.C.Art
	local Library, Weave, Surface = T.use(Art.Library), T.use(Art.Weave), T.use(Art.Surfaces)
	local V, C = T.r.Vector3.new, T.r.CFrame.new
	local R = T.use(Art.Rig)
	test("digitigrade legs solve both knee directions and respect segment lengths", function()
		local stride = T.use(Art.Stride)
		for _, sign in { -1, 1 } do
			local first, last = V(0, -0.9, -sign * 0.456), V(0, -1.401, sign * 0.651)
			for k = -8, 8 do
				local target = V(0, -1.93, 0.101 * k)
				local a, b = stride.solve(first, last, target, sign)
				local result = T.r.CFrame.Angles(a, 0, 0) * first + T.r.CFrame.Angles(a + b, 0, 0) * last
				assert((result - target).Magnitude < 0.0002)
			end
			local a, b = stride.solve(first, last, V(0, -9, 0), sign)
			assert(a == a and b == b)
		end
	end)
	test("Cryon keeps a level contact patch at rest and has distinct skating strokes", function()
		local d = require("./Display")()
		local rig = d.T.use(d.T.C.Art.Rig).create(nil, { beast = "Cryon" }, C(), 4, false)
		local motion = d.T.use(d.T.C.Art.Motion)
		local first, delta
		for iteration = 1, 56 do
			local state = if iteration < 27 then "Idle" else "Run"
			motion.play(rig, C(), iteration * 0.053, state, 32, true)
			for _, name in { "PadsFL", "PadsFR", "PadsBL", "PadsBR" } do
				local node = rig.byName[name]
				assert(node.frame.UpVector.Y > 0.93)
				if iteration < 27 then
					assert(math.abs(node.frame.Position.Y - node.source.center.Y) < 0.015, name)
				end
			end
			local x = rig.byName.PadsFL.frame.Position
			first = first or x
			delta = math.max(delta or 0, math.abs(first.Z - x.Z))
		end
		assert(delta > 0.198)
	end)
	test(
		"complete named imports retain SurfaceAppearance and reject missing sockets or mismatched paint",
		function()
			local sheet = Library.create({ beast = "Cryon" }, 4)
			local function folder(parent, name)
				local f = T.r.Instance.new("Folder")
				f.Name = name
				f.Parent = parent
				return f
			end
			local vault = folder(T.Z.Parent, "ZArt")
			local template = folder(folder(vault, "Cryon"), "ZEvolution")
			assert(not Surface.template(sheet))
			for _, joint in sheet.joints do
				if #joint.surfaces > 0 then
					local piece = T.r.Instance.new("MeshPart")
					piece.Name = joint.name
					piece.Parent = template
					T.r.Instance.new("SurfaceAppearance").Parent = piece
					T.r.Instance.new("Folder").Parent = piece
				end
			end
			assert(Surface.template(sheet))
			local clone = R.create(nil, { beast = "Cryon" }, C(), 4, true)
			assert(clone.imported)
			local mask = clone.byName.Mask.shell.Mask
			assert(mask.Size.Magnitude > 1 and not mask.CanCollide and not mask.CanTouch and not mask.CanQuery)
			assert(mask:FindFirstChildOfClass("SurfaceAppearance") and #mask:GetChildren() == 1)
			assert(not Surface.template(Library.create({ beast = "Cryon" }, 4, { skin = "DE3A1E" })))
			template.Mask:Destroy()
			assert(not Surface.template(sheet))
			vault:Destroy()
			clone.model:Destroy()
		end
	)
	test("Voltar gallop, independently wound wrist rotors and charged pin response", function()
		local d = require("./Display")()
		local rig = d.T.use(d.T.C.Art.Rig).create(nil, { beast = "Voltar" }, C(), 4, false)
		local motion = d.T.use(d.T.C.Art.Motion)
		local car = { energy = 0, capacity = 89 }
		local fastest, peak = 0, 0
		for i = 1, 50 do
			local time = i / 50
			motion.play(rig, C(), time, "Run", 90, true, car)
			local x = rig.byName.PadsFL.frame
			local y = rig.byName.PadsFR.frame
			local ref = rig.byName.PadsFL.source.center
			peak = math.max(peak, x.Y - ref.Y, y.Y - ref.Y)
			local delta = rig.dynamo
			car.energy = 89
			motion.play(rig, C(), time + 0.005, "Run", 90, true, car)
			fastest = math.max(fastest, ((rig.dynamo - delta) % (math.pi * 2)) / 0.005)
			assert(math.abs(rig.byName.DynamoL.delta.UpVector.Z + rig.byName.DynamoR.delta.UpVector.Z) < 0.0001)
			car.energy = 0
		end
		assert(fastest > 9.85 and peak > 0.5)
		motion.play(rig, C(), 2, "Idle", 0, true, car)
		local a = rig.byName.PinL.delta
		motion.play(rig, C(), 2.3, "Idle", 0, true, { energy = 89 })
		assert(a ~= rig.byName.PinL.delta)
		rig.model:Destroy()
	end)
	local seen = {}
	for _, module in Art.Patterns:GetChildren() do
		local id = module.Name
		test(id .. " shape budgets, distinct sockets and finite winding", function()
			local peak, triangles = 0, 0
			local previous
			for form = 0, 4 do
				local sheet = Library.create({ beast = id }, form)
				local ids = {}
				assert(sheet.byName.Mask and sheet.byName.EyeL and sheet.byName.EyeR)
				for _, part in sheet.joints do
					table.insert(ids, part.name)
					local tris = 0
					assert(part.center.Magnitude < 12 and part.scale > 0 and part.scale <= 3)
					for _, shell in part.surfaces do
						assert(#shell.color == 6 and #shell.sections > 1 and shell.finish)
						local rings, centers = Weave.rings(shell, part.scale, true)
						for _, loop in rings do
							for _, pt in loop do
								assert((pt + part.center).Magnitude < 15, shell.pigment)
							end
						end
						local volume = 0
						Weave.faces(rings, centers, function(p)
							return p
						end, function(a, b, c)
							local cross = (b - a):Cross(c - a)
							assert(cross.Magnitude > 1e-9, part.name .. " / " .. shell.pigment)
							volume += cross:Dot(a)
							tris += 1
						end)
						assert(volume > 1e-8, part.name .. " / " .. shell.pigment)
					end
					peak = math.max(peak, tris)
					triangles += tris
					assert(tris <= 10000, id .. " / " .. part.name .. " exceeds single mesh budget")
				end
				if form == 4 then
					assert(sheet.byName.Core and #sheet.joints >= 18)
					local shape = table.concat(ids)
					assert(not seen[shape], id .. " has duplicate skeleton")
					seen[shape] = true
				elseif form == 2 or form == 3 then
					assert(sheet.byName.PanelL and sheet.byName.PanelR)
				end
				local signature = table.concat(ids)
				assert(previous ~= signature)
				previous = signature
			end
			print("art", id, triangles, "triangles across five assemblies, largest socket", peak)
		end)
		test(id .. " paired LoDs, cosmetics and thirteen clips on the rig", function()
			local display = require("./Display")()
			local rig = display.T.use(display.T.C.Art.Rig)
			local motion = display.T.use(display.T.C.Art.Motion)
			local n = 0
			for form = 0, 4 do
				local high = rig.create(nil, { beast = id }, C(), form, true, { skin = "1537AC" })
				local low = rig.create(nil, { beast = id }, C(), form, false)
				assert(#high.bones == #low.bones and #high.model:GetDescendants() > #low.model:GetDescendants())
				local tinted = 0
				for _, item in high.model:GetDescendants() do
					if not item:IsA("BasePart") then
						continue
					end
					assert(item.Size.Magnitude > 0 and item.CFrame.Position.Magnitude < 15 and item.Anchored)
					assert(not item.CanCollide and not item.CanTouch and not item.CanQuery)
					if item.Color == T.r.Color3.fromHex("1537AC") then
						tinted += 1
					end
				end
				assert(tinted > 0)
				local t = 0
				for _, clip in motion.clips do
					for _, fraction in { 0, 0.24, 0.75, 1 } do
						local stamp = t + fraction * clip[3]
						local rev = if clip[1] == "Transformation" then 1 - fraction else 0
						motion.play(high, C(10, 1, 3), stamp, clip[1], 21, true, nil, rev)
						for _, j in high.bones do
							assert(j.frame.Position.Magnitude < 29)
							local length = if j.parent
								then (j.frame.Position - j.parent.frame.Position).Magnitude
								else 0
							assert(length < 9, j.source.name)
						end
						n += 1
					end
					t += clip[3]
				end
				assert(not high.byName.EyeL.closed and high.byName.Mask.delta)
				high.model:Destroy()
				low.model:Destroy()
			end
			assert(n == 260)
		end)
	end
	test("editable surface generation respects opaque attribute IDs and consistent face order", function()
		local sheet = Library.create({ beast = "Ignis" }, 4)
		local shapes = {}
		local count = 0
		for _, surface in sheet.byName.Mask.surfaces do
			if Surface.opaque(surface) then
				local rings, caps = Weave.rings(surface, 1, false)
				count += #rings * #rings[1] * 2
				table.insert(shapes, { s = surface, rings = rings, caps = caps })
			end
		end
		local faces, vertices, normals, colors = {}, {}, {}, {}
		local n = 14
		local function put(t, v)
			n += 19
			t[n] = v
			return n
		end
		local mesh = {
			AddVertex = function(_, p)
				return put(vertices, p)
			end,
			AddColor = function(_, color, a)
				assert(a == 1)
				return put(colors, color)
			end,
			AddNormal = function()
				return put(normals, true)
			end,
			AddTriangle = function(_, a, b, c)
				assert(vertices[a] and vertices[b] and vertices[c])
				return put(faces, {})
			end,
			SetFaceColors = function(_, id, ids)
				assert(colors[ids[1]] and ids[1] == ids[3])
				faces[id].shade = true
			end,
			SetFaceNormals = function(_, id, ids)
				for _, i in ids do
					assert(normals[i])
				end
				faces[id].normal = true
			end,
		}
		Surface.fill(mesh, shapes, V())
		for _, face in faces do
			assert(face.normal and face.shade)
			count -= 1
		end
		assert(count == 0)
	end)
end
