--!strict
-- Настройки модулей LihFolk: валюта, предметы-стопки, магазин, товары, ежедневная награда, таблицы.
-- id товаров берутся из Products (0 = товар ещё не создан в Roblox, кнопка отвечает «скоро»).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Eggs = require(Shared:WaitForChild("Eggs"))
local Products = require(Shared:WaitForChild("Products"))

local Config = {}

Config.PlayerData = { storeName = "Sled_v1", schemaVersion = 1 }
Config.Currency = {
	currencies = { Coins = { start = 0, paid = false, leaderstat = false, max = 1e15 } },
	maxMultiplier = 100000,
}

local items: { [string]: any } = {
	potion_speed = { name = "Speed Potion", stackable = true, maxStack = 999 },
	potion_coins = { name = "Coin Potion", stackable = true, maxStack = 999 },
	treat = { name = "Treat", stackable = true, maxStack = 9999 },
	tuft = { name = "Yeti Tuft", stackable = true, maxStack = 999 },
	potion_luck = { name = "Luck Potion", stackable = true, maxStack = 999 },
}
for id, egg in Eggs.eggs do
	items[id] = { name = egg.en, stackable = true, maxStack = 999 }
end
Config.Inventory = { uniqueCapacity = 1, maxEquipped = 0, items = items }

Config.Shop = { items = {}, passes = {} :: { [string]: any } }
for key, pass in Products.passes do
	Config.Shop.passes[key] = { id = pass.id, paidModifier = pass.paidModifier }
end
Config.Receipts = { products = {} :: { [string]: any } }
for key, product in Products.products do
	Config.Receipts.products[key] = { id = product.id, custom = key, limit = product.limit, paidRandom = product.paidRandom }
end

local function item(id: string, count: number)
	return { kind = "item", item = id, count = count }
end
Config.Daily = {
	resetOffsetHours = 0,
	track = {
		item("potion_speed", 1),
		item("egg_pine", 1),
		item("potion_coins", 2),
		item("egg_crystal", 1),
		item("potion_luck", 1),
		item("egg_desert", 2),
		{ kind = "bundle", rewards = { item("egg_yeti", 1), item("potion_speed", 3) } },
	},
}

Config.Leaderboard = {
	writeSeconds = 120,
	refreshSeconds = 120,
	-- v2: в прежних таблицах могли остаться подделанные расстояния. v3: с 25.12.2026 миры длиннее, старые метры с новыми не сравнить.
	boards = {
		Best = { storeName = "LB_Best_v3", period = "all", topN = 50 },
		Rebirths = { storeName = "LB_Rebirths_v1", period = "all", topN = 50 },
		Donate = { storeName = "LB_Donate_v1", period = "all", topN = 50 }, -- сколько Robux потрачено в игре (Store.spent)
		Wins = { storeName = "LB_Wins_v1", period = "weekly", topN = 50 }, -- гонки вдвоём
		Week = { storeName = "LB_Week_v3", period = "weekly", topN = 50 },
	} :: { [string]: any },
}

return Config
