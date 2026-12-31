local Z = game:GetService("ReplicatedStorage").Z
local Chart = require(script.Parent.Chart)
local Track = require(Z.Shared.Track)
local Courses = require(Z.Config.Courses)
local K = require(script.Parent.Kit)
local Dash = require(script.Parent.Dash)
local Replay = require(script.Parent.Replay)
local Front = require(script.Parent.Front)
local Pages = table.clone(Front)
function Pages.sheet(app, root, title, eyebrow, width)
	local w = math.min(app.w - 36, width or 534)
	local y = if app.vertical then app.h - 674 else (app.h - 652) / 2
	app.panelWidth = w
	local panel = K.box(root, if app.vertical then (app.w - w) / 2 else 18, y, w, 652, K.ink, 0.035)
	K.box(panel, 0, 0, w, 5, K.gold)
	K.stripe(panel, 29, 25, 21, K.gold)
	K.text(panel, 64, 18, w - 84, 32, eyebrow, 17, K.ice, K.code)
	K.text(panel, 27, 52, w - 54, 63, title, 43, K.milk, K.heavy)
	K.box(panel, 26, 120, w - 52, 2, K.grey, 0.54)
	return panel, w
end
function Pages.Courses(app, root)
	local panel, w =
		Pages.sheet(app, root, "Свободный заезд", "АКАДЕМИЯ    /    ДВА КРУГА")
	for i, course in Courses.list do
		local button = K.button(panel, 24, 132 + (i - 1) * 83, w - 48, 77, "", function()
			app.send("Race", "Cup", course.id)
		end, "line")
		button.Name = course.name
		local t = Track.get(course.id)
		Chart.draw(button, t, 12, 8, 60, true)
		K.text(button, 94, 4, w - 177, 38, course.name, 23, K.milk, K.heavy)
		local info = (if course.region == "Capital" then "Столица" else "Рубеж")
			.. "    •    "
			.. course.gates
			.. " ворот    •    "
			.. math.floor(t.length)
			.. " ст."
		K.text(button, 94, 41, w - 173, 29, info, 16, K.ice, K.body)
		K.text(button, w - 85, 9, 25, 52, "›", 32, K.gold, K.heavy, "right")
	end
	K.button(panel, 24, 470, w - 48, 66, "Учебный заезд   /   Все формы", function()
		app.send("Tutorial")
	end, "line")
	K.button(panel, 24, 556, w - 48, 66, "Назад", app.back, "line")
end

