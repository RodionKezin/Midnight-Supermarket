local Story = require(if script then game.ReplicatedStorage.Shared.Story else "../shared/Story")
local Store = require(if script then game.ReplicatedStorage.Shared.Store else "../shared/Store")
local Work = require(if script then script.Parent.Work else "./Work")
local Mystery = {}
local function eventText(key, text)
	local msg = Story.events[key]
	return (msg and msg.title or "") .. "  /  " .. text
end

function Mystery.event(r, key, now)
	local s = r.s
	assert(not s.incident and not r.seen[key])
	local level = Story.events[key].level
	r.seen[key] = true
	s.incident =
		{ key = key, at = now, expires = now + (if level == 3 then 69 else 41) + math.max(0, 3 - s.team) * 2 }
	if key == "open" then
		s.back = true
	end
	if key == "tape" then
		s.trace = true
		r:say(
			nil,
			"На канале 04 кто-то ждёт. Не трогайте кнопку записи.",
			"radio",
			"МЭЙ"
		)
	end
	r:dirty()
end

local function mark(r, now)
	local e = r.s.incident
	if e.examined then
		return
	end
	e.examined = true
	e.expires = math.max(e.expires, now + 28)
	r:say(
		nil,
		eventText(e.key, "Что передать Мэй? Откройте рацию."),
		"radio",
		nil,
		{ incident = e.key }
	)
	r:dirty()
end

local function resolve(r, now)
	local s, e = r.s, r.s.incident
	if e.key == "open" then
		s.back = false
	end
	s.incident = nil
	r.director.quiet = now + math.max(18, 35 - 3 * s.team) + r.director:draw(9)
	r:dirty()
end

function Mystery.update(r, now, busy)
	local s, e = r.s, r.s.incident
	if not e then
		return
	end
	if now >= e.expires then
		s.missed += 1
		resolve(r, now)
	elseif not e.hinted and not e.examined and now >= e.at + 14 and busy < s.team then
		e.hinted = true
		r:say(nil, Story.events[e.key].hint, "radio", "ЭФИР  /  17", { incident = e.key, unread = true })
	end
end

function Mystery.failure(r, now)
	local indices = { { 1, 2, 3 }, { 2, 1, 3 }, { 3, 1, 2 }, { 1, 3, 2 } }
	r.s.power = { at = now, order = r.director:choose(indices), step = 1 }
	r:say(
		nil,
		"Резервное питание. Откройте щит POWER за складом и верните три линии.",
		"radio",
		"МЭЙ"
	)
	r:dirty()
end

function Mystery.restore(r, now, manual)
	r.s.power = nil
	r.s.fixed = manual
	if manual then
		r.s.work += 1
	end
	r.director.quiet = now + 18
	r.director.nextGuest = math.max(r.director.nextGuest, now + 9)
	r:say(
		nil,
		if manual
			then "Свет вернулся. Видеомагнитофон сам начал перемотку."
			else "Таймер вернул питание. На мониторе застыла дата 1989.",
		"power"
	)
	r:dirty()
end

local function document(r, w, id)
	if not r.s.clues[id] then
		r.s.clues[id] = true
		r:dirty()
	end
	r:panel(w, "note", id)
	return true
end

local function feed(r, w, verb, arg, now)
	if verb == "use" then
		w.feed = 1
		w.since = now
	elseif verb == "watch" and w.feed then
		local index = tonumber(arg)
		if not index or not Store.cameras[index] then
			return false
		end
		w.feed = index
		w.since = now
	elseif verb == "record" and w.feed then
		local s = r.s
		if now < w.since + 0.75 then
			return false, "Дайте картинке стабилизироваться."
		end
		if s.power then
			return false, "Нет сигнала. Проверьте щит POWER."
		end
		if w.feed == 4 and s.erased then
			return false, "Мэй размагнитила эту кассету."
		end
		if w.feed ~= 4 or not s.trace then
			return false,
				if s.trace
					then "На этой ленте только наша смена."
					else "Стандартная запись. Метка 23:47."
		end
		if s.incident and s.incident.key == "tape" then
			mark(r, now)
		end
		w.feed, w.since = nil, nil
		if not s.clues.footage then
			r:say(
				nil,
				"Фрагмент с приёмки сохранён в журнале.",
				"tape",
				"CCTV  /  04"
			)
		end
		document(r, w, "footage")
	else
		return false
	end
	r:dirty(w)
	return true
