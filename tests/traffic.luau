-- A deliberately unattended shop leaves people in line and at empty
-- shelves. A later visit must never duplicate someone who is still there.
local Session = require("../src/server/Session")
local Store = require("../src/shared/Store")
local Paths = require("../src/shared/Paths")

local function unattended(seed, team)
	local r = Session.new(seed, 0)
	for slot = 1, team do
		assert(r:join(tostring(slot)))
	end
	r:open(1)
	local visits, repeats, neighbors = {}, 0, 0
	local last = 0
	for step = 4, Store.duration * 2 do
		local t = step / 2
		r:tick(t)
		if last == r.revision then
			continue
		end
		last = r.revision
		local present = {}
		local queue = r.s.customers
		assert(#queue <= 4)
		for i, c in queue do
			assert(
				not present[c.key],
				("Duplicate %s, seed %d team %d second %.1f"):format(c.key, seed, team, t)
			)
			present[c.key] = true
			if visits[c.key] ~= c.number then
				if visits[c.key] then
					repeats += 1
				end
				visits[c.key] = c.number
			end
			if #c.path > 2 then
				continue
			end
			local x, z = Paths.sample(c, t)
			for j = 1, i - 1 do
				local other = queue[j]
				if #other.path == 2 then
					local u, v = Paths.sample(other, t)
					assert(
						(x - u) ^ 2 + (z - v) ^ 2 >= 3 ^ 2,
						("Overlap %s/%s, seed %d team %d second %.1f"):format(c.key, other.key, seed, team, t)
					)
					if x == u and z < 8 and v < 8 then
						neighbors += 1
					end
				end
			end
		end
	end
	assert(r.s.phase == "result")
	return repeats, neighbors
end

local returns, shared = 0, 0
for team = 1, 4 do
	for seed = 1, 250 do
		local repeats, neighbors = unattended(seed, team)
		returns += repeats
		shared += neighbors
	end
end
assert(returns > 0 and shared > 0)
print(
	"OK · 1,000 unattended shifts · no duplicate visitors or overlapping stationary shoppers, including shared shelves"
)
