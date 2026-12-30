local Z = game:GetService("ReplicatedStorage").Z
local Courses = require(Z.Config.Courses)
local K = require(script.Parent.Kit)
local Dash = require(script.Parent.Dash)
local Pages = {}
function Pages.sheet(app, root, title, eyebrow, width)
	local w = math.min(app.w - 36, width or 534)
	local y = if app.vertical then app.h - 674 else 30
	local panel = K.box(root, 18, y, w, 652, K.ink, 0.035)
	K.box(panel, 0, 0, w, 5, K.gold)
	K.stripe(panel, 29, 25, 21, K.gold)
	K.text(panel, 64, 18, w - 84, 32, eyebrow, 17, K.ice, K.code)
	K.text(panel, 27, 52, w - 54, 63, title, 43, K.milk, K.heavy)
	K.box(panel, 26, 120, w - 52, 2, K.grey, 0.54)
	return panel, w
end
function Pages.Menu(app, root)
	local w = if app.vertical then 720 else 545
	local board = K.box(root, 20, app.h - 628, w, 594, K.ink, 0.045)
	K.flag(board, 34, 25, 10, K.gold)
	K.text(board, 100, 19, w - 119, 40, "MONSTER KART", 23, K.paper, K.heavy)
	K.text(board, 28, 55, w - 55, 98, "Z LEGENDS", 78, K.gold, K.heavy)
	K.stripe(board, w - 64, 18, 47, K.orange)
	local function mode(which)
		app.send("Mode", which)
	end
	local active = app.p.beast ~= ""
	K.button(board, 26, 172, w - 52, 71, "STORY MODE", function()
		mode("Story")
	end, "prime", "01")
	K.button(board, 26, 250, w - 52, 71, "ONLINE MODE", function()
		mode("Online")
	end, "line", "02")
	if active then
		K.button(board, 26, 328, w - 52, 62, "CONTINUE", function()
			mode(app.p.lastMode)
		end, "line", "03")
	end
end
function Pages.Starter(app, root)
	local panel, w =
		Pages.sheet(app, root, "Первая связь", "СТАРТ   /   ВЫБОР НАПАРНИКА")
	for i, name in { "Ignis", "Cryon", "Voltar" } do
		K.button(panel, 23, 136 + (i - 1) * 94, w - 46, 84, string.upper(name), function()
			app.send("Starter", name)
		end, "line", "0" .. i)
	end
end
function Pages.Story(app, root)
	local panel, w = Pages.sheet(
		app,
		root,
		"Кубок столицы",
		"АКАДЕМИЯ   /   СВОБОДНЫЙ ЗАЕЗД"
	)
	for i, course in Courses.list do
		K.button(panel, 24, 140 + (i - 1) * 80, w - 48, 68, course.name, function()
			app.send("Race", "Cup", course.id)
		end, "prime")
	end
	K.button(panel, 24, 470, w - 48, 66, "Учебный заезд   /   Все формы", function()
		app.send("Tutorial")
	end, "line")
	K.button(panel, 24, 556, w - 48, 66, "Главное меню", function()
		app.send("Mode", "Menu")
	end, "line")
end
Pages.Online = Pages.Story
function Pages.Results(app, root)
	if not app.results then
		return
	end
	local res = app.results
	local panel, w =
		Pages.sheet(app, root, "Результаты", string.upper(Courses.byId[res.course].name), 702)
	local height = math.min(56, 402 / #res.rows)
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
			if row.out then "Выход" else K.time(row.finish),
			21,
			tint,
			K.code,
			"right"
		)
	end
	K.button(panel, 22, 562, w - 44, 66, "Вернуться", function()
		app.send("Return")
	end, "prime")
end
function Pages.install(app)
	K.connect(app)
	function app.draw()
		if app.content then
			app.content:Destroy()
		end
		local root = K.box(app.stage, 0, 0, app.w, app.h)
		app.content = root
		app.raceHUD = nil
		if not app.p then
			K.box(root, 0, 0, app.w, app.h, K.ink)
			K.text(root, 0, app.h / 2 - 55, app.w, 110, "Z   /   LEGENDS", 52, K.gold, K.heavy, "center")
			return
		end
		local render = Pages[app.page or app.state]
		if app.state == "Race" or app.state == "Watch" then
			Dash.draw(app, root)
		elseif render then
			render(app, root)
		end
	end
	function app.events.Results(id, rows, index, mode, course)
		app.results = { id = id, rows = rows, index = index, mode = mode, course = course }
		app.draw()
	end
	function app.events.Sync(p, state, mock)
		local changed = app.state ~= state
		app.p, app.state, app.mock = p, state, mock
		if changed then
			app.page, app.modal, app.results = nil, nil, nil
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
