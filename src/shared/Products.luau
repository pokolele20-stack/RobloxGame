--!strict
-- Товары за Robux. id заполняет tools/roblox/products.py после создания товаров.
-- price — цена для создания; игроку показывается цена из GetProductInfoAsync.
local Products = {}

Products.passes = {
	SpeedX2 = { id = 2129217666, price = 299, order = 1, en = "2x Speed", ru = "2x скорость", den = "Your speed grows 2x faster. Forever.", dru = "Скорость растёт в 2 раза быстрее. Навсегда." },
	CoinsX2 = { id = 2132671351, price = 249, order = 2, en = "2x Coins", ru = "2x монеты", den = "Get 2x coins from every race. Forever.", dru = "В 2 раза больше монет за каждый заезд. Навсегда." },
	PackLeader = { id = 2130421613, price = 349, order = 3, en = "+2 Pets", ru = "+2 питомца", den = "Put 2 more pets in your team. Forever.", dru = "Ещё 2 питомца в команде. Навсегда." },
	Vip = { id = 2130655245, price = 399, order = 4, en = "VIP", ru = "VIP", den = "+20% speed and coins, and 1 free call to Big Bo every race. Forever.", dru = "+20% скорости и монет и 1 бесплатный зов Бо за заезд. Навсегда." },
	Nests = { id = 2128817509, price = 199, order = 5, en = "+3 Nests", ru = "+3 гнезда", den = "Open 6 eggs at once. Forever.", dru = "Открывай 6 яиц сразу. Навсегда." },
	Magnet = { id = 2128669383, price = 99, order = 6, en = "Big Magnet", ru = "Большой магнит", den = "Grabs coins from half the track. Forever.", dru = "Тянет монеты с половины трассы. Навсегда." },
	Drakkar = { id = 2130001559, price = 299, order = 8, en = "Dragon Sled", ru = "Сани-дракон", den = "A dragon skin for your sled. It does not make you faster.", dru = "Скин дракона для твоих саней. Скорость не меняет." },
	Lucky = { id = 2130211479, price = 249, order = 7, paidModifier = true, en = "+50% Luck", ru = "+50% удачи", den = "You get rare pets from eggs 1.5x more often. Forever.", dru = "Редкие питомцы выпадают из яиц в 1,5 раза чаще. Навсегда." },
} :: { [string]: any }

