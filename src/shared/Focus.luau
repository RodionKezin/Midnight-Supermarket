-- Client hints and server permission checks share geometry. The server always
-- resolves a target from its own clock and an observed head position.
local Store = require(if script then script.Parent.Store else "./Store")
local Paths = require(if script then script.Parent.Paths else "./Paths")
local Visitors = require(if script then script.Parent.Visitors else "./Visitors")
local Focus = {}

function Focus.point(s, id, now)
	if Store.sites[id] then
		return Store.sites[id]
	end
	for _, c in s.customers do
		if id == c.id and c.mode ~= "exit" and c.mode ~= "thanks" and c.mode ~= "till" then
			local x, z = Paths.sample(c, now)
			local v = Visitors[c.key]
			return {
				x = x,
				y = 4.3 * v.height,
				z = z,
				reach = 6,
				customer = c,
				label = if c.mode == "ask"
					then "Помочь найти список"
					else "Поговорить · " .. v.name,
			}
		end
	end
	return nil
end

function Focus.inRange(head, p)
	if not head or not p then
		return false
	end
	local dx, dy, dz = head.X - p.x, head.Y - p.y, head.Z - p.z
	local r = p.reach or Store.reach
	if p.lane and dz < 0 then
		return false
	end
	return dx * dx + dy * dy + dz * dz <= r * r
end

function Focus.label(s, w, id, p)
	if not p then
		return
	end
	if s.phase == "intro" then
		return if id == "punch" then p.label else nil
	end
	if s.phase == "result" then
		return
	end
	if id == "punch" then
		return "Проверить табель"
	end
	if p.customer then
		return p.label
	end
	if p.lane then
		for _, c in s.customers do
			if c.lane == p.lane and c.mode == "till" then
				return if c.owner and c.owner ~= w.id then nil else "Обслужить · " .. p.label
			end
		end
		return
	end
	if id == "stub" and s.carbon and not s.clues.stub then
		return p.label
	end
	if p.dept and w.carry == "box" and s.stock[p.dept] < 3 then
		return "Выложить · " .. p.label
	end
	if id == "stock" and not w.carry then
		return p.label
	end
	return nil
end

return Focus
