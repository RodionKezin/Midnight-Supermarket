local list = {
	{
		id = "Cup",
		name = "Гран-при",
		goal = "Два круга. Первым пересечь финиш.",
		laps = 2,
		grid = 6,
	},
	{
		id = "Teams",
		name = "Две команды",
		goal = "Синие против золотых. Решают очки всей команды.",
		laps = 2,
		grid = 6,
	},
	{
		id = "Knockout",
		name = "На выбывание",
		goal = "Каждые 16 секунд последний выбывает. Успей финишировать.",
		laps = 3,
		grid = 6,
	},
	{
		id = "Drift",
		name = "Школа дрифта",
		goal = "Набери больше очков за заносы и трюки. Нужно финишировать.",
		laps = 2,
		grid = 5,
	},
	{
		id = "Ranked",
		name = "Рейтинг",
		goal = "От двух игроков. Без ИИ. Общий предел форм и равные параметры.",
		laps = 2,
		grid = 2,
		ranked = true,
	},
	{
		id = "Time",
		name = "На время",
		goal = "Один на трассе. Улучши личный рекорд.",
		laps = 1,
		grid = 1,
		solo = true,
	},
	{
		id = "Private",
		name = "Своя гонка",
		goal = "Пригласи других пилотов этого сервера. Без рейтинга.",
		laps = 2,
		grid = 2,
		private = true,
	},
}
local byId = {}
for _, spec in list do
	byId[spec.id] = spec
end
local function division(rating)
	if rating >= 1600 then
		return "Созвездие"
	elseif rating >= 1325 then
		return "Золото"
	elseif rating >= 1100 then
		return "Серебро"
	end
	return "Бронза"
end
return { list = list, byId = byId, division = division }
