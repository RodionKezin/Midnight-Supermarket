-- No sleeping or engine clock: deliver a delayed attribute and children in
-- two batches, check the loader recovers and unsubscribes after completion.
local place = require("./Place")
local links = 0
local function map()
	local m = { Parent = true, items = {} }
	function m:GetAttribute()
		return self.count
	end
	function m:GetDescendants()
		return self.items
	end
	m.DescendantAdded = {
		Connect = function(_, cb)
			links += 1
			m.change = cb
			return {
				Disconnect = function()
					links -= 1
				end,
			}
		end,
	}
	return m
end
local model = map()
local boot = { Text = "" }
local t = 0
local delayed = false
place.overrides.task = {
	wait = function(dt)
		t += dt
		if t > 1 then
			model.count = 4
		end
		if t > 2 and #model.items == 0 then
			model.items = { 1, 2 }
			model.change()
		end
		if t >= 17 then
			delayed = string.find(boot.Text, "50%%") ~= nil
				and string.find(boot.Text, "продолжается") ~= nil
			model.items = { 1, 2, 3, 4 }
			model.change()
		end
		assert(t < 19)
		return dt
	end,
}
local loader = place.import(place.game.StarterPlayer.StarterPlayerScripts.Client.Loading)
assert(loader.map(model, boot))
assert(delayed and links == 0)
local before = t
assert(loader.map(model, boot) and t == before)
local removed = map()
removed.Parent = nil
assert(not loader.map(removed, boot) and links == 0)
print("OK · delayed level metadata, progressive loading and listener disposal")
