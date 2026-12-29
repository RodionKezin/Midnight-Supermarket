local Store = require(if script then game.ReplicatedStorage.Shared.Store else "../shared/Store")
local Focus = require(if script then game.ReplicatedStorage.Shared.Focus else "../shared/Focus")
local Director = require(if script then script.Parent.Director else "./Director")
local Customers = require(if script then script.Parent.Customers else "./Customers")
local Session = {}
Session.__index = Session

function Session.new(seed, now)
	local self = setmetatable({
		staff = {},
		director = Director.new(seed),
		serial = 0,
		order = 0,
		revision = 0,
		out = {},
		s = {
			start = now,
			finish = now + Store.duration,
			closingAt = now + Store.duration - Store.closing,
			seed = seed,
			phase = "intro",
			team = 0,
			customers = {},
			stock = { 3, 3, 3, 3, 3, 3 },
			receipts = { false, false },
			served = 0,
			helped = 0,
			lost = 0,
			work = 0,
			clues = {},
			votes = {},
		},
	}, Session)
	return self
end

function Session:dirty()
	self.revision += 1
end

function Session:say(to, text, tone, by)
	table.insert(self.out, { to = to, text = text, tone = tone, by = by })
end

function Session:join(uid)
	local s = self.s
	if self.staff[uid] or s.team >= Store.maxStaff or s.phase == "result" then
		return false
	end
	local used = {}
	for _, other in self.staff do
		used[other.slot] = true
	end
	local slot = 1
	while used[slot] do
		slot += 1
	end
	self.staff[uid] = { id = uid, slot = slot }
	s.team += 1
	self:dirty()
	return true
end

function Session:leave(uid)
	local w = self.staff[uid]
	if not w then
		return
	end
	Customers.release(self, w)
	self.staff[uid] = nil
	self.s.team -= 1
	self:dirty()
end

function Session:open(now)
	self.s.phase = "work"
	self.director:open(now)
	self:say(
		nil,
		"Первая касса слева из зала. Илай заезжает перед рейсом.",
		"radio",
		"МЭЙ  /  УПРАВЛЯЮЩАЯ"
	)
	self:dirty()
end

function Session:onSale(c, now)
	if not self.s.carbon then
		self.s.carbon = true
		self:say(
			nil,
			"Из принтера первой кассы вылезла ещё одна полоска.",
			"paper"
		)
	end
end

function Session:tick(now, positions)
	local s = self.s
	if s.phase == "result" then
		return
	end
	if now >= s.finish then
		s.phase = "result"
		self:dirty()
		return
	end
	if s.phase == "intro" then
		if now >= s.start + 45 then
			self:open(now)
		end
		return
	end
	for id, w in self.staff do
		if w.till and positions then
			local c = Customers.find(s, w.till)
			if not c or not Focus.inRange(positions[id], Store.sites["till" .. c.lane]) then
				Customers.release(self, w)
			end
		end
	end
	local busy = Customers.tick(self, now)
	local key = self.director:service(s, now, busy)
	if key then
		Customers.spawn(self, key, now)
	end
end

function Session:act(uid, verb, id, arg, now, head, clear)
	local w, s = self.staff[uid], self.s
	if not w or not head or s.phase == "result" or now >= s.finish then
		return false
	end
	if verb == "cancel" then
		Customers.release(self, w)
		return true
	end
	local p = Focus.point(s, id, now)
	if not Focus.inRange(head, p) or not clear(head, p) then
		return false, "Подойдите ближе."
	end
	if not Focus.label(s, w, id, p) then
		return false, "Сейчас недоступно."
	end
	if p.lane then
		return Customers.checkout(self, w, p.lane, verb, arg, now)
	end
	if verb ~= "use" or w.till then
		return false
	end
	if p.customer then
		return Customers.talk(self, w, p.customer, now)
	end
	if id == "punch" then
		if s.phase == "intro" then
			self:open(now)
		else
			self:say(
				uid,
				"23:47  /  На месте: "
					.. s.team
					.. ". Под вашей строкой уже стоит «Рут  •  00:17».",
				"paper"
			)
		end
	elseif id == "stock" then
		w.carry = "box"
		self:say(uid, "Коробка в руках. Выберите неполный отдел.", "box")
	elseif p.dept then
		w.carry = nil
		s.stock[p.dept] = 3
		s.work += 1
		self:say(nil, p.label .. " · товар на месте.", "box")
	elseif id == "stub" then
		s.clues.stub = true
		self:say(
			nil,
			"На обороте чека: «БИРЧ-ФОЛС  ·  00:17  ·  один взрослый». Автобус здесь больше не ходит.",
			"paper"
		)
	else
		return false
	end
	self:dirty()
	return true
end
return Session
