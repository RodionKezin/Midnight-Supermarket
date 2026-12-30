local Session = require("../src/server/Session")
local Store = require("../src/shared/Store")
local r = Session.new(17, 0)
local s = r.s
assert(r:join("a") and r:join("b"))
local p = Store.sites.punch
local face = { X = p.x, Y = p.y, Z = p.z + 4 }
local function clear()
	return true
end
assert(not r:act("a", "use", "punch", "", 1, face, function()
	return false
end))
assert(r:act("a", "use", "punch", "", 1, face, clear))
for i = 2, 60 do
	r:tick(i, {})
	if s.customers[1] and s.customers[1].mode == "till" then
		break
	end
end
local c = s.customers[1]
assert(c.key == "driver" and c.lane == 1 and c.mode == "till" and s.stock[1] == 2)
local t = c.since + 0.1
assert(not r:act("a", "use", "till1", "", t, face, clear))
local function till(w, verb, arg)
	t += 0.3
	return r:act(w, verb, "till1", arg or c.id, t, { X = -13, Y = 5, Z = 20 }, clear)
end
assert(till("a", "use") and not till("b", "use"))
assert(not till("a", "card"))
assert(not till("a", "scan", "stale"))
assert(till("a", "scan") and c.total == 349)
r:leave("a")
assert(till("b", "use") and till("b", "scan") and not till("b", "scan"))
assert(c.total == 538 and not till("b", "card"))
assert(till("b", "cash") and not till("b", "cash"))
assert(s.served == 1 and s.receipts[1].total == 538 and s.carbon and not r.staff.b.till)
assert(Store.money(c.total) == "$5.38")
assert(r:act("b", "use", "stub", "", t + 1, { X = -9, Y = 5, Z = 19 }, clear))
assert(s.clues.stub)
print("OK · time clock, aisle, till, co-op handover, payment and transfer stub")
