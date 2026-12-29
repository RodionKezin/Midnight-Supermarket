-- Deterministic server simulations. They submit intents from scripted positions;
-- they do not claim that real avatars can teleport or that a route is fun.
local Session = require("../src/server/Session")
local Story = require("../src/shared/Story")
local Store = require("../src/shared/Store")
local Access = require("../src/server/Access")
local Work = require("../src/server/Work")
local Mystery = require("../src/server/Mystery")
local function clear()
	return true
end
local function at(key)
	local p = Store.sites[key]
	return { X = p.x, Y = 4.75, Z = p.z + 1 }
end
local function use(r, t, key, verb, arg, who)
	return r:act(
		who or "a",
		verb or "use",
		key,
		arg or "",
		t,
		at(if verb == "vote" or verb == "evidence" then "punch" else key),
		clear
	)
end

local function security()
	local bucket = {}
	assert(Access.accept(bucket, 0, "sync", "", "", 0))
	for _, packet in
		{
			{ 0, "use", {}, "", 0 },
			{ 1, "join", "", false, 0 },
			{ 2, "vote", "", "", 0 / 0 },
			{ 3, "win", "", "", 1 },
			{ 4, "scan", string.rep("x", 300), "", 1 },
		}
	do
		assert(not Access.accept(bucket, table.unpack(packet)))
	end
	assert(Access.accept(bucket, 2, "scan", "till1", "person1", 1))
	assert(not Access.accept(bucket, 2, "scan", "till1", "person1", 1))
	local r = Session.new(23, 0)
	for _, id in { "a", "b", "c", "d" } do
		assert(r:join(id))
	end
	assert(not r:join("f") and not r:join("a"))
	assert(not use(r, 1, "punch", "use", "", "f"))
	assert(use(r, 2, "punch"))
	assert(not use(r, 2, "till1", "cash", "person1"))
	assert(not use(r, 2, "stock", "take", "inf"))
	assert(not use(r, 2, "stock", "take", "1"))
	r.s.stock[1] = 1
	assert(use(r, 2, "stock", "take", "1"))
	assert(not use(r, 2, "stock", "take", "1", "b"))
	assert(not use(r, 2, "shelf2"))
	r:leave("a")
	assert(r:join("a") and not r.staff.a.carry and not r.s.reserved[1])
	assert(use(r, 2, "stock", "take", "1", "b"))
	assert(use(r, 2, "shelf1", "use", "", "b"))
	assert(r.s.work == 1 and r.s.stock[1] == 3)
	assert(not use(r, 3, "cctv", "record"))
	assert(use(r, 3, "cctv"))
	assert(not use(r, 3, "cctv", "watch", "5"))
	assert(use(r, 3, "cctv", "watch", "4"))
	assert(not use(r, 3, "cctv", "record"))
	assert(not use(r, 4, "cctv", "record"))
	r:tick(5, { a = at("stock") })
	assert(not r.staff.a.feed)
	assert(not use(r, 6, "punch", "vote", "seal"))
	assert(not use(r, 6, "stub"))
	assert(not use(r, 6, "breaker", "switch", "1"))
	assert(not use(r, 6, "punch", "evidence", "keep"))
	assert(not use(r, 6, "cctv", "vote", "ride"))
