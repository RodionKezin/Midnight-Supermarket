-- Export assembled primitives directly from the compiled Rojo modules for offline art checks.
local T = require("../tests/Place")()
local process = require("@lune/process")
local fs, serde = require("@lune/fs"), require("@lune/serde")
local args = process.args
local use, Z, C = T.use, T.Z, T.C
local v, cf, a = T.r.Vector3.new, T.r.CFrame.new, T.r.CFrame.Angles
local Morph = use(C.Morph)
local G = use(Z.Shared.Geometry)
local root = T.r.Instance.new("Folder")
local function triples(x)
	return { x.X, x.Y, x.Z }
end
local job = { camera = { 0, 23, -62 }, at = { 0, 0, 0 }, scale = 56, w = 1440, h = 940, parts = {} }
local mode = args[1] or "roster"
if mode == "native" then
	local rig = use(C.Art.Rig)
	job.w, job.h, job.scale = 1280, 704, 27.6
	job.camera = { 0, 13, -49 }
	for i = 1, 4 do
		local x = if i % 2 == 0 then -6.76 else 6.76
		local y = if i > 2 then -6.626 else 1.642
		if i == 4 then
			y -= 0.21
		end
		rig.create(root, { beast = args[3] or "Ignis" }, cf(x, y, 0) * a(0, -0.521, 0), i, args[4] ~= "low")
	end
elseif mode == "roster" then
	local options = use(Z.Config.Rules).Starters
	local n = tonumber(args[3]) or 1
	for row, b in use(Z.Config.Bestiary).list do
		if row < n or row > n + 2 then
			continue
		end
		for index = 1, 4 do
			local x = (2.5 - index) * 13
			local y = (1 - (row - n)) * 11.6 - 2.4
			local f = cf(x, y, 0) * a(0, -0.59, 0)
			local entry = { beast = b.id, car = options[b.id] or b.car, look = {} }
			Morph.create(root, entry, f, index, true)
			G.post(root, cf(x, y - 0.35, 0), 11.6, 0.47, "273E59", T.r.Enum.Material.Metal)
			G.post(root, cf(x, y - 0.61, 0), 11.63, 0.1, b.crest)
		end
	end
elseif mode == "arena" then
	local arena = use(C.Arena).build(root, 3)
	local b = use(Z.Config.Bestiary).byId[args[3] or "Ignis"]
	local form = tonumber(args[4]) or 1
	local f = arena.base * a(0, -0.51, 0)
	Morph.create(
		root,
		{ beast = b.id, car = use(Z.Config.Rules).Starters[b.id] or b.car, look = {} },
		f,
		form,
		true
	)
	local origin = arena.base.Position
	local cam = T.r.CFrame.lookAt(origin + v(0, 5.65, -17.6), origin + v(0, if form == 4 then 3.58 else 2.1, 0))
	local fov = math.tan(math.rad(39 / 2)) * 16 / 9
	cam *= a(0, math.atan(554 / 1280 * fov), 0)
	job.camera = triples(cam.Position)
	job.at = triples(cam.Position + cam.LookVector * 25)
	job.lens = 18 / fov
	job.scale = nil
	job.w, job.h = 1280, 720
elseif mode == "region" then
	local region = args[3] or "Capital"
	local center = use(Z.Config.Atlas).regions[region].center
	local scene = use(T.S.Kingdom).build(root)
	scene[if region == "Capital" then "Frontier" else "Capital"]:Destroy()
	use(C.Transit).build(root, region, 3)
	local n = tonumber(args[4]) or 1
	job.camera = triples(center + v(84 * n, 85, 147))
	job.at = triples(center + v(-12, 17, -20))
	job.scale = nil
	job.lens = 21
	job.h = 810
	job.light = if region == "Capital" then "Day" else "Crater"
elseif mode == "track" then
	local track = use(Z.Shared.Track).get(args[3] or "Crown")
	use(C.Circuit).build(root, track, v(), 2)
	local here = tonumber(args[4]) or 0
	local reverse = args[5] == "front"
	local dir = if reverse then -1 else 1
	local path = use(Z.Shared.Track)
	job.light = track.config.style
	job.camera =
		triples(path.position(track, here - 20 * dir, if reverse then -6 else 4.2, if reverse then 4.8 else 6.5))
	job.at = triples(path.position(track, here + 20 * dir, 0, 3.4))
	job.lens = 23
	job.scale = nil
	job.h = 810
	for i, b in use(Z.Config.Bestiary).list do
		local grid = { { 0, -1.8, 2 }, { 9, 8, 1 }, { 15, -12, 3 }, { 31, 0, 3 }, { 24, 15, 2 }, { 39, -12, 4 } }
		local row = grid[i]
		local f = path.frame(track, here + dir * row[1], row[2], 0.22) * a(0, (i % 3 - 1) * 0.12, 0)
		Morph.create(
			root,
			{ beast = b.id, car = use(Z.Config.Rules).Starters[b.id] or b.car, look = {} },
			f,
			row[3],
			true
		)
	end
else
	error("Unknown review scene")
end
for _, p in root:GetDescendants() do
	if not p:IsA("BasePart") then
		continue
	end
	local ok, alpha = pcall(function()
		return p.Transparency
	end)
	if ok and alpha >= 0.85 then
		continue
	end
	local color = p.Color
	local k = if p:IsA("WedgePart") then "Wedge" elseif p:IsA("Part") and p.Shape then p.Shape.Name else "Block"
	table.insert(
		job.parts,
		{ k, triples(p.Size), { p.CFrame:GetComponents() }, { color.R, color.G, color.B }, p.Material.Name }
	)
end
fs.writeFile(args[2] or "review.json", serde.encode("json", job))
print(mode, #job.parts, "pieces")
