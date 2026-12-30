local Session = require("../src/server/Session")
local Customers = require("../src/server/Customers")
local Mystery = require("../src/server/Mystery")
local Story = require("../src/shared/Story")
local Focus = require("../src/shared/Focus")
local Store = require("../src/shared/Store")
local function clear()
	return true
end
local function start()
	local r = Session.new(999, 0)
	r:join("clerk")
	r:open(1)
	return r
end
local function act(r, t, id, verb, arg)
	local p = Focus.point(r.s, id, t) or Store.sites.punch
	return r:act("clerk", verb or "use", id, arg or "", t, { X = p.x, Y = 4.72, Z = p.z + 2 }, clear)
end
for _, report in { false, true } do
	local r = start()
	assert(act(r, 2, "archive"))
	Mystery.event(r, "tape", 280)
	assert(act(r, 281, "cctv") and act(r, 282, "cctv", "watch", "4"))
	assert(act(r, 283, "cctv", "record"))
	assert(Story.allowed(r.s, "copy"))
	assert(act(r, 284, "tape", "evidence", if report then "send" else "keep"))
	if report then
		assert(not Story.allowed(r.s, "copy"))
		assert(act(r, 285, "cctv") and act(r, 286, "cctv", "watch", "4"))
		assert(not act(r, 287, "cctv", "record"))
		assert(act(r, 288, "cctv", "cancel"))
	else
		assert(Story.allowed(r.s, "copy"))
	end
	Mystery.close(r, 465)
	assert(act(r, 466, "copy", "vote") == not report)
end
local r = start()
local c = Customers.spawn(r, "forget", 2)
for _ = 1, 3 do
	Customers.tick(r, c.due)
end
assert(c.mode == "ask")
local t = c.since + 1
r.s.beacon, r.s.clues.stub = true, true
assert(not Story.allowed(r.s, "ride"))
assert(act(r, t, c.id))
assert(r.s.helped == 1 and r.s.clues.list and Story.allowed(r.s, "ride"))
assert(table.find(c.items, "cells"))
act(r, t + 0.1, c.id)
assert(r.s.helped == 1)
print("OK · distinct consequences of keeping, erasing, recognizing and helping")
