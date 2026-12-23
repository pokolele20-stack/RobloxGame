--!strict
-- Коды и выключатель мер. Файл лежит в ServerStorage, клиент его не видит, но репозиторий открыт: код известен всем с момента коммита.
-- Новый код добавлять в день объявления или ставить ему startsAt.
local function item(id: string, count: number)
	return { kind = "item", item = id, count = count }
end
return {
	Watch = { punish = true }, -- false: сторож только пишет в журнал, без выходов и банов
	Codes = {
		codes = {
			SLED = { reward = { kind = "bundle", rewards = { item("potion_speed", 2), item("egg_pine", 1) } } },
			YETI = { reward = { kind = "bundle", rewards = { item("potion_coins", 2), item("potion_luck", 1) } } },
			RUN = { reward = item("egg_crystal", 1) },
		},
	},
}
