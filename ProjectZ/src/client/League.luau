local Z = game:GetService("ReplicatedStorage").Z
local Modes = require(Z.Config.Modes)
local Courses = require(Z.Config.Courses)
local K = require(script.Parent.Kit)
local Rules = require(Z.Config.Rules)
local League = {}
local function browse(node, x, y, w, label, field, options, app)
	local function shift(d)
		app[field] = (app[field] - 1 + d) % #options + 1
		app.draw()
	end
	K.button(node, x, y, 59, 66, "‹", function()
		shift(-1)
	end, "line")
	K.button(node, x + w - 59, y, 59, 66, "›", function()
		shift(1)
	end, "line")
	K.text(node, x + 67, y, w - 134, 66, label, 29, K.milk, K.heavy, "center")
end
function League.select(app, root)
	app.mode = app.mode or 1
	app.map = app.map or 1
	local m = Modes.list[app.mode]
	local track = Courses.list[app.map]
	local panel, w = app.sheet(
		root,
		"Лига пилотов",
		"СТАДИОН    /    " .. Modes.division(app.p.online.rating) .. "   " .. app.p.online.rating,
		643
	)
	browse(panel, 26, 137, w - 52, m.name, "mode", Modes.list, app)
	K.text(panel, 28, 209, w - 56, 68, m.goal, 20, K.ice, K.body, nil, true)
	browse(panel, 26, 288, w - 52, track.name, "map", Courses.list, app)
	K.text(panel, 28, 359, w - 56, 58, track.description, 19, K.ice, K.body, nil, true)
	local title = if m.private
		then "Создать заезд"
		elseif m.solo then "Старт"
		else "В очередь"
	K.button(panel, 26, 429, w - 52, 70, title, function()
		app.send("Queue", m.id, track.id)
	end, "prime")
	K.button(panel, 26, 510, w - 52, 54, "Пилоты, эфир и сезон", function()
		app.tab = 1
		app.boardPage = 1
		app.open("Board")
		app.send("Board")
	end, "line")
	K.button(panel, 26, 574, w - 52, 56, "Назад", app.back, "bare")
end
local function standby(info)
	if info.seconds < 0 then
		return if info.mode == "Private"
			then "Пригласи пилота"
			else "Ждём второго пилота"
	end
	return "Старт через " .. info.seconds .. " с"
