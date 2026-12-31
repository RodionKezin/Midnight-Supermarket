local Rules = require(game:GetService("ReplicatedStorage").Z.Config.Rules)
local Ledger = require(script.Parent.Ledger)
local Rating = {}
function Rating.delta(c, cars)
	local change, opponents = 0, 0
	for _, other in cars do
		if other == c or other.entry.bot then
			continue
		end
		opponents += 1
		local expected = 1 / (1 + 10 ^ ((other.entry.rating - c.entry.rating) / 400))
		local score = if c.place < other.place then 1 else 0
		change += score - expected
	end
	return math.round(32 * change / math.max(1, opponents))
end
function Rating.result(u, w, c, abandon)
	if not w.spec.league or w.spec.mode == "Private" or w.spec.mode == "Time" or c.leaguePaid then
		return nil
	end
	c.leaguePaid = true
	local ranked = w.mode == "Ranked"
	if not ranked and not c.finish then
		return nil
	end
	local change = if not ranked then 0 elseif abandon or not c.finish then -16 else Rating.delta(c, w.cars)
	local ok = Ledger.once(u.p, "standing/" .. w.spec.ticket, function(p)
		local o = p.online
		o.races += 1
		if c.finish and not c.early and (if w.mode == "Teams" then c.teamWin else c.place == 1) then
			o.wins += 1
		end
		if ranked then
			o.rating = math.clamp(o.rating + change, 100, 3500)
			o.best = math.max(o.best, o.rating)
			p.stats.ranked = (p.stats.ranked or 0) + 1
		end
		return true
	end)
	if not ok then
		return nil
	end
	return { rating = u.p.online.rating, delta = change, ranked = ranked }
end
-- The season board mirrors *saved personal peaks* monotonically. Live MMR stays in the profile.
function Rating.install(app, store)
	local top = {}
	local refreshing = false
	local readyAt = 0
	function app.saved(user, stored)
		if not store or not stored or not stored.stats.ranked then
			return
		end
		local score = stored.online.best
		if user.published and user.published >= score then
			return
		end
		local ok = pcall(function()
			store:UpdateAsync(tostring(user.id), function(previous)
				return math.max(previous or 0, score)
			end)
		end)
		if ok then
			user.published = score
		end
	end
	function app.standings()
		local now = os.clock()
		if store and now >= readyAt and not refreshing then
			refreshing = true
			readyAt = now + 65
			task.spawn(function()
				local ok, rows = pcall(function()
					return store:GetSortedAsync(false, 10):GetCurrentPage()
				end)
				if ok then
					local list = {}
					for _, v in rows do
						local safe, name = pcall(function()
							return game:GetService("Players"):GetNameFromUserIdAsync(tonumber(v.key))
						end)
						if safe then
							table.insert(list, { name = name, score = v.value })
						end
					end
					top = list
				end
				refreshing = false
			end)
		end
		local list, scope = {}, if store and #top > 0 then "global" else "local"
		if scope == "global" then
			return top, scope, Rules.Season
		end
		for _, u in app.players do
			table.insert(list, { name = u.player.DisplayName, score = u.p.online.best })
		end
		table.sort(list, function(a, b)
			return a.score > b.score
		end)
		while #list > 10 do
			table.remove(list)
		end
		return list, scope, Rules.Season
	end
end
return Rating
