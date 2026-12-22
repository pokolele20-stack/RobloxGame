--!strict
-- Коды. Файл лежит в ServerStorage, клиент его не видит.
local function item(id: string, count: number)
	return { kind = "item", item = id, count = count }
end
return {
	Codes = {
		codes = {
			SLED = { reward = { kind = "bundle", rewards = { item("potion_speed", 2), item("egg_pine", 1) } } },
			YETI = { reward = { kind = "bundle", rewards = { item("potion_coins", 2), item("potion_luck", 1) } } },
			RUN = { reward = item("egg_crystal", 1) },
		},
	},
}
