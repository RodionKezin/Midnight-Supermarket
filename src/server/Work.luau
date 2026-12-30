local Store = require(if script then game.ReplicatedStorage.Shared.Store else "../shared/Store")
local A = require(if script then game.ReplicatedStorage.Shared.Assignments else "../shared/Assignments")
local Work = {}

function Work.assign(r, key)
	local s = r.s
	assert(A.notes[key] and not A.isOpen(s, key))
	table.insert(s.jobs, key)
	if key == "frost" then
		s.temp = r.director:choose({ 34, 36, 41, 43 })
	end
	if key == "truck" then
		s.bill = r.director:choose({ "017", "107", "071" })
	end
	r:say(nil, A.notes[key], "radio", "МЭЙ  /  ПОРУЧЕНИЕ", { job = key })
	r:dirty()
end

function Work.drop(r, w)
	if not w.carry then
		return false
	end
	if w.carry == "box" then
		r.s.reserved[w.dept] = false
	else
		r.s[w.carry] = nil
	end
	w.carry, w.dept = nil, nil
	r:dirty()
	return true
end

local function finish(r, w, key, now, text)
	local i = table.find(r.s.jobs, key)
	if not i then
		return false
	end
	table.remove(r.s.jobs, i)
	if key ~= "frost" then
		Work.drop(r, w)
	end
	r.s.work += 1
	r.director.nextDuty = math.max(r.director.nextDuty, now + 14)
	r:say(nil, text, "done", "ГОТОВО  /  " .. w.slot)
	r:dirty()
	return true
end

local function take(r, w, item)
	if w.carry or r.s[item] then
		return false
	end
	r.s[item] = w.id
	w.carry = item
	r:say(w.id, A.carry(w), if item == "cart" then "wheels" else "box")
	r:dirty()
	return true
end

function Work.act(r, w, verb, id, arg, p, now)
	local s = r.s
	if not A.label(s, w, id, p) then
		return false
	end
	if id == "stock" then
		if w.carry == "freight" and verb == "use" then
			return finish(
				r,
				w,
				"truck",
				now,
				"Партия "
					.. s.bill
					.. " принята. Квитанцию оставили у ворот."
			)
		end
		if verb == "use" then
			r:panel(w, "stock")
			return true
		elseif verb == "take" and not w.carry then
			local i = tonumber(arg)
			if not i or i % 1 ~= 0 or not Store.departments[i] or s.stock[i] >= 3 or s.reserved[i] then
				return false, "Уже пополнено или разобрано."
			end
			w.dept, w.carry = i, "box"
			s.reserved[i] = w.id
			r:say(w.id, A.carry(w), "box")
		else
			return false
		end
	elseif id == "chiller" then
		if verb == "use" then
			r:panel(w, "chiller")
			return true
		end
		if verb ~= "adjust" or (arg ~= "up" and arg ~= "down") then
			return false
		end
		s.temp = math.clamp(s.temp + (if arg == "up" then 1 else -1), 32, 45)
		if s.temp == 38 then
			return finish(r, w, "frost", now, "Термостат держит 38 °F.")
		end
	elseif id == "dock" then
		if verb == "use" then
			r:panel(w, "dock")
			return true
		end
		if verb ~= "manifest" then
			return false
		end
		if arg ~= s.bill then
			return false, "Другой номер. Сверьтесь с накладной."
		end
		return take(r, w, "freight")
	elseif verb ~= "use" then
		return false
	elseif id == "mop" then
		return take(r, w, "mop")
	elseif id == "spill" then
		return finish(
			r,
			w,
			"clean",
			now,
			"Пол сухой. Следы обрывались у стекла."
		)
	elseif id == "cart" then
		return take(r, w, "cart")
	elseif id == "bay" then
		return finish(
			r,
			w,
			"collect",
			now,
			"Тележка в стойке. Внутри осталась варежка."
		)
	elseif p.dept and w.dept == p.dept and s.reserved[p.dept] == w.id then
		if s.stock[p.dept] >= 3 then
			return false
		end
		s.stock[p.dept] = 3
		Work.drop(r, w)
		s.work += 1
		r:say(nil, p.label .. " · полка заполнена.", "box")
	else
		return false
	end
	r:dirty()
	return true
end
return Work
