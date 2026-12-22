--!strict
-- Товары за Robux. id заполняет tools/roblox/products.py после создания товаров.
-- price — цена для создания; игроку показывается цена из GetProductInfoAsync.
local Products = {}

Products.passes = {
	SpeedX2 = { id = 0, price = 299, icon = "bolt", order = 1, en = "2x Training", ru = "2x тренировка", den = "Pets train twice as fast. Forever.", dru = "Питомцы качаются вдвое быстрее. Навсегда." },
	CoinsX2 = { id = 0, price = 249, icon = "coin", order = 2, en = "2x Coins", ru = "2x монеты", den = "Twice the coins from every run.", dru = "Вдвое больше монет за каждый заезд." },
	PackLeader = { id = 0, price = 349, icon = "paw", order = 3, en = "+2 Team slots", ru = "+2 места в упряжке", den = "Two more pets pull your sled.", dru = "Ещё два питомца тянут твои сани." },
	Vip = { id = 0, price = 399, icon = "vip", order = 4, en = "VIP", ru = "VIP", den = "+20% training and coins, a free escape every run.", dru = "+20% ко всему и бесплатное спасение в заезде." },
	Nests = { id = 0, price = 199, icon = "egg", order = 5, en = "+3 Nests", ru = "+3 гнезда", den = "Hatch 6 eggs at once.", dru = "Высиживай 6 яиц сразу." },
	Magnet = { id = 0, price = 99, icon = "luck", order = 6, en = "Super magnet", ru = "Супермагнит", den = "Coins fly to you from half the track.", dru = "Монеты летят к тебе с половины трассы." },
	Drakkar = { id = 0, price = 299, icon = "crown", order = 8, en = "Drakkar", ru = "Драккар", den = "A sea serpent ship for your team. A look for any sled.", dru = "Корабль с головой морского змея. Вид для любых саней." },
	Lucky = { id = 0, price = 249, icon = "bunny", order = 7, paidModifier = true, en = "+50% Luck", ru = "+50% удачи", den = "Better odds from every egg.", dru = "Выше шанс редких питомцев из любого яйца." },
} :: { [string]: any }

Products.products = {
	StarterPack = { id = 0, price = 99, limit = 1, icon = "chest", order = 1, en = "Starter pack", ru = "Стартовый набор", den = "Storm Wolf that always matches your strongest pet, and 6 potions. One time only.", dru = "Грозовой волк, всегда не слабее твоего лучшего зверя, и 6 зелий. Один раз." },
	PhoenixPack = { id = 0, price = 449, limit = 1, icon = "crown", order = 1.5, en = "Phoenix pack", ru = "Набор феникса", den = "Phoenix that always matches your strongest pet, 20 treats, 3 luck potions.", dru = "Феникс, всегда не слабее твоего лучшего зверя, 20 лакомств и 3 зелья удачи." },
	TrackReroll = { id = 0, price = 99, icon = "clock", order = 8, en = "New track", ru = "Сменить трассу", den = "New wild beasts, weather and goods for the whole server.", dru = "Новые дикие звери, погода и товары для всего сервера." },
	Lasso = { id = 0, price = 79, icon = "paw", order = 92, hidden = true, en = "Lasso", ru = "Лассо", den = "", dru = "" },
	TrainHour = { id = 0, price = 59, icon = "bolt", order = 2, en = "+1 hour of training", ru = "+1 час тренировки", den = "Get an hour of training right now.", dru = "Час тренировки сразу." },
	CoinsS = { id = 0, price = 49, icon = "coin", order = 3, mult = 15, en = "Coin bag", ru = "Мешок монет", den = "Like 15 of your best runs.", dru = "Как 15 твоих лучших заездов." },
	CoinsM = { id = 0, price = 149, icon = "coin", order = 4, mult = 60, en = "Coin chest", ru = "Сундук монет", den = "Like 60 of your best runs.", dru = "Как 60 твоих лучших заездов." },
	CoinsL = { id = 0, price = 399, icon = "coin", order = 5, mult = 200, en = "Coin mountain", ru = "Гора монет", den = "Like 200 of your best runs.", dru = "Как 200 твоих лучших заездов." },
	Potions = { id = 0, price = 79, icon = "clock", order = 6, en = "Potion set", ru = "Набор зелий", den = "3 speed and 3 coin potions.", dru = "3 зелья скорости и 3 зелья монет." },
	YetiEvent = { id = 0, price = 249, icon = "crown", order = 7, en = "Wake the Yeti", ru = "Разбудить йети", den = "Starts the Yeti event for the whole server.", dru = "Запускает событие йети для всего сервера." },
	Revive = { id = 0, price = 19, icon = "bolt", order = 90, hidden = true, en = "Escape!", ru = "Спастись!", den = "", dru = "" },
	SkipHatch = { id = 0, price = 15, icon = "egg", order = 91, hidden = true, paidRandom = true, en = "Hatch now", ru = "Открыть сразу", den = "", dru = "" },
} :: { [string]: any }

return Products
