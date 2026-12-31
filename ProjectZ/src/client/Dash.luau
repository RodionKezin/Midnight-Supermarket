local Chart = require(script.Parent.Chart)
local Rivals = require(game:GetService("ReplicatedStorage").Z.Config.Rivals)
local Evolution = require(game:GetService("ReplicatedStorage").Z.Shared.Evolution)
local Forms = require(game:GetService("ReplicatedStorage").Z.Config.Forms)
local Beasts = require(game:GetService("ReplicatedStorage").Z.Config.Bestiary).byId
local K = require(script.Parent.Kit)
local G = require(game:GetService("ReplicatedStorage").Z.Shared.Geometry)
local Dash = {}
local pulses = {
	blocks = "КОНТРПРИЁМ",
	stunts = "ЧИСТЫЙ ТРЮК   +160",
	cells = "ЯЧЕЙКА   + НИТРО",
	blasts = "ЯЩИК РАЗБИТ",
}
local function condition(c)
	if c.fall > 0 then
		return "ВОЗВРАТ", K.orange
	end
	if c.slow > 0 then
		return "ЗАМЕДЛЕНИЕ", K.orange
	end
	if c.shield > 0 then
		return "ЩИТ", K.mint
	end
	if c.guard > 0 then
		return "ЗАЩИТА", K.ice
	end
	if c.effect > 0 then
		return "ПРИЁМ", K.mint
	end
	return nil, K.gold
end
local function pad(app, root, x, y, w, h, key, label, col)
	local button = K.button(root, x, y, w, h, label, nil, col)
	app.touch(button, key)
	return button
