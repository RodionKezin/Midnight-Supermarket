local Z = game:GetService("ReplicatedStorage").Z
local Chapters = require(Z.Config.Chapters)
local Atlas = require(Z.Config.Atlas)
local Ledger = require(script.Parent.Ledger)
local Analytics = require(script.Parent.Analytics)
local Story = {}
local function finish(p, q, choice)
	local reward = { coins = 65 + q.chapter * 15, xp = 65 + q.chapter * 10, parts = 2 }
	if q.id == "Cup" or q.id == "Door" then
		reward.tokens = 3
		reward.seals = 2
	end
	local after = if choice then q.replies[choice] else q.endLine
	local ok = Ledger.once(p, "quest/" .. q.id, function(d)
		if d.story.step ~= q.index then
			return false
		end
		Ledger.credit(d, reward)
		if choice then
			d.story.flags[choice] = true
		end
		d.story.flags["done_" .. q.id] = true
		d.story.step += 1
		d.story.progress = 0
		d.story.puzzle = 0
		local area = Atlas.sites[q.site].region
		d.reputation[area] = (d.reputation[area] or 0) + 10
		local b = d.beasts[d.beast]
		b.trust += 1
		b.xp += 40
		if q.id == "Lenses" then
			b.form = math.max(b.form, 2)
			b.trust = math.max(b.trust, 2)
		elseif q.id == "Twins" then
			b.form = math.max(b.form, 3)
			b.trust = math.max(b.trust, 5)
		end
		return true
	end)
	if not ok then
		return false
	end
	Analytics.hit("quest", q.id)
	return true,
		{
			title = q.name,
			coins = reward.coins,
			xp = reward.xp,
			chapter = q.chapter,
			text = after
				or "Задание выполнено. В журнале появилась следующая цель.",
			tail = if choice then q.endLine else nil,
			finished = true,
		}
end
function Story.canVisit(p, q, site)
	if q.kind == "gather" then
		return table.find(q.stops, site) ~= nil and not p.story.flags[q.id .. "_" .. site]
	end
	return Chapters.target(q, p) == site
end
function Story.act(p, site, quest, choice)
	local q = Chapters.current(p)
	if not q or q.id ~= quest or not Story.canVisit(p, q, site) then
		return false
	end
	if q.kind == "race" then
		if choice ~= "Start" then
			return false
		end
		local attempts = p.stats["try_" .. q.id] or 0
		Analytics.hit("attempt", q.id)
		p.stats["try_" .. q.id] = attempts + 1
		return true,
			{
				spec = {
					quest = q.id,
					course = q.course,
					mode = q.mode or "Story",
					laps = q.laps,
					bots = q.bots,
					champion = q.champion,
					level = math.max(0.51, q.level - math.min(4, attempts) * 0.034),
					goal = q.goal,
					objective = q.metric,
					target = q.target,
				},
			}
	elseif q.kind == "choice" then
		for _, pair in q.options do
			if pair[1] == choice then
				return finish(p, q, choice)
			end
		end
	elseif q.kind == "puzzle" then
		local allowed = false
		for _, pair in q.buttons do
			if pair[1] == choice then
				allowed = true
			end
		end
		if not allowed then
			return false
		end
		if q.code[p.story.puzzle + 1] ~= choice then
			p.story.puzzle = 0
			return true, { note = "Порядок сбился. Начни сначала." }
		end
		if p.story.puzzle + 1 == #q.code then
			return finish(p, q)
		end
		p.story.puzzle += 1
		return true, { note = "Верно. Следующий знак" }
	elseif choice == "Take" then
		local current = p.story.progress + 1
		if current == #q.stops then
			return finish(p, q)
		end
		p.story.progress = current
		p.story.flags[q.id .. "_" .. site] = true
		return true,
			{
				note = "Следующая точка — " .. Atlas.sites[Chapters.target(q, p)].name,
				route = true,
			}
	end
	return false
end
function Story.result(p, w, c)
	local q = Chapters.current(p)
	if not q or q.kind ~= "race" or w.spec.quest ~= q.id or w.spec.course ~= q.course then
		return nil
	end
	local passed = if q.metric == "place" then c.place <= q.target else (c.stats[q.metric] or 0) >= q.target
	if not c.finish or not passed then
		Analytics.hit("retry", q.id)
		return { title = q.name, text = "Попробуй ещё раз. " .. q.goal, failed = true }
	end
	local ok, reply = finish(p, q)
	return if ok then reply else nil
end
function Story.install(app)
	function app.handlers.Talk(u, quest, choice)
		if u.state ~= "Story" or u.room then
			return
		end
		local site = app.near(u)
		if not site then
			app.note(u, "Подойди к месту задания")
			return
		end
		local ok, reply = Story.act(u.p, site, quest, choice)
		if not ok then
			return
		end
		u.p.story.flags["visit_" .. site] = true
		if reply.spec then
			app.start({ u }, reply.spec)
			return
		end
		if app.progress then
			app.progress(u)
		end
		app.sync(u)
		app.send(u, "Story", reply)
	end
	function app.questResult(u, w, c)
		if w.spec.quest then
			return Story.result(u.p, w, c)
		end
		return nil
	end
end
return Story
