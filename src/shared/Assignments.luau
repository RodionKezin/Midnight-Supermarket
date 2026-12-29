local Store = require(if script then script.Parent.Store else "./Store")
local Assignments = {}
Assignments.notes = {
	clean = "Следы у входа · швабра в SUPPLY",
	collect = "Тележка на парковке · к стойке CARTS",
	frost = "Выставить 38 °F · холодильники",
	truck = "Накладная · снаружи за STOCK",
}
function Assignments.isOpen(s, key)
	return table.find(s.jobs, key) ~= nil
end
function Assignments.carry(w)
	if w.carry == "mop" then
		return "Швабра → мокрые следы у входа"
	end
	if w.carry == "cart" then
		return "Тележка → CARTS под навесом"
	end
	if w.carry == "freight" then
		return "Поставка → палета в STOCK"
	end
	if w.carry == "box" then
		return "Коробка → " .. Store.departments[w.dept].name
	end
	return nil
end
function Assignments.label(s, w, id, p)
	if id == "stock" then
		if w.carry == "freight" then
			return "Принять поставку"
		end
		if not w.carry then
			return "Выбрать коробку"
		end
	elseif p.dept and w.carry == "box" and w.dept == p.dept then
		return "Выложить · " .. p.label
	elseif id == "cart" and Assignments.isOpen(s, "collect") and not s.cart and not w.carry then
		return p.label
	elseif id == "bay" and w.carry == "cart" then
		return p.label
	elseif id == "mop" and Assignments.isOpen(s, "clean") and not s.mop and not w.carry then
		return p.label
	elseif id == "spill" and w.carry == "mop" then
		return p.label
	elseif id == "chiller" and Assignments.isOpen(s, "frost") then
		return p.label
	elseif id == "dock" and Assignments.isOpen(s, "truck") and not s.freight and not w.carry then
		return p.label
	end
	return nil
end
return Assignments
