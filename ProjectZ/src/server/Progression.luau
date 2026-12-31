local Z = game:GetService("ReplicatedStorage").Z
local Ghost = require(Z.Shared.Ghost)
local D = require(Z.Shared.Development)
local Book = require(Z.Config.Bestiary)
local Milestones = require(Z.Config.Milestones)
local Rules = require(Z.Config.Rules)
local Forms = require(Z.Config.Forms)
local Ledger = require(script.Parent.Ledger)
local Data = require(script.Parent.Profile)
local Inventory = require(script.Parent.Inventory)
local Analytics = require(script.Parent.Analytics)
local Progression = {}
local function add(map, id, n)
	map[id] = (map[id] or 0) + n
end
local function grant(p, report, amounts)
	Ledger.credit(p, amounts)
	for k, v in amounts do
		add(report.earned, k, v)
	end
end
local function reportCard()
	return { earned = {}, unlocked = {}, badges = {} }
end
function Progression.update(p, report)
	report = report or reportCard()
	if p.beast == "" then
		return report
	end
	for _, item in Book.list do
		if not p.beasts[item.id] and D.contract(p, item) then
			p.beasts[item.id] = Data.bond()
			if Rules.Starters[item.id] then
				p.stats.reserve = 1
			end
			table.insert(report.unlocked, item.name)
		end
		local b = p.beasts[item.id]
		if b then
			local prev = b.form
			local n = p.stats["heats_" .. item.id] or 0
			if n >= 1 or p.story.flags.done_Lenses then
				b.form = math.max(2, b.form)
			end
			if (n >= 3 or p.story.flags.done_Twins) and b.trust >= 2 then
				b.form = math.max(3, b.form)
			end
			if b.form > prev then
				table.insert(report.unlocked, item.name .. " · " .. Forms[b.form].name)
			end
		end
	end
	local totals = D.totals(p)
	for _, a in Milestones.list do
		if not p.achievements[a.id] and (totals[a.stat] or 0) >= a.threshold then
			p.achievements[a.id] = true
			grant(p, report, a.reward)
			table.insert(report.badges, a.title)
		end
	end
	return report
end
local function completed(p, w, c)
	if
		not c
		or c.paid
		or c.out
		or not c.finish
		or c.entry.bot
		or c.finish <= 0
		or not w.spec.ticket
		or c.entry.beast ~= p.beast
		or c.entry.car ~= p.car
	then
		return false
	end
	if c.survivor then
		-- A disconnect at the starting line must not mint a Knockout victory.
		return w.mode == "Knockout" and c.finish >= 15 and c.gates >= 2 and c.s >= w.track.length * 0.35
	end
	return c.lap == w.laps
		and c.gates == w.laps * #w.track.gates
		and c.finish >= w.track.length * w.laps / 220
		and c.s >= w.track.length * w.laps - 0.01
end
local counters = {
	"branches",
	"boosts",
	"powers",
	"perfect",
	"blocks",
	"cells",
	"evolutions",
	"clean",
	"stunts",
	"crashes",
	"drift",
	"slip",
}
local function finish(p, w, c, report)
	local t, stats, spec = c.stats, p.stats, w.spec
	local course, bond = spec.course, p.beasts[p.beast]
	local winner = not c.early and #w.cars > 1 and (if w.mode == "Teams" then c.teamWin else c.place == 1)
	local podium = not c.early and #w.cars >= 3 and c.place <= 3
	local laps = if c.survivor then 1 else math.min(3, w.laps)
	local league = spec.league and w.mode ~= "Private" and w.mode ~= "Time"
	local region = w.track.config.region
	local xp = 32 + laps * 29 + (if winner then 15 else 0)
	local payout = {
		xp = xp,
		coins = 40 + laps * 35 + (if winner then 45 elseif podium then 20 else 0),
		parts = 2 + laps,
		crystals = 1,
		seals = 0,
		tokens = 0,
	}
	if w.mode == "Tutorial" then
		if not stats.tutorial then
			stats.tutorial = 1
			grant(p, report, { coins = 50, xp = 50 })
		end
		return
	end
	add(stats, "races", 1)
	add(stats, "track_" .. course, 1)
	add(stats, "heats_" .. p.beast, 1)
	add(p.reputation, region, 6 + laps * 2)
	if league then
		add(stats, "league", 1)
	end
	if winner then
		add(stats, "wins", 1)
		if w.mode == "Teams" then
			add(stats, "teamWins", 1)
		end
	end
	if podium then
		add(stats, "podiums", 1)
	end
	if winner or (league and podium) then
		payout.tokens = if league then 2 else 1
	end
	if stats.races % 3 == 0 then
		payout.seals = 1
	end
	for _, key in counters do
		add(stats, key, math.floor((t[key] or 0) + 0.0001))
	end
	stats.combo = math.max(stats.combo or 0, t.combo)
	stats.speed = math.max(stats.speed or 0, math.floor(t.top))
	bond.trust += 1
	bond.xp += xp
	for form, seconds in c.mastery do
		bond.mastery[form] += math.round(math.min(seconds, w.track.config.par * w.laps))
	end
	local mastery = 25 * laps + (if winner then 10 else 0)
	p.cars[p.car] += mastery
	report.mastery = mastery
	if not c.survivor then
		local key = "lap_" .. course
		local ms = math.round(c.bestLap * 1000)
		if not p.records[key] or ms < p.records[key] then
			p.records[key] = ms
			report.bestLap = ms
		end
		if w.mode == "Time" then
			add(stats, "times", 1)
			local time = math.round(c.finish * 1000)
			if not p.records[course] or time < p.records[course] then
				p.records[course] = time
				local record = Ghost.pack(w.record, c)
				p.ghosts[course] = if Ghost.valid(course, record, time) then record else nil
				report.pb = time
			end
		end
	end
	if w.mode == "Trial" then
		local item = Book.byId[p.beast]
		local progress = t[item.trial] or 0
		local passed = spec.trial == item.id and bond.form == 3 and bond.trust >= 5 and progress >= item.goal
		report.attempt = math.min(item.goal, math.floor(progress)) .. " / " .. item.goal
		report.passed = passed
		if passed and not bond.trial then
			bond.trial = true
			payout.seals += 2
			payout.crystals += 1
			table.insert(report.unlocked, "Пробуждение Z")
		end
	end
	grant(p, report, payout)
