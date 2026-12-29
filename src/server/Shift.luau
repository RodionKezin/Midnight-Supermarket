-- Pure round rules. All timestamps come from the server.
local Shift = {}
Shift.__index = Shift

function Shift.new(config, route, now)
	local deck = {}
	for i = 1, #config.events do
		table.insert(deck, math.random(i), i)
	end
	return setmetatable({
		config = config,
		route = route,
		deck = deck,
		nextEvent = now + 12,
		nextJob = now + 4,
		nextArrival = { now, now + 14 },
		state = {
			finish = now + config.duration,
			stock = { 2, 2, 2, 2 },
			customers = { false, false },
			served = 0,
			lost = 0,
			restocked = 0,
			jobs = 0,
			found = 0,
			missed = 0,
			falseCalls = 0,
			score = 0,
		},
	}, Shift)
end

function Shift:tick(now)
	local s = self.state
	if now >= s.finish then
		s.won = s.score >= 100 and s.served >= 3 and s.found >= 2
		return false
	end
	if not s.job and now >= self.nextJob then
		s.job = math.random(#self.config.jobs)
	end
	if s.event and now >= s.eventAt + 26 then
		s.event = nil
		s.missed += 1
		s.score -= 5
	elseif not s.event and now >= self.nextEvent and #self.deck > 0 then
		s.event, s.eventAt = table.remove(self.deck), now
		self.nextEvent = now + 35
	end
	for lane = 1, 2 do
		local c = s.customers[lane]
		if not c and now >= self.nextArrival[lane] and now < s.finish - 27 then
			local shelf = (lane - 1) * 2 + math.random(2)
			s.customers[lane] = { lane = lane, start = now, shelf = shelf, style = math.random(4) }
		elseif c then
			local age = now - c.start
			if c.left then
				if now >= c.left + self.route.exit then
					s.customers[lane] = false
					self.nextArrival[lane] = now + math.random(2, 6)
				end
			elseif age >= self.route.ready + self.route.patience then
				c.left = now
				s.lost += 1
				s.score -= 5
			elseif age >= self.route.browse and not c.hasItem and s.stock[c.shelf] > 0 then
				s.stock[c.shelf] -= 1
				c.hasItem = true
			end
		end
	end
	return true
end

function Shift:act(worker, kind, index, now)
	local s = self.state
	if now >= s.finish then
		return
	end
	if kind == "cash" then
		local c = s.customers[index]
		if
			not c
			or c.left
			or now < c.start + self.route.ready
			or now >= c.start + self.route.ready + self.route.patience
		then
			return
		end
		if not c.hasItem then
			return "Нужен товар · " .. self.config.shelves[c.shelf]
		end
		c.left = now
		s.served += 1
		s.score += 12
		return "Покупка оплачена   +12"
	elseif kind == "box" and not worker.box then
		worker.box = true
		return "Коробка получена · выберите неполную полку"
	elseif kind == "stock" and s.stock[index] and s.stock[index] < 2 then
		if not worker.box then
			return "Возьмите коробку на складе"
		end
		worker.box = false
		s.stock[index] = 2
		s.restocked += 1
		s.score += 4
		return "Полка заполнена   +4"
	elseif kind == "job" and s.job and index == s.job then
		s.job = nil
		self.nextJob = now + math.random(9, 18)
		s.jobs += 1
		s.score += 8
		return "Поручение выполнено   +8"
	elseif kind == "report" and self.config.events[index] and now >= (worker.radio or 0) then
		-- Two radios may arrive together before clients receive the solved state.
		if not s.event and self.reportedAt and now - self.reportedAt < 1 then
			return
		end
		worker.radio = now + 8
		if s.event == index and now < s.eventAt + 26 then
			s.event = nil
			self.reportedAt = now
			s.found += 1
			s.score += 15
			return "Подтверждено · " .. self.config.events[index] .. "   +15"
		end
		s.falseCalls += 1
		s.score -= 6
		return "Ложная тревога   −6"
	end
	return nil
end

return Shift
