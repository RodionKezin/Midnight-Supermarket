local Z = script.Parent.Parent
local Bestiary = require(Z.Config.Bestiary)
local Courses = require(Z.Config.Courses)
local Rules = require(Z.Config.Rules)
local D = {}
D.talents = {
	{ "drift", "Скольжение", "+6,5% заряда в заносе" },
	{ "launch", "Рывок", "+3,5% к разгону" },
	{ "energy", "Батарея", "+5 энергии и +5,5% к зарядке" },
	{ "tech", "Точность", "+3% к повороту руля" },
	{ "focus", "Фокус", "Форма на 1 с дольше, цена −2", "energy" },
	{
		"relay",
		"Эстафета",
		"Приём даёт 3 энергии ближайшим союзникам и тебе",
		"tech",
	},
}
D.skills = {}
for _, info in D.talents do
	D.skills[info[1]] = info
end
function D.level(xp)
	return math.floor((math.sqrt(1 + xp / 50) - 1) * 2) + 1
end
function D.nextXp(level)
	return math.ceil(50 * ((1 + level / 2) ^ 2 - 1))
end
function D.points(b)
	local used = 0
	for _, value in b.skills do
		used += value
	end
	return math.max(0, math.min(6, D.level(b.xp) - 1) - used), used
end
function D.tune(p)
	local tier = p.stats["motor_" .. p.car] or 0
	return tier, (tier + 1) * 50, (tier + 1) * 6, (tier + 1) * 125
end
function D.count(map)
	local n = 0
	for _, v in map do
		if v then
			n += 1
		end
	end
	return n
end
function D.totals(p)
	local out = table.clone(p.stats)
	out.trust, out.awakened, out.tracks = 0, 0, 0
	for _, b in p.beasts do
		out.trust = math.max(out.trust, b.trust)
		if b.form == 4 then
			out.awakened += 1
		end
	end
	for _, t in Courses.list do
		if p.stats["track_" .. t.id] then
			out.tracks += 1
		end
	end
	out.style, out.companions, out.quests = D.count(p.owned), D.count(p.beasts), p.story.step - 1
	return out
end
function D.score(p)
	local n = 40 * D.count(p.cars) + 10 * D.count(p.owned) + 15 * D.count(p.achievements)
	for _, b in p.beasts do
		n += 75 + 25 * b.form
	end
	return n
end
-- First contracts adapt to the initial choice, so any starter can still meet the other two.
function D.contract(p, b)
	if p.beasts[b.id] then
		return true, "В команде"
	end
	local races = p.stats.races or 0
	if Rules.Starters[b.id] then
		local first = p.story.flags.done_Washers or races >= 2
		local second = p.story.flags.done_Cup or races >= 4
		local other = 0
		for _, entry in Bestiary.list do
			if Rules.Starters[entry.id] and not p.beasts[entry.id] then
				other += 1
				if entry.id == b.id then
					break
				end
			end
		end
		if not p.stats.reserve and other == 1 then
			return first, "«Три медные луны» или 2 финиша"
		end
		return second, "Кубок Академии или 4 финиша"
	end
	if b.unlock == "runes" then
		return (p.stats.runes or 0) >= 4 or races >= 6, "Найди 4 руны или финишируй 6 раз"
	end
	if b.unlock == "champion" then
		return p.story.flags.done_Ash or races >= 8, "Победи Рэя или финишируй 8 раз"
	end
	if b.unlock == "tour" then
		return D.totals(p).tracks >= 4 or races >= 10,
			"Финиш на каждой трассе или 10 заездов"
	end
	return false, ""
end
function D.nextForm(b)
	if b.form == 1 then
		return "MEGA    ·    Первый финиш или «Карта на стекле»"
	end
	if b.form == 2 then
		return "GIGA    ·    Доверие 2 и 3 финиша в паре или «Двойное зажигание»"
	end
	if b.form == 3 and not b.trial then
		return "Z    ·    Доверие 5 и личное испытание"
	end
	if b.form == 3 then
		return "Z    ·    Отдай 2 печати и 2 кристалла"
	end
	return "Открыты все формы"
end
return D
