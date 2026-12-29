-- Run from the project root with: luau tests/shift.luau
local Config = require("../src/shared/Config")
local Route = require("../src/shared/Route")
local Shift = require("../src/server/Shift")
math.randomseed(430)

for lane = 1, 2 do
	for shelf = lane * 2 - 1, lane * 2 do
		local c = { lane = lane, shelf = shelf, start = 0 }
		local x, z = Route.sample(c, Route.browse)
		assert(math.abs(x - Route.shelfX(shelf)) == 5 and z == -5)
		x, z = Route.sample(c, Route.ready)
		assert(x == (if lane == 1 then -16 else 16) and z == 19)
		c.left = Route.ready
		x, z = Route.sample(c, c.left + Route.exit)
		assert(x == 0 and z == 54)
	end
end

local round = Shift.new(Config, Route, 0)
local s = round.state
local a, b = {}, {}
round:tick(0)
local shelf = s.customers[1].shelf
s.stock[shelf] = 0
round:tick(Route.ready)
round:act(a, "cash", 1, 24)
assert(s.served == 0)
round:act(b, "stock", shelf, 25)
assert(s.stock[shelf] == 0)
round:act(a, "box", 1, 26)
round:act(a, "stock", shelf, 27)
assert(not a.box and s.stock[shelf] == 2)
round:tick(28)
assert(s.stock[shelf] == 1)
round:act(a, "cash", 1, 29)
round:act(b, "cash", 1, 29)
assert(s.served == 1 and s.score == 16)
local event = s.event
round:act(b, "report", event % 8 + 1, 30)
round:act(b, "report", event, 31)
assert(s.falseCalls == 1 and s.found == 0)
round:act(a, "report", event, 32)
round:act({}, "report", event, 32.1)
assert(s.found == 1 and s.falseCalls == 1)
assert(not round:act(a, "job", s.job, Config.duration))
assert(s.jobs == 0)

local idle = Shift.new(Config, Route, 0)
for t = 0, Config.duration do
	idle:tick(t)
end
assert(idle.state.won == false and idle.state.lost > 0 and idle.state.missed == 8)

-- Exercise the same rules with rotating staff. No character movement simulated.
for run = 1, 100 do
	local staff = table.create(1 + (run - 1) % 4)
	for i = 1, 1 + (run - 1) % 4 do
		staff[i] = {}
	end
	local gameRound = Shift.new(Config, Route, 1000)
	local state = gameRound.state
	local seen = {}
	assert(state.score == 0 and state.stock[1] == 2 and not state.customers[1])
	for second = 0, Config.duration - 1 do
		local t = 1000 + second
		local worker = staff[second % #staff + 1]
		assert(gameRound:tick(t))
		if state.event then
			assert(not seen[state.event])
			seen[state.event] = true
			gameRound:act(worker, "report", state.event, t)
		elseif state.job then
			gameRound:act(worker, "job", state.job, t)
		else
			for i, c in state.customers do
				if c and not c.left and t >= c.start + Route.ready then
					if c.hasItem then
						gameRound:act(worker, "cash", i, t)
					elseif worker.box then
						gameRound:act(worker, "stock", c.shelf, t)
					else
						gameRound:act(worker, "box", 1, t)
					end
					break
				end
			end
		end
	end
	assert(not gameRound:tick(1000 + Config.duration))
	assert(state.won and state.found == 8 and state.jobs > 0 and state.restocked > 0)
	assert(
		state.score
			== state.served * 12
				+ state.jobs * 8
				+ state.restocked * 4
				+ state.found * 15
				- state.lost * 5
	)
end
print("PASS: routes, stock, duplicate checkout, radio cooldown, idle loss, 100 full rounds")