end
function Progression.reward(p, w, c)
	if not completed(p, w, c) or w.mode == "Lab" then
		return nil
	end
	local report = reportCard()
	local ok = Ledger.once(p, "race/" .. w.spec.ticket, function(d)
		finish(d, w, c, report)
		Progression.update(d, report)
		return true
	end)
	if not ok then
		return nil
	end
	c.paid = true
	return report
end
function Progression.mutate(p, action, id)
	local serial = (p.stats.training or 0) + 1
	return Ledger.once(p, "training/" .. serial, function(d)
		local b = d.beasts[d.beast]
		if not b then
			return false
		end
		local free, used = D.points(b)
		local wallet = d.wallet
		if action == "Skill" then
			local talent = D.skills[id]
			if not talent then
				return false
			end
			if (b.skills[id] or 0) >= 2 then
				return false, "Ветка изучена"
			end
			if talent[4] and not b.skills[talent[4]] then
				return false, "Сначала изучи «" .. D.skills[talent[4]][2] .. "»"
			end
			if free < 1 then
				return false, "Нужен ещё уровень напарника"
			end
			if wallet.crystals < 1 then
				return false, "Нужен кристалл"
			end
			wallet.crystals -= 1
			add(b.skills, id, 1)
		elseif action == "Reset" then
			if used == 0 then
				return false, "Очки ещё не распределены"
			end
			Ledger.credit(d, { crystals = used })
			b.skills = {}
		elseif action == "Upgrade" then
			local tier, need, parts, coins = D.tune(d)
			if tier >= 3 then
				return false, "Двигатель полностью улучшен"
			end
			if d.cars[d.car] < need then
				return false, "Нужно мастерство машины " .. need
			end
			if wallet.parts < parts or wallet.coins < coins then
				return false, "Недостаточно деталей или монет"
			end
			wallet.parts -= parts
			wallet.coins -= coins
			d.stats["motor_" .. d.car] = tier + 1
			add(d.stats, "upgrades", 1)
		elseif action == "Awaken" then
			if b.form ~= 3 or b.trust < 5 or not b.trial then
				return false, "Пройди испытание Z"
			end
			if wallet.seals < 2 or wallet.crystals < 2 then
				return false, "Нужны две печати и два кристалла"
			end
			wallet.seals -= 2
			wallet.crystals -= 2
			b.form = 4
		elseif action == "Title" then
			if id == "Default" then
				d.title = ""
			elseif Milestones.byId[id] and d.achievements[id] then
				d.title = Milestones.byId[id].title
			else
				return false, "Титул закрыт"
			end
		else
			return false
		end
		d.stats.training = serial
		return true
	end)
end
function Progression.install(app)
	function app.progress(u)
		local report = Progression.update(u.p)
		local text = table.concat(report.unlocked, ", ")
		if text ~= "" then
			app.note(u, "Открыто • " .. text)
		elseif #report.badges > 0 then
			app.note(u, "Новый титул • " .. report.badges[1])
		end
	end
	function app.reward(u, w, c)
		local newTutorial = w.mode == "Tutorial" and not u.p.stats.tutorial
		local report = Progression.reward(u.p, w, c)
		if report and newTutorial then
			Analytics.hit("tutorial", "finish")
		end
		return report
	end
	for _, action in { "Skill", "Reset", "Upgrade", "Awaken", "Title" } do
		app.handlers[action] = function(u, id)
			if not Inventory.permitted(u) then
				return
			end
			local ok, reason = Progression.mutate(u.p, action, id)
			if ok then
				app.inventoryChanged(u)
			elseif reason then
				app.note(u, reason)
			end
		end
	end
	function app.handlers.Trial(u)
		if (u.state ~= "Story" and u.state ~= "Online" and u.state ~= "Menu") or u.room then
			return
		end
		local b = u.p.beasts[u.p.beast]
		if not b or b.form ~= 3 or b.trust < 5 or b.trial then
			app.note(u, "Для испытания нужны GIGA и доверие 5")
			return
		end
		local item = Book.byId[u.p.beast]
		app.start({ u }, {
			mode = "Trial",
			trial = item.id,
			course = item.course or "Crown",
			bots = 3,
			laps = 2,
			level = 0.69,
			goal = item.task,
			objective = item.trial,
			target = item.goal,
		})
	end
end
return Progression
