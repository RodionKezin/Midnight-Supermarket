-- Lune-only adapter. Resolve imports against *the built Rojo tree*, so
-- getting a filename, container or script.Parent wrong makes the test fail.
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local game = roblox.deserializePlace(fs.readFile("Midnight-Supermarket.rbxlx"))
local cache = {}
local loading = {}
local overrides = {}
local function import(m)
	local entry = m:IsA("Script") or m:IsA("LocalScript")
	assert(entry or m:IsA("ModuleScript"), "Invalid import: " .. tostring(m))
	if cache[m] ~= nil then
		return cache[m]
	end
	assert(not loading[m], "Cyclic module " .. m.Name)
	loading[m] = true
	local env = table.clone(roblox)
	env.script = m
	env.game = game
	env.workspace = game.Workspace
	env.require = import
	for k, v in overrides do
		env[k] = v
	end
	local value = luau.load(m.Source, { debugName = m:GetFullName(), environment = env })()
	if entry then
		return value
	end
	assert(value ~= nil, m.Name .. " returned nil")
	loading[m] = nil
	cache[m] = value
	return value
end
return { game = game, import = import, r = roblox, overrides = overrides }
