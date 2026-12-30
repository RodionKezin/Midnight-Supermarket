local Shared = game.ReplicatedStorage.Shared
local Store = require(Shared.Store)
local A = require(Shared.Assignments)
local Story = require(Shared.Story)
local Input = game:GetService("UserInputService")
local Hud = {}
function Hud.clock(s, now)
	local time = Store.time(s, now)
	if s.phase == "intro" then
		return time, Story.weather[s.weather].title
	end
	if s.phase == "closing" then
		local left = math.max(0, math.ceil(math.min(s.deciding or math.huge, s.finish - 14) - now))
		return time, "Решение через " .. left .. " с"
	end
	return time, if s.team > 1 then "На смене   " .. s.team else ""
end
function Hud.guide(s, w)
	if s.phase == "intro" then
		if Input.TouchEnabled then
			return "Поверните камеру пальцем и отметьтесь у часов."
		end
		return "Посмотрите на часы и отметьте приход."
	end
	if s.phase == "closing" then
		if w.vote then
			return "Голос принят. Изменить можно по рации."
		end
		return "Решите по рации, как закончить смену."
	end
	if w.carry then
		return A.carry(w)
	end
	if s.power then
		return "Резервное питание · щит в POWER"
	end
	for _, c in s.customers do
		if c.mode == "till" and not c.owner then
			return "Касса 0" .. c.lane .. " · встаньте со стороны окна"
		end
	end
	local e = s.incident
	if e and e.examined then
		return "Рация · передать или сохранить запись?"
	end
	if s.carbon and not s.clues.stub then
		return "Заберите копию чека справа на кассе 01."
	end
	if s.trace and not Story.recognized(s) then
		return "Камера 04 · найдите CCTV за залом"
	end
	if Story.recognized(s) and s.trace and not s.beacon then
		return "Зажгите номер 17 справа от входа."
	end
	for _, c in s.customers do
		if c.mode == "empty" then
			return "В STOCK нужна коробка · " .. Store.departments[c.dept].name
		end
		if c.mode == "ask" then
			return "Помогите Эду · " .. Store.departments[c.dept].name
		end
	end
	if s.jobs[1] then
		return A.notes[s.jobs[1]]
	end
	if not s.carbon then
		return "Из STAFF направо к SALES FLOOR. Кассы у витрины."
	end
	if not s.clues.archive and s.saved > 0 then
		return "Загляните в папку в OFFICE."
	end
	return "Рация · журнал, поручения и план магазина"
end

local function valid(line, s)
	if not line then
		return false
	end
	local ctx = line.context
	if not ctx then
		return true
	end
	if not s then
		return false
	end
	if ctx.incident then
		local e = s.incident
		return e and e.key == ctx.incident and not (ctx.unread and e.examined)
	end
	if ctx.customer then
		for _, c in s.customers do
			if c.id == ctx.customer then
				return c.mode == "till" and not c.owner
			end
		end
		return false
	end
	if ctx.job then
		return A.isOpen(s, ctx.job)
	end
	return true
end
function Hud.notify(app, now)
	if app.audioInfo then
		local output = app.sound.output:route("scan")
		local name = if output == "studio"
			then "Studio"
			elseif output == "files" then "Записи"
			else "Roblox"
		app.audioInfo.Text = "Авто   ·   " .. name .. "   ↔"
	end
	if app.testLabel then
		app.testLabel.Text = if app.options.foley == 0
			then "Включить и проверить"
			elseif app.sound.audition then "Проверка…"
			else "Проверить звук"
	end
	local normal = app.mode == "play"
		or app.mode == "video"
		or app.mode == "cash"
		or app.mode == "receipt"
		or app.mode == "brief"
		or app.mode == "title"
	if app.advice and now >= (app.resetAdvice or 0) then
		app.advice.Text = app.defaultAdvice
	end
	if not normal then
		return
	end
	if app.nextLine <= now or not valid(app.current, app.state) then
		repeat
			app.current = table.remove(app.mail, 1)
		until not app.current or valid(app.current, app.state)
		if app.current then
			app.nextLine = now + math.clamp(utf8.len(app.current.text) * 0.06, 2.5, 6)
			app.ui:reveal(app.toast)
		end
	end
	local text, speaker
	if app.current then
		text, speaker = app.current.text, app.current.by
	elseif app.effect and app.options.captions and app.mode == "play" and app.effect.untilTime > now then
		text = "[" .. app.effect.text .. "]"
	end
	app.toast.Visible = text ~= nil
	if text then
		local named = speaker ~= nil and speaker ~= ""
		app.speaker.Visible = named
		app.speaker.Text = speaker or ""
		local message = app.message
		local y = if named then 23 else 5
		message.Position = UDim2.fromOffset(message.Position.X.Offset, y)
		message.Size = UDim2.fromOffset(message.Size.X.Offset, app.toast.Size.Y.Offset - y - 5)
		message.Text = text
	end
end

return Hud
