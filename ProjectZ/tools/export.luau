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
if mode == "roster" then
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
elseif mode == "track" then
	local track = use(Z.Shared.Track).get(args[3] or "Crown")
	use(C.Circuit).build(root, track, v(), 2)
	local here = tonumber(args[4]) or 0
	job.camera = triples(use(Z.Shared.Track).position(track, here - 28, 6, 9))
	job.at = triples(use(Z.Shared.Track).position(track, here + 27, 0, 4))
	job.scale = nil
	job.h = 810
	for i, b in use(Z.Config.Bestiary).list do
		local f = use(Z.Shared.Track).frame(track, here + 16 * math.floor((i-1)/3)+2.1*i, ((i-1)%3-1)*10, 0.1)
		Morph.create(
			root,
			{ beast = b.id, car = use(Z.Config.Rules).Starters[b.id] or b.car, look = {} },
			f,
			1,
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
