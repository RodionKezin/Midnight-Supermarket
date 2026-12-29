local place = require("./Place")
local world = place.import(place.game.ServerScriptService.Server.Map)()
local hulls, parts, lights = {}, 0, 0
for _, v in world.map:GetDescendants() do
	if v:IsA("BasePart") then
		assert(v.Anchored)
		parts += 1
		if v.CanCollide then
			table.insert(hulls, v)
		end
	elseif v:IsA("Light") then
		lights += 1
	end
end
print("Map:", parts, "anchored parts,", #hulls, "collision hulls,", lights, "lights")
