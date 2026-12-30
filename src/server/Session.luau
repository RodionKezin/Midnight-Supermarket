local Store = require(if script then game.ReplicatedStorage.Shared.Store else "../shared/Store")
local Focus = require(if script then game.ReplicatedStorage.Shared.Focus else "../shared/Focus")
local Director = require(if script then script.Parent.Director else "./Director")
local Customers = require(if script then script.Parent.Customers else "./Customers")
local Work = require(if script then script.Parent.Work else "./Work")
local Mystery = require(if script then script.Parent.Mystery else "./Mystery")
local Session = {}
Session.__index = Session

function Session.new(seed, now)
	local self = setmetatable({
		staff = {},
		director = Director.new(seed),
		serial = 0,
		order = 0,
		seen = {},
		revision = 0,
		pending = {},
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
			votes = { ride = 0, copy = 0, seal = 0 },
			jobs = {},
			reserved = { false, false, false, false, false, false },
			journal = {},
			saved = 0,
			reported = 0,
			missed = 0,
			temp = 38,
		},
	}, Session)
	self.s.weather = self.director:draw(3)
	return self
end

-- A camera change has one recipient. A sale or world change is shared.
function Session:dirty(only)
	if only then
		self.pending[only.id] = true
		return
	end
	self.revision += 1
end

function Session:say(to, text, tone, by, context)
	table.insert(self.out, { to = to, text = text, tone = tone, by = by, context = context })
end

function Session:join(uid)
	local s = self.s
	if self.staff[uid] or s.team >= Store.maxStaff or s.phase == "result" or s.phase == "departure" then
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
	Work.drop(self, w)
	if w.vote then
		self.s.votes[w.vote] -= 1
	end
	self.staff[uid] = nil
	self.s.team -= 1
	self:dirty()
end

function Session:panel(w, mode, key)
	table.insert(self.out, { to = w.id, panel = mode, key = key })
end

function Session:open(now)
	self.s.phase = "work"
	self.director:open(now)
	self:say(
		nil,
		"Из комнаты направо к SALES FLOOR. Илай скоро будет у первой кассы.",
		"radio",
		"МЭЙ  /  УПРАВЛЯЮЩАЯ"
	)
	self:dirty()
end

function Session:onSale(c, now)
	self.director.lastSale = now
	if c.key == "ruth" then
		self.s.clues.ruth = true
		self:say(
			nil,
			"На чеке подпись Рут. Номер 17 справа от входа. Оставьте ей свет.",
			"paper"
		)
	end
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
		if not s.outcome then
			Mystery.finish(self, now)
		end
		s.phase = "result"
		self:dirty()
		return
	end
	if s.phase == "departure" then
		return
	end
	if s.phase == "intro" then
		if now >= s.start + 45 then
			self:open(now)
		end
		return
	end
	for id, w in self.staff do
		if positions and not positions[id] then
			Work.drop(self, w)
		end
		if positions and w.feed and not Focus.inRange(positions[id], Store.sites.cctv) then
			w.feed, w.since = nil, nil
			self:dirty(w)
		end
		if w.till and positions then
			local c = Customers.find(s, w.till)
			if not c or not Focus.inRange(positions[id], Store.sites["till" .. c.lane]) then
				Customers.release(self, w)
			end
		end
	end
	local busy = Customers.tick(self, now)
	local key = self.director:advance(self, now, positions or {}, busy)
	if key then
		Customers.spawn(self, key, now)
	end
end

function Session:act(uid, verb, id, arg, now, head, clear)
	local w, s = self.staff[uid], self.s
	if not w or not head or s.phase == "result" or s.phase == "departure" or now >= s.finish then
		return false
	end
	if verb == "cancel" then
		Customers.release(self, w)
		if w.feed then
			w.feed, w.since = nil, nil
			self:dirty(w)
		end
		return true
	end
	if w.till and (verb ~= "scan" and verb ~= "cash" and verb ~= "card") then
		return false
	end
	if w.feed and (verb ~= "watch" and verb ~= "record") then
		return false
	end
	if s.phase ~= "intro" then
		if verb == "drop" then
			if Work.drop(self, w) then
				self:say(uid, "Предмет возвращён.", "box")
				return true
			end
			return false
		end
		if verb == "ping" or verb == "evidence" or verb == "vote" then
			return Mystery.radio(self, w, verb, id, arg, now)
		end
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
	if p.customer and verb == "use" then
		return Customers.talk(self, w, p.customer, now)
	end
	if s.phase == "intro" then
		if id ~= "punch" or verb ~= "use" then
			return false
		end
		self:open(now)
		return true
	end
	if Store.sites[id] then
		local done, why = Mystery.physical(self, w, verb, id, arg, now)
		if done or why then
			return done, why
		end
		return Work.act(self, w, verb, id, arg, p, now)
	end
	return false
end
return Session
