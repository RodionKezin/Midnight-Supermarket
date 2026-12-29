-- Park–Miller: all draws belong to this shift. Cosmetic randomness must not
-- perturb scheduling. The same seed + server inputs reproduces the sequence.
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

function Director:customer()
	local key
	if self.arrivals == 0 then
		key = "driver"
	else
		if #self.deck == 0 then
			self.deck = { "regular", "rush", "chat", "stranger", "forget", "driver" }
			for i = #self.deck, 2, -1 do
				local j = self:draw(i)
				self.deck[i], self.deck[j] = self.deck[j], self.deck[i]
			end
			if self.deck[#self.deck] == self.last then
				self.deck[1], self.deck[#self.deck] = self.deck[#self.deck], self.deck[1]
			end
		end
		key = table.remove(self.deck)
	end
	self.last = key
	self.arrivals += 1
	return key
end

function Director:open(now)
	self.nextGuest = now + 3
	self.nextDuty = now + 38
	self.quiet = now + 58
end

function Director:service(s, now, busy)
	local count = s.team
	if now < self.nextGuest or now >= s.closingAt - 35 then
		return
	end
	local active = 0
	for _, c in s.customers do
		if c.mode ~= "exit" then
			active += 1
		end
	end
	if #s.customers >= 4 or active >= math.min(count + 1, 4) or busy >= count then
		return
	end
	local guest = self:customer()
	self.nextGuest = now + math.max(17, 43 - 8 * count) + self:draw(10)
	return guest
end
return Director
