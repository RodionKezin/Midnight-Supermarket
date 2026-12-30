-- Park–Miller: all draws belong to this shift. Cosmetic randomness must not
-- perturb scheduling. The same seed + server inputs reproduces the sequence.
local Store = require(if script then game.ReplicatedStorage.Shared.Store else "../shared/Store")
local Story = require(if script then game.ReplicatedStorage.Shared.Story else "../shared/Story")
local Mystery = require(if script then script.Parent.Mystery else "./Mystery")
local Work = require(if script then script.Parent.Work else "./Work")
local Director = {}
Director.__index = Director

function Director.new(seed)
	return setmetatable({
		value = math.clamp(math.floor(seed), 1, 2147483646),
		deck = {},
		last = "",
		arrivals = 0,
		nextGuest = 0,
		nextDuty = 0,
		quiet = 0,
	}, Director)
end

function Director:draw(n)
	self.value = (self.value * 48271) % 2147483647
	return self.value % n + 1
end

function Director:choose(options)
	return options[self:draw(#options)]
end

local function nextAbsent(deck, inside, last)
	for i = #deck, 1, -1 do
		local key = deck[i]
		if key ~= last and not inside[key] then
			return table.remove(deck, i)
		end
	end
	return nil
end

function Director:customer(inside)
	local key
	if self.arrivals == 0 then
		key = "driver"
	else
		key = nextAbsent(self.deck, inside, self.last)
		if not key then
			-- Keep deferred names at the top. A visit only ends once the
			-- previous actor has walked all the way out of the parking lot.
			local fresh = {}
			for _, name in { "regular", "rush", "chat", "stranger", "forget", "driver" } do
				if not table.find(self.deck, name) then
					table.insert(fresh, name)
				end
			end
			for i = #fresh, 2, -1 do
				local j = self:draw(i)
				fresh[i], fresh[j] = fresh[j], fresh[i]
			end
			table.move(self.deck, 1, #self.deck, #fresh + 1, fresh)
			self.deck = fresh
			key = nextAbsent(self.deck, inside, self.last)
		end
	end
	self.last = key
	self.arrivals += 1
	return key
end

function Director:open(now)
	self.nextGuest = now + 3
	self.nextDuty = now + 38
	self.quiet = now + 67
	self.stormAt = now + 162 + self:draw(23)
	self.nextProbe = self.quiet
	self.previousJob = ""
	self.act = 1
end

function Director:service(s, now, busy)
	local count = s.team
	if now < self.nextGuest or now >= s.closingAt - 35 then
		return
	end
	local active, inside = 0, {}
	for _, c in s.customers do
		inside[c.key] = true
		if c.mode ~= "exit" then
			active += 1
		end
	end
	if
		#s.customers >= 4
		or active >= math.min(count + 1, 4)
		or busy >= count
		or (s.incident and count == 1 and active > 0)
	then
		return
	end
	local guest = self:customer(inside)
	self.nextGuest = now + math.max(17, 43 + Story.weather[s.weather].pace - 8 * count) + self:draw(10)
	return guest
end

local function nearby(positions)
	local zones = {}
	for _, pos in positions do
		zones[Store.zone(pos.X, pos.Z)] = true
	end
	return zones
end

-- Stable iteration order is deliberate: hash-table traversal must not affect replay.
local pool = { "minute", "notice", "cold", "fare", "ring", "blank", "open" }
function Director:pick(r, positions)
	local s = r.s
	local zones = nearby(positions)
	local candidates = {}
	for _, key in pool do
		local e = Story.events[key]
		if r.seen[key] or e.level > self.act then
			continue
		end
		if key == "cold" and table.find(s.jobs, "frost") then
			continue
		end
		if key == "open" and (s.back or table.find(s.jobs, "truck")) then
			continue
		end
		if key == "blank" and not s.clues.photo then
			continue
		end
		local n = 1
		for _, zone in e.zones do
			if zones[zone] then
				n += 4
				break
			end
		end
		if e.level == self.act then
			n += 2
		end
		if s.clues.stub and (key == "ring" or key == "fare") then
			n += 2
		end
		if s.reported > 0 and key == "blank" then
			n += 3
		end
		for _ = 1, n do
			table.insert(candidates, key)
		end
	end
	if #candidates > 0 then
		return self:choose(candidates)
	end
	return nil
end

function Director:duty(r, now)
	local choices = {}
	for _, key in { "clean", "collect", "frost", "truck" } do
		if self.previousJob == key or table.find(r.s.jobs, key) then
			continue
		end
		if
			r.s.incident
			and (
				(key == "truck" and r.s.incident.key == "open")
				or (key == "frost" and r.s.incident.key == "cold")
			)
		then
			continue
		end
		table.insert(choices, key)
	end
	if #choices > 0 then
		local taskKey = if self.previousJob == "" and r.s.weather == 2 then "clean" else self:choose(choices)
		Work.assign(r, taskKey)
		self.previousJob = taskKey
	end
	self.nextDuty = now + 67 - r.s.team * 7 + self:draw(16)
end

function Director:advance(r, now, positions, busy)
	local s = r.s
	local elapsed = now - s.start
	if s.phase == "closing" then
		local n = s.votes.ride + s.votes.seal + s.votes.copy
		local previous = s.deciding
		if n == s.team and s.team > 0 then
			s.deciding = s.deciding or now + 6
		else
			s.deciding = nil
		end
		if previous ~= s.deciding then
			r:dirty()
		end
		if now >= s.finish - 14 or (s.deciding and now >= s.deciding) then
			Mystery.finish(r, now)
		end
		return nil
	end
	if now >= s.closingAt then
		Mystery.close(r, now)
		return nil
	end
	Mystery.update(r, now, busy)
	if s.power then
		-- A solo player can let the backup timer trip instead of solving the panel.
		if now >= s.power.at + 54 then
			Mystery.restore(r, now, false)
		end
		return nil
	end
	local free = s.team - busy
	local atTill = 0
	for _, w in r.staff do
		if w.till then
			atTill += 1
		end
	end
	-- Reserve quiet windows before the breaker, the recording and Ruth's return.
	if self.act == 1 and now >= self.stormAt - 17 then
		if
			now >= self.stormAt
			and atTill == 0
			and not s.incident
			and (free > 0 or now >= self.stormAt + 16)
		then
			self.act = 2
			Mystery.failure(r, now)
			for _, c in s.customers do
				if c.mode == "till" then
					c.due += 24
				end
			end
		end
		return nil
	end
	if self.act == 2 and elapsed >= 267 then
		if elapsed >= 280 and atTill == 0 and not s.incident and (free > 0 or elapsed >= 302) then
			self.act = 3
			Mystery.event(r, "tape", now)
			self.nextGuest = now + 21
		end
		return nil
	end
	if self.act == 3 and elapsed >= 348 then
		if elapsed >= 367 and #s.customers < 4 and atTill == 0 and (free > 0 or elapsed >= 381) then
			self.act = 4
			self.nextGuest = now + 44
			self.quiet = now + 41
			r:say(
				nil,
				"Дверь открылась для сотрудника 17. Карточку отметили снаружи.",
				"bell",
				"ТАБЕЛЬ"
			)
			return "ruth"
		end
		return nil
	end
	if free <= 0 or now >= (s.closingAt - 32) then
		return nil
	end
	-- Leave room for the receipt and the customer’s last words.
	if self.lastSale and now - self.lastSale < (if s.team == 1 then 7 else 3) then
		return nil
	end
	local window = (self.act == 1 and now < self.stormAt - 50)
		or (self.act == 2 and elapsed < 240)
		or (self.act == 4 and elapsed < 416)
	local hands = 0
	for _, w in r.staff do
		if w.carry or w.feed then
			hands += 1
		end
	end
	if window and hands < free and not s.incident and now >= self.quiet and now >= self.nextProbe then
		local key = self:pick(r, positions)
		self.nextProbe = now + 15
		if key then
			Mystery.event(r, key, now)
			self.nextGuest = math.max(self.nextGuest, now + 13)
			return nil
		end
	end
	if
		hands < free
		and now >= self.nextDuty
		and #s.jobs < math.ceil(s.team * 0.5)
		and not s.incident
		and now < self.nextGuest - 5
		and now >= self.quiet - 29
	then
		self:duty(r, now)
		return nil
	end
	return self:service(s, now, busy)
end
return Director
