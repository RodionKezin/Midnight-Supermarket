local build = require("./Place")
local T = build()
local n = 0
local function test(label, body)
	local ok, reason = pcall(body)
	assert(ok, label .. " -> " .. tostring(reason))
	n += 1
end
for _, name in
	{
		"core",
		"racing",
		"network",
		"geometry",
		"forms",
		"sculpt",
		"art",
		"music",
		"screens",
		"controls",
		"panels",
		"adventure",
		"rivals",
		"online",
		"garage",
		"companions",
		"trails",
		"maps",
		"paths",
		"progression",
		"ghost",
		"sessions",
		"boot",
	}
do
	local start = n
	require("./" .. name)(T, test)
	print(name, n - start)
end
print("PASS", n, "scenarios")
