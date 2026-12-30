-- Placement variants run *after* checkpoint integration. Only finishers can lead a drift event.
local Competition = {}
function Competition.prepare(spec, entries)
	if spec.mode == "Ranked" then
		if #entries < 2 then
			return false
		end
		local limit = 4
		for _, e in entries do
			if e.bot then
				return false
			end
			limit = math.min(limit, e.formLimit)
		end
		for _, e in entries do
			e.formLimit = limit
		end
	elseif spec.mode == "Teams" then
		for i, e in entries do
			e.team = (i - 1) % 2 + 1
		end
	end
	return true
end
local function driftHigher(a, b, higher)
	if (a.finish and b.finish) or (not a.finish and not b.finish and not a.out and not b.out) then
		if math.floor(a.points) ~= math.floor(b.points) then
			return a.points > b.points
		end
	end
	return higher(a, b)
end
function Competition.sort(world, higher)
	if world.mode == "Drift" then
		table.sort(world.order, function(a, b)
			return driftHigher(a, b, higher)
		end)
	else
		table.sort(world.order, higher)
	end
end
function Competition.tick(w)
	if w.mode ~= "Knockout" then
		return
	end
	local active, last = 0, nil
	for _, c in w.order do
		if c.finish then
			return
		end
		if not c.out then
			last = c
			active += 1
		end
	end
	w.nextCut = w.nextCut or 16
	if w.now >= w.nextCut and active > 1 then
		last.out = true
		last.cutAt = w.now
		w.nextCut += 16
		active -= 1
	end
	if active == 1 and w.now > 0 then
		for _, c in w.cars do
			if not c.out then
				c.finish = w.now
				c.survivor = true
			end
		end
		w.done = true
	end
end
function Competition.teams(w)
	if w.mode ~= "Teams" then
		return nil
	end
	local totals = { 0, 0 }
	for i, c in w.order do
		local team = c.entry.team
		if c.finish then
			totals[team] += #w.order - i + 1
		end
	end
	if totals[1] + totals[2] == 0 then
		return totals
	end
	local win = if totals[1] == totals[2] then w.order[1].entry.team elseif totals[1] > totals[2] then 1 else 2
	for _, c in w.cars do
		c.teamWin = c.entry.team == win
	end
	return totals
end
return Competition