Products.products = {
	StarterPack = { id = 3750423257, price = 99, limit = 1, order = 1, en = "Starter Pack", ru = "Стартовый набор", den = "Hoop Cobra at level 10, 1 hour of speed, coins for 15 races and 6 potions. Nitro lasts 1 second longer, and obstacles smashed on nitro give coins. One per player.", dru = "Кобра-колесо 10 уровня, час скорости, монеты за 15 заездов и 6 зелий. Рывок на секунду дольше, снесённое на нём даёт монеты. Можно купить один раз." },
	PhoenixPack = { id = 3750423277, price = 449, limit = 1, order = 1.5, en = "Bull Pack", ru = "Набор быка", den = "Shatter Bull at level 20, 1 hour of speed, coins for 60 races, 6 potions and 20 treats. The bull is always your strongest pet and can smash an obstacle every 12 seconds. One per player.", dru = "Бык-осколок 20 уровня, час скорости, монеты за 60 заездов, 6 зелий и 20 вкусняшек. Бык всегда сильнейший в команде и раз в 12 секунд может снести преграду. Можно купить один раз." },
	-- Первым count покупателям по price, потом тот же набор продаётся товаром late. Счёт общий на все серверы: server/Game/Scarce.
	DomePack = { id = 3757188161, price = 999, count = 20, late = "DomeLate", limit = 1, order = 1.6, en = "Dome Pack", ru = "Набор купола", den = "Dome Ceratops at level 20, 2 hours of speed, coins for 120 races, 10 potions and 40 treats. It is 25% stronger than your best pet. Every 20 seconds, when an obstacle is ahead, it covers your sled with a dome for 4 seconds, and obstacles smash against it. One per player.", dru = "Трицератопс-купол 20 уровня, 2 часа скорости, монеты за 120 заездов, 10 зелий и 40 вкусняшек. Он на 25% сильнее лучшего питомца в команде. Раз в 20 секунд, когда впереди преграда, он на 4 секунды закрывает сани куполом, и преграды разбиваются об него. Один на игрока." },
	DomeLate = { id = 3757192036, price = 2999, hidden = true, limit = 1, order = 1.6, en = "Dome Pack Regular", ru = "Набор купола, обычная цена", den = "Dome Ceratops at level 20, 2 hours of speed, coins for 120 races, 10 potions and 40 treats. It is 25% stronger than your best pet. Every 20 seconds, when an obstacle is ahead, it covers your sled with a dome for 4 seconds, and obstacles smash against it. One per player.", dru = "Трицератопс-купол 20 уровня, 2 часа скорости, монеты за 120 заездов, 10 зелий и 40 вкусняшек. Он на 25% сильнее лучшего питомца в команде. Раз в 20 секунд, когда впереди преграда, он на 4 секунды закрывает сани куполом, и преграды разбиваются об него. Один на игрока." },
	TrackReroll = { id = 3750423300, price = 99, order = 8, paidRandom = true, en = "New Track", ru = "Новая трасса", den = "New wild pets, weather and trader items for the whole server.", dru = "Новые дикие звери, погода и товары торговца для всего сервера." },
	Lasso = { id = 3750423319, price = 79, order = 92, hidden = true, en = "Catch It", ru = "Поймать", den = "Catches the wild pet that got away. If there is no pet to catch, you get 10 treats.", dru = "Ловит зверя, который сбежал. Если ловить некого, получишь 10 вкусняшек." },
	TrainHour = { id = 3750423332, price = 59, order = 2, en = "1 Hour of Speed", ru = "Скорость за 1 час", den = "All the speed from 1 hour of training, right now.", dru = "Вся скорость за час тренировки, сразу." },
	CoinsS = { id = 3750423348, price = 49, order = 3, mult = 15, en = "Small Coin Pack", ru = "Немного монет", den = "Same as 15 of your best races.", dru = "Как за 15 твоих лучших заездов." },
	CoinsM = { id = 3750423383, price = 149, order = 4, mult = 60, en = "Big Coin Pack", ru = "Много монет", den = "Same as 60 of your best races.", dru = "Как за 60 твоих лучших заездов." },
	CoinsL = { id = 3750423398, price = 399, order = 5, mult = 200, en = "Huge Coin Pack", ru = "Гора монет", den = "Same as 200 of your best races.", dru = "Как за 200 твоих лучших заездов." },
	Potions = { id = 3750423418, price = 79, order = 6, en = "6 Potions", ru = "6 зелий", den = "3 speed potions and 3 coin potions.", dru = "3 зелья скорости и 3 зелья монет." },
	YetiEvent = { id = 3750423435, price = 249, order = 7, paidRandom = true, en = "Wake the Yeti", ru = "Разбудить йети", den = "Everyone on the server can earn a bonus egg. From Desert on it is a Yeti Egg.", dru = "Весь сервер может получить яйцо в подарок. С мира Пустыня это яйцо йети." },
	Pull50 = { id = 3750593633, price = 19, order = 93, hidden = true, en = "x50 XP", ru = "Опыт ×50", den = "XP for 50 pulls at once. If the pet is max level, you get 2 treats.", dru = "Опыт сразу за 50 нажатий. Если у питомца максимум, получишь 2 вкусняшки." },
	Pull100 = { id = 3750593649, price = 35, order = 94, hidden = true, en = "x100 XP", ru = "Опыт ×100", den = "XP for 100 pulls at once, at least 1 level. If the pet is max level, you get 2 treats.", dru = "Опыт сразу за 100 нажатий, минимум 1 уровень. Если у питомца максимум, получишь 2 вкусняшки." },
	Revive = { id = 3750423449, price = 19, order = 90, hidden = true, en = "Call Big Bo", ru = "Позвать Бо", den = "", dru = "" },
	SkipHatch = { id = 3750423458, price = 15, order = 91, hidden = true, paidRandom = true, en = "Open Now", ru = "Открыть сразу", den = "Opens your egg right away. If there is no egg, you get a speed potion.", dru = "Открывает яйцо сразу. Если яйца нет, получишь зелье скорости." },
} :: { [string]: any }

return Products
