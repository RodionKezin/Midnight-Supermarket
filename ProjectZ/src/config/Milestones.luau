-- Stable identifiers double as title keys. Quantities are derived from the profile, never from the UI.
local list, byId = {}, {}
local function badge(id, title, goal, stat, threshold, reward)
	local entry = { id = id, title = title, goal = goal, stat = stat, threshold = threshold, reward = reward }
	assert(not byId[id])
	byId[id] = entry
	table.insert(list, entry)
end

badge("Start", "Пилот", "Финишируй в гонке", "races", 1, { coins = 80, crystals = 2 })
badge("Team", "Напарник", "Достигни доверия 5", "trust", 5, { seals = 1 })
badge("Medal", "Лауреат", "Займи место в тройке", "podiums", 1, { tokens = 2 })
badge(
	"Pole",
	"Чемпион",
	"Выиграй гонку с соперниками",
	"wins",
	1,
	{ tokens = 3, coins = 100 }
)
badge("Meter", "Молния", "Угадай момент старта трижды", "perfect", 3, { parts = 6 })
badge("Dancer", "Танцор", "Проведи 15 секунд в дрифте", "drift", 15, { parts = 6 })
badge("Spark", "Разряд", "Собери 12 ячеек", "cells", 12, { crystals = 2 })
badge(
	"Chain",
	"Комета",
	"Собери серию из трёх ускорений",
	"combo",
	3,
	{ coins = 130 }
)
badge("Air", "Акробат", "Выполни три трюка с посадкой", "stunts", 3, { parts = 7 })
badge(
	"Detour",
	"Проводник",
	"Используй три развилки",
	"branches",
	3,
	{ crystals = 3 }
)
badge("Calm", "Штурман", "Пройди 12 чистых поворотов", "clean", 12, { coins = 120 })
badge("Parry", "Контрудар", "Отрази атаку", "blocks", 1, { tokens = 2 })
badge(
	"Shift",
	"Метаморф",
	"Выполни пять превращений",
	"evolutions",
	5,
	{ seals = 1 }
)
badge("Echo", "Хранитель Z", "Открой четвёртую форму", "awakened", 1, { tokens = 5 })
badge("Forge", "Инженер", "Улучши двигатель", "upgrades", 1, { parts = 5 })
badge("Paint", "Стилист", "Собери три предмета стиля", "style", 3, { coins = 175 })
badge(
	"Flock",
	"Укротитель",
	"Собери трёх напарников",
	"companions",
	3,
	{ seals = 2 }
)
badge("World", "Картограф", "Отыщи четыре руны", "runes", 4, { tokens = 4, seals = 2 })
badge("Student", "Выпускник", "Заверши первую главу", "quests", 8, { crystals = 3 })
badge("Story", "Страж врат", "Заверши «Рубеж»", "quests", 16, { tokens = 7 })
badge(
	"Tour",
	"Странник",
	"Финишируй на четырёх трассах",
	"tracks",
	4,
	{ seals = 2 }
)
badge(
	"Solo",
	"Хронометрист",
	"Закончи заезд на время",
	"times",
	1,
	{ crystals = 3 }
)
badge("League", "Спортсмен", "Финишируй в лиге трижды", "league", 3, { tokens = 4 })
badge("Pair", "Капитан", "Победи в командном заезде", "teamWins", 1, { tokens = 5 })
return { list = list, byId = byId }
