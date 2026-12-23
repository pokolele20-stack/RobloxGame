--!strict
-- Товары за Robux. id заполняет tools/roblox/products.py после создания товаров.
-- price — цена для создания; игроку показывается цена из GetProductInfoAsync.
local Products = {}

Products.passes = {
	SpeedX2 = { id = 2129217666, price = 299, order = 1, en = "Double training", ru = "2x тренировка", den = "Everyone on the treadmill gets twice as much out of it.", dru = "Питомцы качаются вдвое быстрее. Навсегда." },
	CoinsX2 = { id = 2132671351, price = 249, order = 2, en = "Double coins", ru = "2x монеты", den = "Every run pays twice.", dru = "Вдвое больше монет за каждый заезд." },
	PackLeader = { id = 2130421613, price = 349, order = 3, en = "Two more in the harness", ru = "+2 места в упряжке", den = "Room for two extra pets up front.", dru = "Ещё два питомца тянут твои сани." },
	Vip = { id = 2130655245, price = 399, order = 4, en = "Regular", ru = "Завсегдатай", den = "20% more training and coins, and one free call to Big Bo per run.", dru = "+20% ко всему и один бесплатный зов Большого Бо за заезд." },
	Nests = { id = 2128817509, price = 199, order = 5, en = "Three more nests", ru = "+3 гнезда", den = "Keep six eggs warm at once.", dru = "Высиживай 6 яиц сразу." },
	Magnet = { id = 2128669383, price = 99, order = 6, en = "Big magnet", ru = "Супермагнит", den = "Pulls in coins from half the trail.", dru = "Монеты летят к тебе с половины трассы." },
	Drakkar = { id = 2130001559, price = 299, order = 8, en = "Drakkar", ru = "Драккар", den = "A longship with a serpent up front. Looks only.", dru = "Корабль с головой морского змея. Вид для любых саней." },
	Lucky = { id = 2130211479, price = 249, order = 7, paidModifier = true, en = "Lucky rabbit", ru = "+50% удачи", den = "Rare pets turn up half again as often.", dru = "Выше шанс редких питомцев из любого яйца." },
} :: { [string]: any }

Products.products = {
	StarterPack = { id = 3750423257, price = 99, limit = 1, order = 1, en = "Head start", ru = "Стартовый набор", den = "A Storm Wolf that keeps up with your strongest pet, plus 6 potions. Once per player.", dru = "Грозовой волк, всегда не слабее твоего лучшего зверя, и 6 зелий. Один раз." },
	PhoenixPack = { id = 3750423277, price = 449, limit = 1, order = 1.5, en = "Phoenix", ru = "Набор феникса", den = "Keeps up with your strongest pet. Comes with 20 treats and 3 luck potions.", dru = "Феникс, всегда не слабее твоего лучшего зверя, 20 лакомств и 3 зелья удачи." },
	TrackReroll = { id = 3750423300, price = 99, order = 8, en = "Change the trail", ru = "Сменить трассу", den = "New animals, weather and trader stock for everyone here.", dru = "Новые дикие звери, погода и товары для всего сервера." },
	Lasso = { id = 3750423319, price = 79, order = 92, hidden = true, en = "Lasso", ru = "Лассо", den = "Brings back the animal that got away. If there is nobody left to catch, you get 10 treats.", dru = "Возвращает ушедшего зверя. Если ловить уже некого, придут 10 лакомств." },
	TrainHour = { id = 3750423332, price = 59, order = 2, en = "An hour on the treadmill", ru = "+1 час тренировки", den = "Skip straight to the end of it.", dru = "Час тренировки сразу." },
	CoinsS = { id = 3750423348, price = 49, order = 3, mult = 15, en = "Sock of coins", ru = "Мешок монет", den = "About 15 of your best runs.", dru = "Как 15 твоих лучших заездов." },
	CoinsM = { id = 3750423383, price = 149, order = 4, mult = 60, en = "Bucket of coins", ru = "Сундук монет", den = "About 60 of your best runs.", dru = "Как 60 твоих лучших заездов." },
	CoinsL = { id = 3750423398, price = 399, order = 5, mult = 200, en = "Sled full of coins", ru = "Гора монет", den = "About 200 of your best runs.", dru = "Как 200 твоих лучших заездов." },
	Potions = { id = 3750423418, price = 79, order = 6, en = "Six potions", ru = "Набор зелий", den = "Three for training, three for coins.", dru = "3 зелья скорости и 3 зелья монет." },
	YetiEvent = { id = 3750423435, price = 249, order = 7, en = "Wake the Yeti", ru = "Разбудить йети", den = "Everyone on the server gets a shot at its eggs.", dru = "Запускает событие йети для всего сервера." },
	Pull50 = { id = 3750593633, price = 19, order = 93, hidden = true, en = "The pack pulls", ru = "Стая тянет", den = "Experience of 50 pulls for this pet. Metres stay the same. If nobody is left to grow, you get 2 treats.", dru = "Опыт как за 50 рывков этому зверю. Метры не меняются. Если растить уже некого, придут 2 лакомства." },
	Pull100 = { id = 3750593649, price = 35, order = 94, hidden = true, en = "The Yeti pushes", ru = "Йети толкает", den = "Experience of 100 pulls for this pet, at least one level. Metres stay the same. If nobody is left to grow, you get 2 treats.", dru = "Опыт как за 100 рывков этому зверю, не меньше одного уровня. Метры не меняются. Если растить уже некого, придут 2 лакомства." },
	Revive = { id = 3750423449, price = 19, order = 90, hidden = true, en = "Call Big Bo", ru = "Позвать Бо", den = "", dru = "" },
	SkipHatch = { id = 3750423458, price = 15, order = 91, hidden = true, paidRandom = true, en = "Hatch now", ru = "Открыть сразу", den = "Opens the egg right away. If the nests are empty, you get a speed potion.", dru = "Открывает яйцо сразу. Если гнёзда уже пустые, придёт зелье скорости." },
} :: { [string]: any }

return Products