end

function Mystery.physical(r, w, verb, id, arg, now)
	local s, e = r.s, r.s.incident
	if id == "cctv" then
		return feed(r, w, verb, arg, now)
	end
	if id == "breaker" and s.power then
		if verb == "use" then
			r:panel(w, "breaker")
			return true
		end
		if verb ~= "switch" then
			return false
		end
		local power = s.power
		if tonumber(arg) ~= power.order[power.step] then
			return false, "Сначала линия " .. Story.circuits[power.order[power.step]]
		end
		power.step += 1
		if power.step == 4 then
			Mystery.restore(r, now, true)
		end
		r:dirty()
		return true
	end
	if verb ~= "use" then
		return false
	end
	if
		e
		and now < e.expires
		and (Story.events[e.key].target == id or (id == "outer" and e.key == "open"))
		and not e.examined
	then
		mark(r, now)
		r:panel(w, "note", "event:" .. e.key)
		return true
	end
	if id == "back" or id == "outer" then
		s.back = not s.back
		r:say(
			w.id,
			if s.back
				then "Дверь приёмки разблокирована."
				else "Закрываем дверь.",
			"door"
		)
	elseif id == "beacon" and (s.trace or s.phase == "closing") then
		if s.power then
			return false, "Сначала восстановите питание."
		end
		if s.beacon then
			return false
		end
		s.beacon = true
		r:say(
			nil,
			"Номер 17 горит. Если автобус ещё ходит, он увидит нас.",
			"power"
		)
	elseif Story.documents[id] and (id ~= "stub" or s.carbon) then
		return document(r, w, id)
	elseif id == "punch" then
		return document(r, w, "board")
	else
		return false
	end
	r:dirty()
	return true
end

function Mystery.radio(r, w, verb, id, arg, now)
	local s, e = r.s, r.s.incident
	if verb == "ping" and Story.chatter[id] then
		if now < (w.radioAt or 0) then
			return false,
				"Канал занят. Повторите через несколько секунд."
		end
		w.radioAt = now + 7
		r:say(nil, Story.chatter[id], "radio", "СОТРУДНИК 0" .. w.slot)
		return true
	elseif verb == "evidence" and e and id == e.key and now < e.expires and e.examined then
		if arg == "send" then
			s.reported += 1
			-- Recalling a face can help a passenger. A newspaper needs physical proof.
			if e.key == "tape" then
				s.erased = true
			end
			r:say(
				nil,
				"Принято. Удаляю оригинал. Никому не показывайте копии.",
				"radio",
				"МЭЙ"
			)
		elseif arg == "keep" then
			s.saved += 1
			r:say(
				nil,
				"Запись спрятана среди плёнок с инвентаризацией.",
				"tape"
			)
		else
			return false
		end
		table.insert(s.journal, { key = e.key, action = arg })
		resolve(r, now)
		return true
	elseif verb == "vote" and s.phase == "closing" and Story.allowed(s, id) and now < s.finish - 14 then
		if w.vote == id then
			return false
		end
		if w.vote then
			s.votes[w.vote] -= 1
		end
		w.vote = id
		s.votes[id] += 1
		r:dirty()
		return true
	end
	return false
end

function Mystery.close(r, now)
	local s = r.s
	s.phase = "closing"
	if s.power then
		Mystery.restore(r, now, false)
	end
	if s.incident then
		s.missed += 1
		resolve(r, now)
	end
	s.trace = true
	r:say(
		nil,
		"Рейс просит остановку. Лампа у входа. Не включайте её. Закройте отчёт по рации.",
		"radio",
		"МЭЙ  /  00:13"
	)
	r:dirty()
end

function Mystery.finish(r, now)
	local s = r.s
	local best = 0
	local choice = "loop"
	for _, key in { "ride", "copy", "seal" } do
		local n = s.votes[key]
		if n > best then
			choice, best = key, n
		elseif n == best then
			choice = "loop"
		end
	end
	s.outcome = choice
	s.phase = "departure"
	s.lastScene = now
	s.finish = math.min(now + 14, s.finish)
	s.customers = {}
	for _, w in r.staff do
		Work.drop(r, w)
		w.till, w.feed, w.since = nil, nil, nil
	end
	s.back = false
	table.clear(r.out)
	r:dirty()
end
return Mystery
