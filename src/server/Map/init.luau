local Shared = game.ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Store = require(Shared.Store)
local Shell = require(script.Shell)
local Front = require(script.Front)
local Aisles = require(script.Aisles)
local Counter = require(script.Counter)
local Departments = require(script.Departments)
local Artifacts = require(script.Artifacts)
local Backstage = require(script.Backstage)
local Street = require(script.Street)

return function()
	local map = Instance.new("Model")
	map.Name = "BirchFalls"
	map.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local root = Build.new(map)
	root:box("Lot", 0, -0.64, 10, 184, 0.8, 160, "30363D", Enum.Material.Asphalt, true)
	Shell(root)
	local doors = Front(root)
	Aisles(root)
	Departments(root)
	Artifacts(root)
	Backstage(root)
	Street(root)
	for lane in Store.counters do
		Counter(root, lane)
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Staff"
	spawn.Anchored, spawn.Neutral, spawn.CanCollide = true, true, false
	spawn.CanQuery = false
	spawn.Size = Vector3.new(6, 0.15, 3)
	spawn.CFrame = CFrame.new(Store.spawn[1], 0.16, Store.spawn[2])
	spawn.Duration, spawn.Transparency = 0, 1
	spawn.Parent = map
	map:SetAttribute("Stations", #map:GetDescendants())
	map.Parent = workspace
	return { map = map, doors = doors, spawn = spawn }
end