end
function Dash.draw(app, root)
	local r, w, h = app.race, app.w, app.h
	if not r then
		return
	end
	local tall = app.vertical
	local rank = K.box(root, 8, 9, 278, 89, K.ink, 0.05)
	K.flag(rank, 18, 14, 8, K.gold)
	local place = K.text(rank, 14, 31, 92, 56, "", 48, K.milk, K.heavy)
	local lap = K.text(rank, 117, 10, 144, 30, "", 19, K.ice)
	local clock = K.text(rank, 117, 39, 147, 41, "", 23, K.milk, K.code)
	K.box(rank, 103, 14, 3, 60, K.gold, 0, 12)
	if r.spec.mode == "Time" then
		local pb = app.p.records[r.spec.course]
		local panel = K.box(root, 8, 104, 278, 36, K.ink, 0.13)
		K.text(
			panel,
			12,
			1,
			254,
			34,
			if pb then "РЕКОРД  " .. K.time(pb / 1000) else "ПЕРВЫЙ ЗАЕЗД",
			18,
			K.mint,
			K.code
		)
	end
	local updateMap = Chart.race(root, r, w - 188, 80, 156)
	K.button(root, w - 180, 6, 170, 56, "Выйти", function()
		app.quitMenu(true)
	end, "dark")
	local count = K.text(root, w / 2 - 196, if tall then 246 else 80, 392, 128, "", 94, K.gold, K.heavy, "center")
	count.TextStrokeColor3 = G.color(K.ink)
	count.TextStrokeTransparency = 0.08
	local bar = K.box(root, w / 2 - 174, h - 115, 348, 110, K.ink, 0.08)
	local speed = K.text(bar, 14, 1, 120, 74, "", 60, K.milk, K.heavy)
	K.text(bar, 21, 66, 93, 30, "КМ/Ч", 16, K.ice, K.bold)
	local status = K.text(bar, 151, 7, 186, 30, "", 20, K.gold, K.heavy)
	local fuel = K.meter(bar, 151, 44, 178, 12, 1, K.mint)
	local nitro = K.meter(bar, 151, 66, 178, 7, 1, K.gold)
	local skill = K.text(bar, 151, 76, 176, 28, "", 16, K.ice, K.bold)
	local badge = K.box(root, if tall then 296 else 8, if tall then 9 else 150, 268, 76, K.ink, 0.09)
	local power = K.text(badge, 12, 4, 244, 32, "", 19, K.milk)
	local transform = K.text(badge, 12, 38, 244, 29, "", 17, K.mint)
	local guide = K.box(root, if tall then 8 else w / 2 - 270, if tall then 158 else 8, 540, 59, K.ink, 0.1)
	local prompt = K.text(guide, 10, 2, 520, 55, "", 19, K.gold, K.bold, "center")
	local chain = K.text(root, w / 2 - 230, h - 182, 460, 58, "", 29, K.gold, K.heavy, "center")
	chain.TextStrokeTransparency = 0.16
	chain.TextStrokeColor3 = G.color(K.ink)
	local driving = K.box(root, 0, 0, w, h)
	if app.touchScreen and r.index > 0 then
		local factor = app.p.settings.buttons / 10
		local baseY = if tall then h - 211 else h - 14
		local panel = K.box(driving, 14, baseY - 198 * factor, 260, 198)
		local zoom = Instance.new("UIScale")
		zoom.Scale = factor
		zoom.Parent = panel
		pad(app, panel, 0, 92, 108, 106, "Left", "◀")
		pad(app, panel, 118, 92, 108, 106, "Right", "▶")
		pad(app, panel, 0, 4, 110, 76, "Drift", "Дрифт")
		pad(app, panel, 118, 4, 108, 76, "Trick", "Трюк")
		local rhs = K.box(driving, w - 14 - 282 * factor, baseY - 289 * factor, 282, 289)
		zoom:Clone().Parent = rhs
		pad(app, rhs, 2, 178, 126, 111, "Brake", "Стоп")
		pad(app, rhs, 138, 178, 141, 111, "Throttle", "Газ", "prime")
		pad(app, rhs, 2, 89, 126, 80, "Evolve", "Форма")
		pad(app, rhs, 138, 89, 141, 80, "Boost", "Нитро", "red")
		pad(app, rhs, 68, 0, 211, 78, "Power", "Приём")
		pad(
			app,
			driving,
			if tall then 297 else w - 327,
			if tall then 96 else 6,
			136,
			if tall then 51 else 56,
			"Camera",
			"Вид"
		)
	elseif r.index > 0 and not tall then
		local keys = if app.padActive
			then { Drift = "X", Boost = "A", Trick = "LB", Power = "RB", Evolve = "Y", Camera = "R3" }
			else app.p.keys
		K.text(
			K.box(driving, 8, h - 71, 435, 58, K.ink, 0.15),
			10,
			0,
			415,
			58,
			keys.Drift .. "  Дрифт    " .. keys.Boost .. "  Нитро    " .. keys.Trick .. "  Трюк",
			19,
			K.milk
		)
		K.text(
			K.box(driving, w - 441, h - 71, 433, 58, K.ink, 0.15),
			10,
			0,
			413,
			58,
			keys.Evolve .. "  Форма    " .. keys.Power .. "  Приём    " .. keys.Camera .. "  Вид",
			19,
			K.milk
		)
	end
	local spectator = K.box(root, w / 2 - 210, h - 253, 420, 61, K.ink, 0.07)
	K.button(spectator, 1, 1, 61, 59, "‹", function()
		app.nextCamera(-1)
	end)
	K.button(spectator, 358, 1, 61, 59, "›", function()
		app.nextCamera(1)
	end)
	local watching = K.text(spectator, 68, 0, 283, 60, "", 19, K.milk, K.bold, "center")
	local extra = K.text(rank, 8, 93, 270, 33, "", 18, K.paper, K.heavy)
	extra.TextStrokeTransparency = 0.25
	local rival = r.champion and r.spec.entries[r.champion]
	local grid =
		K.box(root, if tall then w / 2 - 286 else 20, if tall then h - 562 else 236, 572, 361, K.ink, 0.06)
	K.flag(grid, 24, 20, 11, K.gold)
	K.text(grid, 101, 10, 450, 52, "СТАРТОВЫЙ СОСТАВ", 24, K.gold, K.heavy)
	for i, entry in r.spec.entries do
		K.text(
			grid,
			26 + 264 * ((i - 1) % 2),
			74 + 42 * math.floor((i - 1) / 2),
			254,
			35,
			i .. "   " .. entry.name .. (if entry.bot then " • ИИ" else ""),
			18,
			if i == r.index then K.gold else K.milk
		)
	end
	if rival then
		local bio = Rivals[rival.champion]
		K.box(grid, 24, 179, 516, 3, K.gold)
		K.text(grid, 24, 192, 512, 34, bio.title, 20, K.ice, K.bold)
		K.text(grid, 24, 222, 517, 54, rival.name .. "  ×  " .. Beasts[rival.beast].name, 36, K.gold, K.heavy)
		K.text(grid, 24, 281, 515, 62, bio.line, 21, K.paper, K.body, "left", true)
	end
	if app.confirmLeave then
		K.box(root, 0, 0, w, h, K.ink, 0.38).Active = true
		local box = K.box(root, w / 2 - 276, h / 2 - 97, 552, 194, K.ink)
		app.exitPanel = box
		K.text(
			box,
			22,
			18,
			508,
			56,
			if r.index > 0
				then "Выйти из заезда? Гонка продолжается."
				else "Завершить просмотр?",
			23,
			K.paper,
			K.bold,
			"center",
			true
		)
		K.button(box, 22, 102, 247, 66, "Остаться", function()
			app.quitMenu(false)
		end, "prime")
		K.button(box, 283, 102, 247, 66, "Подтвердить", function()
			app.send("Leave")
		end, "line")
	end
	app.raceHUD = function(session, c)
		grid.Visible = session.now < -3.18 and session.index > 0
		local own = session.cars[session.index]
		spectator.Visible = not own or own.out or own.finish == true
		driving.Visible = not spectator.Visible and not grid.Visible
		if spectator.Visible then
			watching.Text = (if own and own.out then "Выбыл   /   " else "Эфир   /   ") .. c.entry.name
		end
		if session.spec.mode == "Knockout" then
			extra.Text = "Выбывание    " .. math.ceil(16 - math.max(0, session.now) % 16) .. " с"
		elseif session.spec.mode == "Drift" then
			extra.Text = math.floor(c.points) .. " ОЧКОВ"
		elseif c.entry.team then
			extra.Text = if c.entry.team == 1 then "СИНИЕ" else "ЗОЛОТЫЕ"
		end
		place.Text = tostring(c.place or c.index) .. "/" .. #session.cars
		clock.Text = K.time(session.now)
		lap.Text = "КРУГ   " .. c.lap .. " / " .. (session.spec.laps or 2)
		speed.Text = tostring(math.floor(c.v * 1.08))
		local n = math.ceil(-session.now)
		count.Text = if c.finish
			then "ФИНИШ"
			elseif n > 3 then ""
			elseif n > 0 then tostring(n)
			elseif session.now < 0.85 then "СТАРТ"
			else ""
		local effect, tint = condition(c)
		status.TextColor3 = G.color(tint)
		status.Text = (effect or string.upper(c.entry.beast)) .. "  " .. ({ "I", "II", "III", "Z" })[c.form]
		fuel.Size = UDim2.fromScale(math.clamp(c.energy / c.capacity, 0, 1), 1)
		nitro.Size = UDim2.fromScale(math.clamp(c.nitro / 100, 0, 1), 1)
		skill.Text = math.floor(c.energy) .. "   /   НИТРО " .. math.floor(c.nitro)
		local beast = Beasts[c.entry.beast]
		local a = beast.powers[c.form]
		local f = Forms[c.form + 1]
		local cost = Evolution.cost(c, session.world)
		power.TextColor3 = G.color(if c.energy < a.cost or c.powerCd > 0 then K.ice else K.milk)
		transform.TextColor3 =
			G.color(if c.form < c.entry.formLimit and (c.formCd > 0 or c.energy < cost) then K.grey else K.mint)
		local cooldown = if c.formCd > 0 then string.format("   %.1f с", c.formCd) else ""
		power.Text = a.name
			.. (if c.powerCd > 0 then string.format("   %.1f с", c.powerCd) else "   ·   " .. a.cost)
		transform.Text = (if c.formTime > 0 then math.ceil(c.formTime) .. " с     " else "")
			.. (
				if c.form < c.entry.formLimit and f
					then "→  " .. f.name .. "   " .. cost .. cooldown
					else Forms[c.form].title
			)
		local tutorial = session.spec.mode == "Tutorial"
		guide.Visible = c.primed or tutorial or session.spec.goal ~= nil
		if c.primed then
			prompt.TextColor3 = G.color(K.gold)
			local counter = if app.touchScreen
				then "«Приём»"
				elseif app.padActive then "RB"
				else app.p.keys.Power
			prompt.Text = if c.energy >= 5
				then "Атака!  Смени полосу или нажми " .. counter
				else "Атака!  Срочно смени полосу"
		elseif session.spec.goal and not tutorial then
			local spec = session.spec
			local total = spec.target
			local show = total and spec.objective ~= "place"
			local current = if show then math.min(total, c.objective or 0) else 0
			prompt.Text = spec.goal .. (if show then "    " .. current .. "/" .. total else "")
			prompt.TextColor3 = G.color(if show and current >= total then K.mint else K.gold)
		elseif tutorial then
			local k = if app.padActive
				then { Throttle = "RT", Drift = "X", Trick = "LB", Boost = "A", Evolve = "Y", Power = "RB" }
				else app.p.keys
			local function key(name, word)
				return if app.touchScreen then word else k[name]
			end
			prompt.Text = if session.now < 3
				then "Жми "
					.. key("Throttle", "газ")
					.. " перед стартом. Держись по центру"
				elseif
					session.spec.objective == "boosts" and (c.objective or 0) < 1
				then "Для зачёта включи нитро   " .. key(
					"Boost",
					"«Нитро»"
				)
				elseif c.h > 1 then "В воздухе нажми " .. key("Trick", "«Трюк»")
				elseif c.form < 4 and f and c.energy >= cost and c.formCd <= 0 then "Нажми " .. key(
					"Evolve",
					"«Форма»"
				) .. "  →  " .. f.name
				elseif c.form == 4 then "Высшая форма! Приём   " .. key(
					"Power",
					"«Приём»"
				)
				elseif c.nitro >= 25 and c.boost <= 0 then "Разгоняйся на прямой   " .. key(
					"Boost",
					"«Нитро»"
				)
				elseif c.powerCd <= 0 and c.energy >= a.cost then a.name .. "   /   " .. key(
					"Power",
					"«Приём»"
				)
				else "В повороте удерживай "
					.. key("Drift", "«Дрифт»")
					.. ", затем отпусти"
		end
		local cue = c.cueTime and session.now - c.cueTime < 0.94 and session.now >= c.cueTime
		chain.TextColor3 = G.color(if cue then K.mint else K.gold)
		chain.Text = if cue
			then pulses[c.cue]
			elseif c.trick then "ВРАЩЕНИЕ"
			elseif c.drifting then "ДРИФТ  +" .. math.floor(c.charge * 100)
			elseif c.draft then "ВОЗДУШНЫЙ КАРМАН"
			elseif c.combo > 1 then "СЕРИЯ   ×" .. c.combo
			elseif c.perfect and session.now < 2 and n < 1 then "ИДЕАЛЬНЫЙ СТАРТ"
			else ""
		updateMap()
	end
end
return Dash
