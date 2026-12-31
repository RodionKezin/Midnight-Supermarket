-- One-time finds shared by both hubs. Only server-observed positions enter this routine.
local Z = game:GetService("ReplicatedStorage").Z
local Atlas = require(Z.Config.Atlas)
local Ledger = require(script.Parent.Ledger)
local Trails = {}

local function mark(u, id, name)
	local key = "rune_" .. id
	if u.p.stats[key] then
		return
	end
	local ok = Ledger.once(u.p, "rune/" .. id, function(p)
		local bond = p.beasts[p.beast]
		if not bond or p.stats[key] then
			return false
		end
		p.stats[key] = 1
		p.stats.runes = (p.stats.runes or 0) + 1
		p.reputation[u.region] = (p.reputation[u.region] or 0) + 12
		bond.trust += 1
		Ledger.credit(p, { xp = 35, crystals = 1, parts = 2 })
		return true
	end)
	if ok then
		return ("Руна %d/4 • %s   +1 доверие, +1 кристалл"):format(u.p.stats.runes, name),
			true
	end
	return nil
end

function Trails.sample(u, pos, now)
	if (u.state ~= "Story" and u.state ~= "Online") or u.p.beast == "" then
		return
	end
	local localPos = pos - Atlas.regions[u.region].center
	for _, item in Atlas.runes do
		if item.region == u.region and (item.point - localPos).Magnitude <= 5.7 then
			return mark(u, item.id, item.name)
		end
	end
	if u.region ~= "Capital" or u.p.stats.rune_Comet then
		return
	end
	local last = u.ring or 0
	if last > 0 and now - u.first > 7 then
		u.ring = 0
		return "Время вышло. Начни с первого кольца у Академии."
	end
	if (localPos - Atlas.gates[last + 1]).Magnitude <= 5.25 then
		if last == 0 then
			u.first = now
			u.ring = 1
			return "Комета • пройди пять колец за 7 секунд!"
		end
		if now - u.first < last * 0.26 then
			return
		end
		u.ring += 1
		if u.ring == #Atlas.gates then
			u.ring = 0
			return mark(u, "Comet", "Комета")
		end
	end
	return nil
end
return Trails
