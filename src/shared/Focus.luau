-- Client hints and server permission checks share geometry. The server always
-- resolves a target from its own clock and an observed head position.
local Store = require(if script then script.Parent.Store else "./Store")
local Paths = require(if script then script.Parent.Paths else "./Paths")
local Visitors = require(if script then script.Parent.Visitors else "./Visitors")
local Story = require(if script then script.Parent.Story else "./Story")
local Assignments = require(if script then script.Parent.Assignments else "./Assignments")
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
	if s.phase == "result" or s.phase == "departure" then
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
	local e = s.incident
	if
		e
		and not e.examined
		and (Story.events[e.key].target == id or (id == "outer" and e.key == "open"))
		and id ~= "cctv"
	then
		return "Осмотреть · " .. p.label
	end
	if id == "back" or id == "outer" then
		return if s.back then "Закрыть приёмку" else "Открыть приёмку"
	end
	if id == "beacon" and not s.beacon and (s.trace or s.phase == "closing") then
		return "Зажечь номер 17"
	end
	if id == "cctv" or (id == "breaker" and s.power) then
		return p.label
	end
	if id == "stub" then
		return if s.carbon then p.label else nil
	end
	if Story.documents[id] then
		return p.label
	end
	return Assignments.label(s, w, id, p)
end
return Focus