end
function League.lobby(app, root)
	local info = app.queue
	if not info then
		K.text(root, 0, app.h / 2 - 36, app.w, 72, "Сбор участников", 36, K.milk, K.heavy, "center")
		return
	end
	local panel, w = app.sheet(
		root,
		Modes.byId[info.mode].name,
		"ПРЕДСТАРТОВАЯ РЕШЁТКА    /    " .. #info.roster .. " ИЗ 12",
		697
	)
	app.timer = K.text(panel, 27, 125, w - 54, 51, standby(info), 26, K.gold, K.heavy)
	local roster = info.roster
	for i, r in roster do
		local x, y = 29 + (i - 1) % 2 * 316, 177 + math.floor((i - 1) / 2) * 31
		K.text(panel, x, y, 298, 30, r.name .. "   /   " .. r.beast, 18, K.milk, K.bold)
	end
	local by = math.max(268, 177 + math.ceil(#roster / 2) * 31)
	if info.mode == "Private" and app.host and info.seconds < 0 then
		local n = #info.invitable
		local index = math.clamp(app.invitee or 1, 1, math.max(1, n))
		local v = info.invitable[index]
		if v then
			K.button(panel, 26, by, w - 150, 59, "Позвать   /   " .. v.name, function()
				app.send("Invite", v.slot)
			end, "light")
			K.button(panel, w - 111, by, 83, 59, "›", function()
				app.invitee = index % n + 1
				app.draw()
			end, "line")
		else
			K.text(
				panel,
				27,
				by,
				w - 53,
				48,
				"Приглашать можно свободных игроков в Online Mode.",
				17,
				K.ice
			)
		end
	elseif info.bots > 0 then
		K.text(
			panel,
			28,
			by,
			w - 55,
			48,
			"На свободных местах будут пилоты ИИ   /   " .. info.bots,
			17,
			K.ice
		)
	end
	K.text(
		panel,
		26,
		420,
		w - 52,
		31,
		"ГОЛОСОВАНИЕ     /     " .. Courses.byId[info.winner].name,
		17,
		K.gold,
		K.code
	)
	for i, course in Courses.list do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		K.button(
			panel,
			26 + col * (w / 2 - 21),
			456 + row * 51,
			w / 2 - 31,
			46,
			course.name .. "   " .. (info.votes[course.id] or 0),
			function()
				app.send("Vote", course.id)
			end,
			if app.vote == course.id then "light" else "line"
		)
	end
	if info.mode == "Private" and #roster >= 2 and app.host and info.seconds < 0 then
		K.button(panel, w / 2 + 6, 569, w / 2 - 32, 60, "Начать", function()
			app.send("Ready")
		end, "prime")
	end
	K.button(panel, 26, 569, w / 2 - 32, 60, "Покинуть очередь", function()
		app.send("Leave")
	end, "line")
end
function League.board(app, root)
	local b = app.board
	local tab = app.tab or 1
	local panel, w = app.sheet(
		root,
		"Трибуна",
		if b and b.scope == "global"
			then "СЕЗОН  " .. b.season .. "    /    ЛУЧШИЙ РЕЙТИНГ"
			else "НА ЭТОМ СЕРВЕРЕ",
		699
	)
	for i, title in { "Пилоты", "В эфире", "Лидеры" } do
		K.button(panel, 26 + (i - 1) * 218, 133, 208, 56, title, function()
			app.tab, app.boardPage = i, 1
			app.draw()
		end, if i == tab then "prime" else "line")
	end
	local items = if not b then {} elseif tab == 1 then b.peers elseif tab == 2 then b.rooms else b.top
	local total = math.max(1, math.ceil(#items / 6))
	local page = math.clamp(app.boardPage or 1, 1, total)
	if #items == 0 then
		K.text(
			panel,
			32,
			260,
			w - 64,
			98,
			if not b
				then "Получаем список…"
				elseif tab == 2 then "Сейчас нет открытых заездов."
				else "Другие пилоты ещё не присоединились.",
			22,
			K.ice,
			K.body,
			"center",
			true
		)
	end
	for n = 1, 6 do
		local i = (page - 1) * 6 + n
		local item = items[i]
		if not item then
			break
		end
		local y = 201 + (n - 1) * 55
		if tab == 1 then
			K.button(panel, 27, y, w - 54, 51, item.name .. "   /   " .. item.beast, function()
				app.send("Profile", item.slot)
			end, "line", tostring(i))
		elseif tab == 2 then
			K.button(
				panel,
				27,
				y,
				w - 54,
				51,
				"Смотреть   /   "
					.. Modes.byId[item.mode].name
					.. "   •   "
					.. Courses.byId[item.course].name,
				function()
					app.send("Watch", item.id)
				end,
				"line",
				"▶"
			)
		else
			K.text(panel, 28, y, w - 214, 51, i .. "     " .. item.name, 23, K.milk)
			K.text(panel, w - 165, y, 136, 51, item.score, 24, K.gold, K.code, "right")
		end
	end
	K.button(panel, 23, 564, 199, 63, "В лигу", function()
		app.open("League")
	end, "line")
	K.button(panel, 231, 564, 184, 63, "Обновить", function()
		app.send("Board")
	end)
	if total > 1 then
		K.button(panel, 425, 564, 246, 63, page .. " / " .. total .. "   ›", function()
			app.boardPage = page % total + 1
			app.draw()
		end, "light")
	end
end
function League.driver(app, root)
	local v = app.driver
	local panel, w = app.sheet(
		root,
		v.name,
		(if v.title and v.title ~= "" then v.title else "ПРОФИЛЬ") .. "   /   " .. Modes.division(v.rating),
		608
	)
	local info = {
		{ "Пара", v.beast .. "  /  " .. v.car },
		{ "Опыт", v.xp },
		{ "Победы в лиге", v.wins },
		{ "Рейтинг", v.rating },
	}
	for i, d in info do
		K.text(panel, 27, 146 + (i - 1) * 64, w - 325, 56, d[1], 22, K.ice)
		K.text(panel, w - 290, 146 + (i - 1) * 64, 260, 56, d[2], 24, K.milk, K.heavy, "right")
	end
	if v.canVisit then
		K.button(panel, 26, 448, w - 52, 68, "Зайти в гараж", function()
			app.send("Visit", v.slot)
		end, "prime")
	end
	K.button(panel, 26, 557, w - 52, 63, "К списку", function()
		app.open("Board")
	end, "line")
end
local function sameRows(a, b)
	a, b = a or {}, b or {}
	if #a ~= #b then
		return false
	end
	for i, entry in a do
		local other = b[i]
		if entry.slot ~= other.slot or entry.name ~= other.name or entry.beast ~= other.beast then
			return false
		end
	end
	return true
end
local function sameBallot(a, b)
	for _, course in Courses.list do
		if a[course.id] ~= b[course.id] then
			return false
		end
	end
	return true
end
function League.install(app, pages)
	pages.League, pages.Queue, pages.Board, pages.Driver =
		League.select, League.lobby, League.board, League.driver
	function app.events.QueueInfo(info, vote, host)
		if app.state ~= "Queue" then
			return
		end
		local old, oldVote, oldHost = app.queue, app.vote, app.host
		app.queue, app.vote, app.host = info, vote, host
		if
			old
			and old.id == info.id
			and app.timer
			and app.timer.Parent
			and (info.seconds >= 0) == (old.seconds >= 0)
			and old.winner == info.winner
			and oldVote == vote
			and oldHost == host
			and old.bots == info.bots
			and sameBallot(old.votes, info.votes)
			and sameRows(old.roster, info.roster)
			and sameRows(old.invitable, info.invitable)
		then
			app.timer.Text = standby(info)
		else
			app.draw()
		end
	end
	function app.events.Board(info)
		app.board = info
		if app.page == "Board" then
			app.draw()
		end
	end
	function app.events.Driver(info)
		if app.state == "Online" then
			app.driver = info
			app.open("Driver")
		end
	end
	function app.clearInvitation()
		local box = app.invite
		if not box then
			return
		end
		app.invite, app.inviteId = nil, nil
		box:Destroy()
		if app.focus then
			app.focus(false)
		end
	end
	function app.answerInvitation(accept)
		local id = app.inviteId
		if not id then
			return
		end
		app.clearInvitation()
		app.send(if accept then "Join" else "Decline", id)
	end
	function app.events.InvitationClosed(id)
		if id == app.inviteId then
			app.clearInvitation()
		end
	end
	function app.events.Invitation(id, name)
		if app.state ~= "Online" then
			return
		end
		app.clearInvitation()
		app.inviteId = id
		local box = K.box(app.stage, (app.w - 650) / 2, app.h - 252, 650, 113, K.ink)
		box.ZIndex = 9
		box.Position = UDim2.new(0.5, -325, 1, -252)
		app.invite = box
		K.text(box, 19, 0, 610, 44, name .. " приглашает на частный заезд", 20, K.paper)
		K.button(box, 16, 47, 301, 52, "Позже", function()
			app.answerInvitation(false)
		end, "line")
		K.button(box, 326, 47, 306, 52, "Принять", function()
			app.answerInvitation(true)
		end, "prime")
		if app.focus then
			app.focus()
		end
		task.delay(Rules.InviteSeconds, function()
			if app.invite == box then
				app.clearInvitation()
			end
		end)
	end
end
return League
