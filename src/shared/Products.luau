--!strict
-- Товары за Robux. id заполняет tools/roblox/products.py после создания товаров.
-- price — цена для создания; игроку показывается цена из GetProductInfoAsync.
local Products = {}

Products.passes = {
	SpeedX2 = { id = 0, price = 299, icon = "bolt", order = 1, en = "Double training", ru = "2x тренировка", den = "Everyone on the treadmill gets twice as much out of it.", dru = "Питомцы качаются вдвое быстрее. Навсегда." },
	CoinsX2 = { id = 0, price = 249, icon = "coin", order = 2, en = "Double coins", ru = "2x монеты", den = "Every run pays twice.", dru = "Вдвое больше монет за каждый заезд." },
	PackLeader = { id = 0, price = 349, icon = "paw", order = 3, en = "Two more in the harness", ru = "+2 места в упряжке", den = "Room for two extra pets up front.", dru = "Ещё два питомца тянут твои сани." },
	Vip = { id = 0, price = 399, icon = "vip", order = 4, en = "Regular", ru = "Завсегдатай", den = "20% more training and coins, and one free getaway per run.", dru = "+20% ко всему и бесплатное спасение в заезде." },
	Nests = { id = 0, price = 199, icon = "egg", order = 5, en = "Three more nests", ru = "+3 гнезда", den = "Keep six eggs warm at once.", dru = "Высиживай 6 яиц сразу." },
	Magnet = { id = 0, price = 99, icon = "luck", order = 6, en = "Big magnet", ru = "Супермагнит", den = "Pulls in coins from half the trail.", dru = "Монеты летят к тебе с половины трассы." },
	Drakkar = { id = 0, price = 299, icon = "crown", order = 8, en = "Drakkar", ru = "Драккар", den = "A longship with a serpent up front. Looks only.", dru = "Корабль с головой морского змея. Вид для любых саней." },
	Lucky = { id = 0, price = 249, icon = "bunny", order = 7, paidModifier = true, en = "Lucky rabbit", ru = "+50% удачи", den = "Rare pets turn up half again as often.", dru = "Выше шанс редких питомцев из любого яйца." },
} :: { [string]: any }

Products.products = {
	StarterPack = { id = 0, price = 99, limit = 1, icon = "chest", order = 1, en = "Head start", ru = "Стартовый набор", den = "A Storm Wolf that keeps up with your strongest pet, plus 6 potions. Once per player.", dru = "Грозовой волк, всегда не слабее твоего лучшего зверя, и 6 зелий. Один раз." },
	PhoenixPack = { id = 0, price = 449, limit = 1, icon = "crown", order = 1.5, en = "Phoenix", ru = "Набор феникса", den = "Keeps up with your strongest pet. Comes with 20 treats and 3 luck potions.", dru = "Феникс, всегда не слабее твоего лучшего зверя, 20 лакомств и 3 зелья удачи." },
	TrackReroll = { id = 0, price = 99, icon = "clock", order = 8, en = "Change the trail", ru = "Сменить трассу", den = "New animals, weather and trader stock for everyone here.", dru = "Новые дикие звери, погода и товары для всего сервера." },
	Lasso = { id = 0, price = 79, icon = "paw", order = 92, hidden = true, en = "Lasso", ru = "Лассо", den = "", dru = "" },
	TrainHour = { id = 0, price = 59, icon = "bolt", order = 2, en = "An hour on the treadmill", ru = "+1 час тренировки", den = "Skip straight to the end of it.", dru = "Час тренировки сразу." },
	CoinsS = { id = 0, price = 49, icon = "coin", order = 3, mult = 15, en = "Sock of coins", ru = "Мешок монет", den = "About 15 of your best runs.", dru = "Как 15 твоих лучших заездов." },
	CoinsM = { id = 0, price = 149, icon = "coin", order = 4, mult = 60, en = "Bucket of coins", ru = "Сундук монет", den = "About 60 of your best runs.", dru = "Как 60 твоих лучших заездов." },
	CoinsL = { id = 0, price = 399, icon = "coin", order = 5, mult = 200, en = "Sled full of coins", ru = "Гора монет", den = "About 200 of your best runs.", dru = "Как 200 твоих лучших заездов." },
	Potions = { id = 0, price = 79, icon = "clock", order = 6, en = "Six potions", ru = "Набор зелий", den = "Three for training, three for coins.", dru = "3 зелья скорости и 3 зелья монет." },
	YetiEvent = { id = 0, price = 249, icon = "crown", order = 7, en = "Wake the Yeti", ru = "Разбудить йети", den = "Everyone on the server gets a shot at its eggs.", dru = "Запускает событие йети для всего сервера." },
	Revive = { id = 0, price = 19, icon = "bolt", order = 90, hidden = true, en = "Slip away", ru = "Спастись!", den = "", dru = "" },
	SkipHatch = { id = 0, price = 15, icon = "egg", order = 91, hidden = true, paidRandom = true, en = "Hatch now", ru = "Открыть сразу", den = "", dru = "" },
} :: { [string]: any }

return Products
