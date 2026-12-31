-- All choices and puzzle input are opaque IDs. Only the server changes the journal.
local chapters = { "Начало легенды", "Академия гонщиков" }
local list = {
	{
		id = "Vow",
		chapter = 1,
		name = "Тишина на старте",
		site = "Academy",
		npc = "Veya",
		kind = "choice",
		goal = "Поговори с Веей на ступенях Академии.",
		lines = {
			"Слышишь? Башня молчит ровно сто лет. Когда-то от её звона карты меняли форму на ходу.",
			"Сегодня твой напарник обернулся первым. Как узнаешь, что пора ускоряться?",
		},
		options = {
			{ "Listen", "Прислушаюсь к нему" },
			{ "Lead", "Покажу ему траекторию" },
		},
		replies = {
			Listen = "Тогда запомни паузу перед его вдохом. Это и есть старт.",
			Lead = "Хорошо. Только смотри в зеркала. У напарника тоже есть план.",
		},
	},
	{
		id = "Spark",
		chapter = 1,
		name = "Чуть раньше гонга",
		site = "Academy",
		npc = "Veya",
		kind = "race",
		goal = "Закончи учебный круг и хотя бы раз включи нитро.",
		lines = {
			"Газ, затем прямая. На ней включи нитро. Догонишь инструктора — он угостит тебя булочкой.",
		},
		mode = "Tutorial",
		course = "Crown",
		laps = 1,
		bots = 1,
		level = 0.56,
		metric = "boosts",
		target = 1,
		endLine = "Двигатель затих. Где-то под площадью колокол ответил одним коротким ударом.",
	},
	{
		id = "Washers",
		chapter = 1,
		name = "Три медные луны",
		site = "Workshop",
		npc = "Kito",
		kind = "gather",
		goal = "Собери шайбы у мастерской, в саду и на площади.",
		lines = {
			"Их легко узнать. Вместо резьбы — крошечная карта города. Кито не шутил.",
		},
		stops = { "Workshop", "Orchard", "Fountain" },
		endLine = "На обороте собранного диска видна башня без стрелок.",
	},
	{
		id = "Parcel",
		chapter = 1,
		name = "Письмо без печати",
		site = "Workshop",
		npc = "Kito",
		kind = "route",
		goal = "Забери диск у Кито и отнеси Иве в обсерваторию.",
		lines = {
			"Не тряси коробку. Если она начнёт петь, подхватывай второй голос.",
		},
		stops = { "Workshop", "Archive" },
		scripts = { "Запаковать диск", "Передать Иве" },
		endLine = "Диск поворачивается сам. В обсерватории загораются три линзы.",
	},
	{
		id = "Lenses",
		chapter = 1,
		name = "Карта на стекле",
		site = "Archive",
		npc = "Iva",
		kind = "puzzle",
		goal = "Настрой линзы по записи Ивы.",
		lines = {
			"Над полем всходит солнце. Потом река видит своё отражение. Последней просыпается трава.",
		},
		buttons = { { "Leaf", "Лист" }, { "Sun", "Солнце" }, { "Wave", "Волна" } },
		code = { "Sun", "Wave", "Leaf" },
		endLine = "По стеклу проносится огненный силуэт. Ива возвращает тебе ядро Mega.",
	},
	{
		id = "Sideslip",
		chapter = 1,
		name = "Почерк Руно",
		site = "Stadium",
		npc = "Runo",
		kind = "race",
		goal = "Набери 2 секунды дрифта и закончи круг.",
		lines = {
			"На прямой все смелые. Держи дрифт с поворотом, потом отпусти. Считай вслух, я проверю.",
		},
		course = "Canals",
		metric = "drift",
		target = 2,
		laps = 1,
		bots = 1,
		champion = "Руно",
		level = 0.72,
	},
	{
		id = "Whisper",
		chapter = 1,
		name = "Лишняя тень",
		site = "Vault",
		npc = "Mist",
		kind = "choice",
		goal = "Найди незнакомца у арки ордена.",
		lines = {
			"У каждого на этом фото своя тень. У чемпиона две. Вторая возникает за миг до превращения.",
			"Кому отнесёшь снимок? Решай быстро. У меня всего одна копия.",
		},
		options = { { "Tell", "Отдам Руно" }, { "Hide", "Изучу с Ивой" } },
		replies = {
			Tell = "Руно вертит снимок на свету. Странно. Это же его дед.",
			Hide = "Под линзой Ивы проступает надпись. Ищите нас там, где шумит вода.",
		},
	},
	{
		id = "Cup",
		chapter = 1,
		name = "Последний звонок",
		site = "Stadium",
		npc = "Runo",
		kind = "race",
		goal = "На отборе Академии финишируй в первой тройке.",
		lines = {
			"Семейная легенда или фокус с тенями? Давай выясним на трассе. Только не потеряй диск.",
		},
		course = "Crown",
		metric = "place",
		target = 3,
		bots = 3,
		champion = "Руно",
		level = 0.66,
		laps = 2,
		endLine = "На финише рядом с картом появляется вторая тень. На воротах Академии вспыхивает забытый знак Z.",
	},
	{
		id = "Oath",
		chapter = 2,
		name = "Два места в команде",
		site = "Academy",
		npc = "Veya",
		kind = "choice",
		goal = "Выбери специализацию у Веи. Это определит следующий экзамен.",
		lines = {
			"Отныне вы с напарником — курсанты. Сначала выбери упражнение для пары. На второй курс без него не переведу.",
		},
		options = { { "Field", "Поиск зарядов" }, { "Slip", "Езда за лидером" } },
		replies = {
			Field = "Проходи через золотые кольца. Я буду считать.",
			Slip = "Держись в паре корпусов за другим пилотом и копи тягу.",
		},
	},
	{
		id = "Relay",
		chapter = 2,
		name = "Обмен импульсом",
		site = "Stadium",
		npc = "Runo",
		kind = "race",
		goal = "Пройди экзамен пары.",
		lines = {
			"Я не стану поддаваться. Если что, моя любимая полоса — средняя. Считай это подсказкой.",
		},
		course = "Canals",
		metric = "cells",
		target = 2,
		bots = 4,
		level = 0.83,
		laps = 2,
	},
	{
		id = "Signal",
		chapter = 2,
		name = "Курьер на крыше",
		site = "Fountain",
		npc = "Nil",
		kind = "route",
		goal = "Восстанови маршрут посылки от площади через вокзал к арке.",
		lines = {
			"Я перелетел через ограду вместе с почтой! След ведёт к вокзалу. На самой тяжёлой коробке знак Z.",
		},
		stops = { "Fountain", "Station", "Vault" },
		scripts = { "Взять накладную", "Сверить бирку", "Открыть тайник" },
		endLine = "В посылке нет ни письма, ни адреса. Лишь второй ключ с отпечатком лапы.",
	},
	{
		id = "Twins",
		chapter = 2,
		name = "Двойное зажигание",
		site = "Academy",
		npc = "Veya",
		kind = "race",
		goal = "Вызови Mega, примени приём в этой форме и финишируй.",
		lines = {
			"Подай энергию в ключ. Когда колёса разойдутся, используй новый приём. Слышишь второй голос?",
		},
		course = "Hollow",
		metric = "megaPowers",
		target = 1,
		bots = 2,
		laps = 2,
		level = 0.75,
		endLine = "Под ключом тает сургуч. Открыт чертёж Giga. На нём стоит клеймо огненной кузницы.",
	},
	{
		id = "Mail",
		chapter = 2,
		name = "Билет к огню",
		site = "Station",
		npc = "Nil",
		kind = "route",
		goal = "Возьми билет, переедь на Рубеж и отнеси ключ в кузницу.",
		lines = {
			"Первый поезд за перевал. Ключ поближе к сердцу. Отдай его, когда огонь станет белым.",
		},
		stops = { "Station", "Landing", "Forge" },
		scripts = { "Взять билет", "Отметить прибытие", "Вставить ключ" },
	},
	{
		id = "Anvil",
		chapter = 2,
		name = "Голос наковальни",
		site = "Forge",
		npc = "Iva",
		kind = "puzzle",
		goal = "Повтори четыре удара кузницы в нужном порядке.",
		lines = {
			"Сначала бьёт молот. За ним вспыхивает искра. Снова молот. Потом опусти заготовку в воду.",
		},
		buttons = { { "Spark", "Искра" }, { "Water", "Вода" }, { "Hammer", "Молот" } },
		code = { "Hammer", "Spark", "Hammer", "Water" },
		endLine = "Клеймо дрожит на металле. В отражении видно арену чемпиона Рубежа.",
	},
	{
		id = "Ash",
		chapter = 2,
		name = "Заезд по краю",
		site = "Crater",
		npc = "Rei",
		kind = "race",
		goal = "Обойди Рэя в дуэли у кратера.",
		lines = {
			"Я видел, как исчезли хранители. Башня спасла город, но закрылась изнутри.",
			"Хочешь ответ? Обойди меня, и мы вместе разбудим сторожа.",
		},
		course = "Ember",
		metric = "place",
		target = 1,
		bots = 1,
		laps = 2,
		level = 0.72,
		champion = "Рэй",
		endLine = "За финишной чертой Рэй распахивает ворота. На камне шевелится тень твоего напарника.",
	},
	{
		id = "Door",
		chapter = 2,
		name = "Тень, которая ждала",
		site = "Shrine",
		npc = "Orr",
		kind = "choice",
		goal = "Дойди до печати Z. Дай хранителю ответ.",
		lines = {
			"Мы не исчезли. Каждый из нас стал второй тенью своего напарника. Эту форму называли Z.",
			"Научиться ей можно только вместе. Кого позовёшь на следующее испытание?",
		},
		options = { { "Together", "Всю Академию" }, { "Duo", "Своего напарника" } },
		replies = {
			Together = "Над городом загораются сотни ответных огней. Башня опять считает круги.",
			Duo = "Лапа ложится на ключ. Сквозь камень слышно биение двух сердец в одном ритме.",
		},
		endLine = "Академия пройдена. Твоё личное испытание Z ждёт в меню заездов.",
	},
}
local byId = {}
for i, q in list do
	q.index = i
	byId[q.id] = q
end
local Chapters = { list = list, byId = byId, names = chapters }
function Chapters.current(p)
	local q = list[p.story.step]
	if not q then
		return nil
	end
	if q.id == "Relay" and p.story.flags.Slip then
		q = table.clone(q)
		q.goal, q.metric, q.target =
			"Продержись в слипстриме 1 секунду и финишируй.", "slip", 1
	elseif q.id == "Relay" then
		q = table.clone(q)
		q.goal = "Собери два заряда в золотых кольцах и финишируй."
	end
	return q
end
function Chapters.target(q, p)
	if q.kind == "route" then
		return q.stops[p.story.progress + 1]
	end
	if q.kind == "gather" then
		for _, id in q.stops do
			if not p.story.flags[q.id .. "_" .. id] then
				return id
			end
		end
	end
	return q.site
end
return Chapters
