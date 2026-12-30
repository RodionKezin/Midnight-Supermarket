local Store = require(if script then game.ReplicatedStorage.Shared.Store else "../shared/Store")
local Visitors = require(if script then game.ReplicatedStorage.Shared.Visitors else "../shared/Visitors")
local Paths = require(if script then game.ReplicatedStorage.Shared.Paths else "../shared/Paths")
local Customers = {}

function Customers.find(s, id)
	for _, c in s.customers do
		if c.id == id then
			return c
		end
	end
	return nil
end

function Customers.at(s, lane)
	for _, c in s.customers do
		if c.lane == lane and c.mode == "till" then
			return c
		end
	end
	return nil
end

local function shelfStop(s, dept)
	local taken = {}
	for _, other in s.customers do
		if other.dept == dept and not other.lane and other.mode ~= "exit" then
			taken[other.shelfZ] = true
		end
	end
	for _, z in Paths.shelfStops do
		if not taken[z] then
			return z
		end
	end
	error("Customer cap exceeds the number of shelf stops")
end

function Customers.spawn(round, key, now)
	local s, d = round.s, round.director
	round.serial += 1
	local profile = Visitors[key]
	local dept = if round.serial == 1 then 1 else d:choose(profile.shops)
	-- If Ruth's usual shelf has sold out, she'll take the other way round.
	if key == "ruth" and s.stock[dept] == 0 then
		for _, i in profile.shops do
			if s.stock[i] > 0 then
				dept = i
				break
			end
		end
	end
	local basket = {}
	local goods = Store.departments[dept].goods
	local start = d:draw(#goods)
	local size = if key == "rush" then 1 elseif key == "chat" then 3 else d:draw(2) + 1
	for i = 1, size do
		table.insert(basket, goods[(start + i - 2) % #goods + 1])
	end
	if round.serial == 1 then
		basket = { "brew", "oats" }
	end
	local c = {
		id = "person" .. round.serial,
		number = round.serial,
		key = key,
		dept = dept,
		shelfZ = shelfStop(s, dept),
		greeting = d:choose(profile.greetings),
		speed = profile.speed,
		items = basket,
		scanned = 0,
		total = 0,
		tender = profile.pay,
	}
	round.visits = round.visits or {}
	local visits = (round.visits[key] or 0) + 1
	round.visits[key] = visits
	if profile.returning and visits > 1 then
		c.greeting = profile.returning
	end
	Paths.travel(c, "enter", Paths.enter(), now)
	table.insert(s.customers, c)
	round:dirty()
	return c
end

local function waiting(s, lane, number)
	local count = 0
	for _, other in s.customers do
		if other.lane == lane and other.order < number and other.mode ~= "exit" then
			count += 1
		end
	end
	return count
end

local function toLine(round, c, now)
	local s = round.s
	local left, right = waiting(s, 1, math.huge), waiting(s, 2, math.huge)
	local lane = if left == right
		then (if c.dept == 3 or c.dept >= 5 then 2 else 1)
		elseif left < right then 1
		else 2
	round.order += 1
	c.order, c.lane = round.order, lane
	c.slot = waiting(s, lane, c.order) + 1
	Paths.travel(c, "line", Paths.line(c.dept, c.shelfZ, lane, c.slot), now)
end

function Customers.release(round, w)
	if w and w.till then
		local c = Customers.find(round.s, w.till)
		if c and c.owner == w.id then
			c.owner = nil
		end
		w.till = nil
		round:dirty()
	end
end

local function leave(round, c, now, paid)
	local s = round.s
	if c.owner then
		Customers.release(round, round.staff[c.owner])
	end
	if not paid then
		s.lost += 1
		round:say(nil, Visitors[c.key].name .. " · покупка отменена.", "bell")
	end
	Paths.travel(c, "exit", Paths.leave(c.lane), now)
end

local function choose(round, c, now)
	local s = round.s
	if s.stock[c.dept] > 0 then
		s.stock[c.dept] -= 1
		toLine(round, c, now)
	else
		Paths.stop(c, "empty", now, 38, 0, 1)
		round:say(
			nil,
			Store.departments[c.dept].name .. " · покупатель ждёт товар.",
			"radio"
		)
	end
end

local function step(round, c, now)
	local s = round.s
	local profile = Visitors[c.key]
	if c.mode == "enter" then
		Paths.travel(c, "seek", Paths.shop(c.dept, c.shelfZ), now)
	elseif c.mode == "seek" then
		local d = Store.departments[c.dept]
		Paths.stop(c, "choose", now, if c.key == "rush" then 1.2 else 3.5, math.sign(d.shelf - d.stop), 0)
	elseif c.mode == "choose" then
		if c.key == "forget" then
			Paths.stop(c, "ask", now, 26, 0, 1)
			round:say(
				nil,
				"Эд потерял список · " .. Store.departments[c.dept].name .. ".",
				"bell"
			)
		else
			choose(round, c, now)
		end
	elseif c.mode == "ask" then
		c.items = { c.items[1] }
		choose(round, c, now)
	elseif c.mode == "empty" then
		if s.stock[c.dept] > 0 then
			choose(round, c, now)
		else
			s.lost += 1
			Paths.travel(c, "exit", Paths.emptyExit(c.dept, c.shelfZ), now)
			round:say(nil, profile.name .. " · полка опустела.", "bell")
		end
	elseif c.mode == "line" or c.mode == "queue" then
		local slot = waiting(s, c.lane, c.order) + 1
		if slot ~= c.slot then
			c.slot = slot
			Paths.travel(c, "line", Paths.advance(c, c.lane, slot), now)
		elseif slot > 1 then
			Paths.stop(c, "queue", now, 1, 0, 1)
		else
			Paths.stop(c, "unload", now, 1.6, 0, 1)
		end
	elseif c.mode == "unload" then
		Paths.stop(c, "till", now, profile.waits, 0, 1)
		round:say(
			nil,
			"Касса 0" .. c.lane .. "  /  " .. profile.name .. " ждёт.",
			"bell",
			nil,
			{ customer = c.id }
		)
	elseif c.mode == "till" then
		leave(round, c, now, false)
	elseif c.mode == "thanks" then
		leave(round, c, now, true)
	elseif c.mode == "exit" then
		return true
	end
	return false
end

function Customers.tick(round, now)
	local s = round.s
	local busy = 0
	for i = #s.customers, 1, -1 do
		local c = s.customers[i]
		-- A stationary queue position only changes when someone ahead leaves.
		if c.mode == "queue" and waiting(s, c.lane, c.order) + 1 == c.slot then
			continue
		end
		if now >= c.due or c.mode == "queue" or (c.mode == "empty" and s.stock[c.dept] > 0) then
			if step(round, c, now) then
				table.remove(s.customers, i)
			end
			round:dirty()
		end
		if c.mode == "till" or c.mode == "unload" then
			busy += 1
		end
	end
	return busy
end

function Customers.talk(round, w, c, now)
	local profile = Visitors[c.key]
	local words = if round.s.incident then profile.reaction else profile.aside
	if c.mode == "ask" then
		words =
			"Вот он, под корзиной! Я ещё и батарейки забыл. Спасибо."
		if not table.find(c.items, "cells") then
			table.insert(c.items, "cells")
		end
		round.s.helped += 1
		if not round.s.clues.list then
			round.s.clues.list = true
			round:say(
				nil,
				"Эд оставил список. На обороте чужая подпись. Загляните в журнал.",
				"paper"
			)
		end
		c.greeting = "Список в кармане. Да, я проверил. Трижды."
		choose(round, c, now)
		round:dirty()
	end
	round:say(w.id, words, "talk", profile.name)
	return true
end

function Customers.checkout(round, w, lane, verb, arg, now)
	local s = round.s
	local c = Customers.at(s, lane)
	if not c or now >= c.due then
		return false, "Касса свободна."
	end
	if c.owner and c.owner ~= w.id then
		return false, "Кассир уже здесь."
	end
	local visitor = Visitors[c.key]
	if verb == "use" and not w.till then
		if w.carry then
			return false,
				"Освободите руки · вернуть груз можно по рации."
		end
		c.owner, w.till = w.id, c.id
		round:say(w.id, c.greeting, "talk", visitor.name)
	elseif c.owner == w.id and c.id == w.till then
		if arg ~= c.id then
			return false
		end
		if verb == "scan" and c.scanned < #c.items then
			c.scanned += 1
			c.total += Store.products[c.items[c.scanned]][3]
		elseif verb == c.tender and c.scanned == #c.items then
			Customers.release(round, w)
			s.served += 1
			s.receipts[lane] = {
				at = now,
				number = c.number,
				items = c.items,
				total = c.total,
				cashier = w.id,
				guest = c.key,
			}
			Paths.stop(c, "thanks", now, 3, 0, 1)
			round:say(w.id, visitor.reply, "talk", visitor.name)
			round:onSale(c, now)
		elseif verb == "card" or verb == "cash" then
			return false,
				if c.scanned < #c.items
					then "Остались покупки."
					elseif c.tender == "card" then "В руке карта."
					else "Платит наличными."
		else
			return false
		end
	else
		return false
	end
	round:dirty()
	return true
end
return Customers
