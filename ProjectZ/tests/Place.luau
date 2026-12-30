-- Load production sources from the actual place, with isolated Roblox service doubles.
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local function build()
	local world = roblox.deserializePlace(fs.readFile("ProjectZ.rbxlx"))
	local cache, busy, env = {}, {}, table.clone(roblox)
	local function use(module)
		assert(module, "Missing Rojo dependency")
		if cache[module] ~= nil then
			return cache[module]
		end
		assert(not busy[module], "Cycle at " .. module.Name)
		busy[module] = true
		local scoped = table.clone(env)
		scoped.script, scoped.require = module, use
		local chunk = luau.load(module.Source, { debugName = module:GetFullName(), environment = scoped })
		local value = chunk()
		if module:IsA("ModuleScript") then
			assert(value ~= nil, "No module result")
		end
		cache[module], busy[module] = value, nil
		return value
	end
	env.game, env.workspace = world, world.Workspace
	return {
		world = world,
		env = env,
		use = use,
		r = roblox,
		S = world.ServerScriptService.ZServer,
		C = world.StarterPlayer.StarterPlayerScripts.ZClient,
		Z = world.ReplicatedStorage.Z,
	}
end
return build
