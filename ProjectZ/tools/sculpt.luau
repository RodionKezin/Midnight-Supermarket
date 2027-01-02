-- Lune exports the exact ring frames used in play. Blender builds faces, UV islands, maps and interchange files.
local T = require("../tests/Place")()
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local out, id, choice = table.unpack(process.args)
assert(out and id, "lune run tools/sculpt.luau <output.json> <beast> [0..4]")
local Art = T.C.Art
local Library = T.use(Art.Library)
local Weave = T.use(Art.Weave)
local function triple(v)
	return { v.X, v.Y, v.Z }
end
local function array(points)
	local result = table.create(#points)
	for i, v in points do
		result[i] = triple(v)
	end
	return result
end
local bundle = { id = id, forms = {} }
for form = 0, 4 do
	if choice and form ~= tonumber(choice) then
		continue
	end
	local draft = Library.create({ beast = id }, form)
	local page = { form = form, joints = {} }
	for _, j in draft.joints do
		local node = {
			name = j.name,
			parent = if j.parent then j.parent.name else "",
			kind = j.kind,
			center = triple(j.center),
			surfaces = {},
		}
		for _, s in j.surfaces do
			local rings, centers = Weave.rings(s, j.scale, true)
			local part = {
				color = s.color,
				pigment = s.pigment,
				finish = s.finish,
				style = s.style,
				rings = {},
				centers = array(centers),
			}
			for i, loop in rings do
				part.rings[i] = array(loop)
			end
			table.insert(node.surfaces, part)
		end
		table.insert(page.joints, node)
	end
	table.insert(bundle.forms, page)
end
fs.writeFile(out, serde.encode("json", bundle))
print(id, #bundle.forms, "assemblies ->", out)