end
local function jobs()
	local r = Session.new(848, 0)
	r:join("a")
	r:join("b")
	use(r, 0, "punch")
	Work.assign(r, "clean")
	assert(not use(r, 2, "spill"))
	assert(use(r, 2, "mop") and not use(r, 2, "mop", "use", "", "b"))
	assert(use(r, 2, "spill") and not r.s.mop)
	Work.assign(r, "truck")
	assert(not use(r, 4, "dock", "manifest", "999"))
	assert(use(r, 4, "dock", "manifest", r.s.bill) and use(r, 5, "stock"))
	Work.assign(r, "frost")
	for i = 1, 5 do
		if r.s.temp == 38 then
			break
		end
		assert(use(r, 6 + i, "chiller", "adjust", if r.s.temp > 38 then "down" else "up"))
	end
	Work.assign(r, "collect")
	assert(use(r, 15, "cart"))
	assert(use(r, 16, "bay"))
	assert(r.s.work == 4 and #r.s.jobs == 0)
end

local function handover()
	local r = Session.new(515, 100)
	assert(r:join("a") and r:join("b"))
	assert(use(r, 100, "punch"))
	r.director.act = 2
	r.s.clues.photo = true
	Mystery.event(r, "blank", 105)
	assert(use(r, 106, "photo"))
	assert(
		use(r, 107, "blank", "evidence", "keep", "b") and not use(r, 107, "blank", "evidence", "send", "a")
	)
	assert(r.s.saved == 1 and #r.s.journal == 1)
	r.s.clues.archive = true
	Mystery.close(r, 565)
	assert(use(r, 565, "copy", "vote", "", "a"))
	assert(use(r, 566, "seal", "vote", "", "a") and r.s.votes.copy == 0 and r.s.votes.seal == 1)
	r:leave("a")
	assert(r.s.votes.seal == 0)
	assert(r:join("c") and r.staff.c.slot == 1)
	assert(use(r, 568, "copy", "vote", "", "b"))
	assert(use(r, 569, "copy", "vote", "", "c"))
	r:tick(570)
	r:tick(577)
	assert(r.s.outcome == "copy" and not r:join("a"))
	r:tick(592)
	assert(r.s.phase == "result" and Store.time(r.s, 592) == "00:17")
end

local function simulate(seed, count, want, spare)
	local r = Session.new(seed, 0)
	local s = r.s
	local staff = { "a", "b", "c", "d" }
	for i = 1, count do
		assert(r:join(staff[i]))
	end
	local log, seen, seenID = {}, {}, {}
	local blackout = false
	local guestNumber = 0
	local function radio(t, verb, key, arg, user)
		return r:act(user or "a", verb, key, arg, t, at("punch"), clear)
	end
	if want ~= "idle" then
		assert(use(r, 0, "punch"))
	end
	local jobCount = 0
	local positions = { a = at("punch"), b = at("stub"), c = at("stock"), d = at("clock") }
	for i = count + 1, 4 do
		positions[staff[i]] = nil
	end
	local outage = 0
	for step = 0, Store.duration * 2 do
		local t = step / 2
		if t >= 10 and not s.clues.photo and want ~= "idle" and not r.staff.a.till then
			assert(use(r, t, "photo"))
		end
		if t >= 70 and not s.clues.archive and want ~= "idle" and not r.staff.a.till then
			assert(use(r, t, "archive"))
		end
		while #r.out > 0 do
			local line = table.remove(r.out)
			if line.by == "МЭЙ  /  ПОРУЧЕНИЕ" then
				jobCount += 1
			end
		end
		r:tick(t, positions)
		if s.phase == "result" then
			assert(not use(r, t, "punch"))
			break
		end
		if s.power then
			if not blackout then
				outage += 1
				blackout = true
				assert(not use(r, t, "breaker", "switch", "4"))
			end
			if want ~= "idle" and not r.staff.a.till then
				assert(use(r, t, "breaker", "switch", tostring(s.power.order[s.power.step])))
			end
		else
			blackout = false
		end
		if s.incident and not seenID[s.incident.at] then
			local e = s.incident
			assert(not seen[e.key])
			seen[e.key], seenID[e.at] = true, true
			table.insert(log, e.key .. "@" .. t)
			assert(not radio(t, "evidence", e.key, "keep"))
		end
		for _, c in s.customers do
			if c.number > guestNumber then
				guestNumber = c.number
				table.insert(log, c.key .. "@" .. t)
			end
			if c.mode == "till" and want ~= "idle" and s.phase == "work" then
				local lane = "till" .. c.lane
				local w = staff[math.min(c.lane, count)]
				if not r.staff[w].feed and not s.power and t - c.since >= 1 then
					positions[w] = at(lane)
					if not c.owner and not r.staff[w].till then
						use(r, t, lane, "use", "", w)
					elseif c.owner == w then
						use(r, t, lane, if c.scanned < #c.items then "scan" else c.tender, c.id, w)
					end
				end
			end
		end
		assert(#s.customers <= 4)
		for _, n in s.stock do
			assert(n >= 0 and n <= 3)
		end
		if want == "idle" then
			continue
		end
		if s.phase == "work" and not r.staff.a.till then
			if s.carbon and not s.clues.stub then
				assert(use(r, t, "stub"))
			end
			local e = s.incident
			if e and e.key == "tape" and not s.clues.footage then
				positions.a = at("cctv")
				if not r.staff.a.feed then
					assert(use(r, t, "cctv"))
				elseif r.staff.a.feed == 1 then
					assert(use(r, t, "cctv", "watch", "4"))
				elseif t - r.staff.a.since > 1 then
					assert(use(r, t, "cctv", "record"))
				end
			elseif e and not spare then
				if not e.examined then
					assert(use(r, t, Story.events[e.key].target))
				elseif t > e.at + 5 then
					assert(radio(t, "evidence", e.key, if want == "seal" then "send" else "keep"))
					assert(not radio(t, "evidence", e.key, "keep"))
				end
			elseif not spare then
				local key = s.jobs[1]
				if key == "truck" then
					use(r, t, "dock", "manifest", s.bill)
					use(r, t, "stock")
				elseif key == "clean" then
					use(r, t, "mop")
					use(r, t, "spill")
				elseif key == "collect" then
					use(r, t, "cart")
					use(r, t, "bay")
				elseif key == "frost" then
					use(r, t, "chiller", "adjust", if s.temp < 38 then "up" else "down")
				end
			end
		end
		if s.phase == "closing" and not r.staff.a.vote and not r.staff.a.till then
			if want == "ride" then
				assert(not radio(t, "vote", "ride", ""))
				assert(use(r, t, "beacon"))
			end
			for i = 1, count do
				local user = staff[i]
				if not r.staff[user].till then
					assert(
						radio(
							t,
							"vote",
							if want == "tie" then (if i == 1 then "copy" else "seal") else want,
							"",
							user
						)
					)
				end
			end
		end
	end
	assert(s.phase == "result")
	assert(s.outcome == (if want == "idle" or want == "tie" then "loop" else want), s.outcome)
	if want ~= "idle" then
		assert(guestNumber >= 4 and s.served > 0 and outage == 1 and s.trace)
		assert(s.clues.footage)
		if not spare then
			assert(jobCount >= 1 and s.work >= 1)
		end
	end
	return table.concat(log, ","), jobCount, seen
end
security()
jobs()
handover()
local events = {}
for i = 1, 60 do
	local choice = ({ "ride", "seal", "copy" })[i % 3 + 1]
	local players = i % 4 + 1
	local log, jobsAssigned, seen = simulate(i * 1717, players, choice)
	for k in seen do
		events[k] = true
	end
	if i <= 4 then
		assert(simulate(i * 1717, players, choice) == log)
		print(players, "players · assignments", jobsAssigned)
	end
end
for k in Story.events do
	assert(events[k], "not exercised: " .. k)
end
simulate(13, 2, "tie")
simulate(1, 1, "idle")
simulate(84, 1, "seal", true)
print("OK · complete shifts, team sizes, votes, incidents, work, access, same-seed replay")