function Pages.Results(app, root)
	if not app.results then
		return
	end
	local res = app.results
	local panel, w =
		Pages.sheet(app, root, "Результаты", string.upper(Courses.byId[res.course].name), 702)
	local height = math.min(56, 334 / #res.rows)
	for i, row in res.rows do
		local y = 130 + (i - 1) * height
		local tint = if row.index == res.index then K.gold else K.milk
		K.text(panel, 27, y, 42, height, i, 22, tint, K.heavy)
		K.text(panel, 84, y, w - 310, height, row.name .. (if row.bot then "   /   ИИ" else ""), 21, tint)
		K.text(
			panel,
			w - 218,
			y,
			188,
			height,
			if row.out
				then "Выбыл"
				elseif res.mode == "Drift" and row.finish then row.points .. " очк."
				elseif row.team then "T" .. row.team .. "   " .. K.time(row.finish)
				else K.time(row.finish),
			21,
			tint,
			K.code,
			"right"
		)
	end
	if res.summary then
		K.text(
			panel,
			28,
			461,
			w - 56,
			87,
			res.summary.text,
			18,
			if res.summary.failed then K.orange else K.mint,
			K.body,
			nil,
			true
		)
	end
	if app.standing and app.standing.ranked then
		K.text(
			panel,
			27,
			484,
			w - 54,
			47,
			string.format("Рейтинг   %d    (%+d)", app.standing.rating, app.standing.delta),
			22,
			K.mint
		)
	elseif res.mode == "Teams" and res.rows[1].teamScore then
		local scores = { 0, 0 }
		for _, row in res.rows do
			scores[row.team] = row.teamScore
		end
		K.text(
			panel,
			27,
			484,
			w - 54,
			47,
			"Синие   " .. scores[1] .. "   /   " .. scores[2] .. "   Золотые",
			23,
			K.gold
		)
	end
	local reward = res.reward
	if app.replayTape and app.replayTape.spec.id == res.id then
		K.button(root, app.w - 233, 18, 211, 59, "Повтор", app.playReplay, "light")
	end
	local retry = res.index > 0 and app.leagueRace
	local paid = reward and next(reward.earned)
	local actions = 1 + (if retry then 1 else 0) + (if paid then 1 else 0)
	local slot = (w - 36) / actions
	local x = 22
	K.button(panel, x, 562, slot - 8, 66, "Вернуться", function()
		app.send("Return")
	end, if actions > 1 then "line" else "prime")
	if paid then
		x += slot
		local text = if reward.passed
			then "Испытание ✓"
			elseif reward.attempt then "Итог " .. reward.attempt
			else "Награды   +" .. (reward.earned.coins or 0)
		K.button(panel, x, 562, slot - 8, 66, text, function()
			app.open("Payout")
		end, "light")
	end
	if retry then
		K.button(panel, x + slot, 562, slot - 8, 66, "Ещё заезд", function()
			app.send("Rematch")
		end, "prime")
	end
end
function Pages.install(app)
	function app.sheet(...)
		return Pages.sheet(app, ...)
	end
	require(script.Parent.Career).install(app, Pages)
	require(script.Parent.Adventure).install(app, Pages)
	require(script.Parent.League).install(app, Pages)
	require(script.Parent.Workshop).install(app, Pages)
	require(script.Parent.Foot).install(app)
	K.connect(app)
	function app.open(page)
		if page == "Garage" then
			app.send("Garage")
			return
		end
		app.page = page
		app.modal = true
		app.pick = 1
		if page == "Collection" then
			for i, b in require(Z.Config.Bestiary).list do
				if b.id == app.p.beast then
					app.pick = i
					break
				end
			end
		elseif page == "Skills" then
			app.skillTab = 1
		elseif page == "Profile" then
			app.profileTab = 1
		end
		app.form = 1
		app.draw()
	end
	function app.back()
		if app.race and app.race.play then
			app.closeRace()
		end
		app.page, app.modal, app.rebind = nil, nil, nil
		app.previewLook, app.previewCar = nil, nil
		if app.stage3 then
			app.stage3.zoom = 1
		end
		app.draw()
	end
	function app.draw()
		if app.beforeDraw then
			app.beforeDraw()
		end
		if app.content then
			app.content:Destroy()
		end
		local root = K.box(app.stage, 0, 0, app.w, app.h)
		app.content = root
		app.raceHUD = nil
		app.panelWidth = nil
		if not app.p then
			K.box(root, 0, 0, app.w, app.h, K.ink)
			K.text(root, 0, app.h / 2 - 55, app.w, 110, "Z   /   LEGENDS", 52, K.gold, K.heavy, "center")
			return
		end
		local hub = (app.state == "Story" or app.state == "Online")
			and app.page ~= "Collection"
			and app.page ~= "Skills"
			and app.page ~= "Garage"
		local garage = app.state == "GarageWalk" and app.page ~= "Collection" and app.page ~= "Skills"
		app.hubUpdate = nil
		app.hubScene(hub)
		app.bayScene(garage)
		if hub or garage then
			app.clearStage()
		end
		if app.race and app.race.play then
			Replay.draw(app, root)
			if app.focus then
				app.focus()
			end
			return
		end
		local render = Pages[if app.intro then "Intro" else app.page or app.state]
		if app.state == "Race" or app.state == "Watch" then
			Dash.draw(app, root)
		elseif render then
			render(app, root)
			if not hub and not garage then
				local entry, form = Front.preview(app)
				app.show(entry, form)
			end
		end
		if app.focus then
			app.focus()
		end
	end
	function app.events.Results(id, rows, index, mode, course, summary, standing, reward)
		app.standing = standing
		app.cue("finish")
		app.results = {
			id = id,
			rows = rows,
			index = index,
			mode = mode,
			course = course,
			summary = summary,
			reward = reward,
		}
		app.draw()
	end
	function app.events.Sync(p, state, mock)
		local changed = app.state ~= state
		app.p, app.state, app.mock = p, state, mock
		if changed then
			if state ~= "Results" then
				app.replayTape = nil
			end
			app.queue, app.timer, app.standing = nil, nil, nil
			if app.invite then
				app.clearInvitation()
			end
			app.page, app.modal, app.results, app.rebind = nil, nil, nil, nil
			app.confirmLeave, app.exitPanel = nil, nil
			app.pick, app.form = 1, 1
			app.intro = if state == "Starter" and p.settings.cuts then 1 else nil
			if state == "Race" or state == "Watch" then
				app.clearStage()
			end
			if state ~= "Race" and state ~= "Watch" then
				app.closeRace()
			end
			app.walk(false)
		end
		app.draw()
	end
	app.draw()
end
return Pages
