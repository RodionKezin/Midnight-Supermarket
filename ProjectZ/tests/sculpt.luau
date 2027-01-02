return function(T, test)
	local art = T.C.Art
	local Draft = T.use(art.Draft)
	local Weave = T.use(art.Weave)
	local V = T.r.Vector3.new
	local function sample()
		local a = Draft.new("Test", 0, { lapis = { "0080FF", "ceramic" } })
		local m = a.root:joint("Spar", "joint", 1, 2, 3, 1, 0.5)
		local t = m:joint("End", "joint", -0.2, 0, 2)
		m:loft(
			"gold",
			{
				{ 0, -1, 0, 0.1, 0.13 },
				{ 0, 1, 0, 0.4, 0.4 },
				{ 0.12, 2, 0, 0.15, 0.12 },
				{ 0.31, 2.58, 0, 0.018, 0.018 },
			}
		)
		m:egg("lapis", 0, 0.5, 0, 0.71, 0.92, 0.83, 0.21, 0, 0.35)
		m:plate(
			"onyx",
			{ { 0, 0.5, 0.25, 1, 0.2 }, { 0, 0.74, -0.2, 0.9, 0.38 }, { 0, 0.21, -1.34, 0.37, 0.21 } }
		)
		t:disc("bone", 2, 0, 1, 0.6, 0.08, V(0, 1, 0))
		t:cut("steel", { { 0, 0.4, 0, 0.42, 0.32 }, { 0, 0.9, 0, 0.27, 0.27 }, { 0, 1.7, 0.08, 0.01, 0.01 } })
		t:line("white", 0.08, { { 1, 1, 1 }, { 1, 1, 2 }, { 1, 2, 3 } })
		return a
	end
	test("hierarchical socket positions scale once", function()
		local a = sample()
		assert((a.byName.End.center - V(0.9, 2, 4)).Magnitude < 0.0001 and a.byName.End.scale == 0.5)
		assert(not pcall(a.root.joint, a.root, "End", "joint", 0, 0, 0))
		assert(not pcall(a.root.egg, a.root, "missing", 0, 0, 0, 1, 1, 1))
	end)
	for _, high in { true, false } do
		test("watertight outward lofts, winding and smooth frame transport, high=" .. tostring(high), function()
			for _, joint in sample().joints do
				for _, part in joint.surfaces do
					local rings, centers = Weave.rings(part, joint.scale, high)
					local edges, vertices = {}, {}
					local volume = 0
					local function vertex(v)
						assert(v.Magnitude < 10)
						table.insert(vertices, v)
						return #vertices
					end
					local function edge(a, b)
						local k = math.min(a, b) * 10000 + math.max(a, b)
						local count = edges[k] or 0
						assert(math.abs(count) < 2)
						edges[k] = count + math.sign(b - a)
					end
					Weave.faces(rings, centers, vertex, function(i, j, k)
						local a, b, c = vertices[i], vertices[j], vertices[k]
						local n = (b - a):Cross(c - a)
						assert(n.Magnitude > 1e-8, part.style)
						volume += a:Dot(n)
						edge(i, j)
						edge(j, k)
						edge(k, i)
					end)
					assert(volume > 0)
					for _, count in edges do
						assert(count == 0)
					end
				end
			end
		end)
	end
end
