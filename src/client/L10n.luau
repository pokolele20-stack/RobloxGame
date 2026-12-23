--!strict
-- Тексты: английский, русский включается в настройках. Короткая запись чисел.
-- Тон: коротко и по-человечески, без восклицаний. Событие видно по картинке, текст только добавляет то, чего не видно.
local Eggs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Eggs"))

local TEXT: { [string]: { string } } = {
	offline_gain = { "+%s speed", "+%s скорости" },
	rebirth_done = { "From the top", "С начала" },
	rebirth_have = { "Speed %s of %s", "Скорость %s из %s" },
	top_empty = { "Nobody has been out yet", "Ещё никто не выезжал" },
	top_best = { "Farthest", "Дальше всех" },
	sled_new = { "New sled", "Новые сани" },
	strongest = { "strongest", "сильнейшие" },
	gifts_info = { "They turn up while you play", "Приходят, пока ты играешь" },
	have = { "%d left", "Есть %d" },
	your_bag = { "In your bag", "В сумке" },
	treadmill_next = { "now, ×%s on the next one", "сейчас, ×%s на следующей" },
	fuse_why = { "Takes four of the same", "Нужно четыре одинаковых" },
	fuse_have = { "Merge, %d of 4", "Слить, есть %d из 4" },
	pulls = { "Pulls %s", "Тянет %s" },
	lv = { "lv %d", "ур. %d" },
	in_harness = { "%d of %d in harness", "В упряжке %d из %d" },
	hint_steer_touch = { "Drag to steer", "Веди пальцем, чтобы рулить" },
	not_sold = { "Not on sale yet", "Пока не продаётся" },
	intro_go = { "Let's see them", "Показывай" },
	haul_none = { "nothing this time", "в этот раз ничего" },
	haul = { "Brought back", "Привезли" },
	caught_at = { "%s m from camp", "%s м от лагеря" },
	magnet_left = { "Magnet, %d s", "Магнит, %d с" },
	rebirth_at = { "at speed %s", "на скорости %s" },
	rebirth_ready = { "You can, right now", "Уже можно" },
	some_5_low = { "whatever that was", "неизвестно кого" },
	some_4_low = { "a legend", "легендарного зверя" },
	some_3_low = { "something epic", "эпического зверя" },
	some_2_low = { "something rare", "редкого зверя" },
	some_1_low = { "a wild one", "дикого зверя" },
	some_5 = { "Nobody knows what", "Неизвестно кто" },
	some_4 = { "A legend", "Кто-то легендарный" },
	some_3 = { "Something epic", "Кто-то эпический" },
	some_2 = { "Something rare", "Кто-то редкий" },
	some_1 = { "Someone common", "Кто-то обычный" },
	beast_far = { "%s m up the trail", "%s м от лагеря" },
	behind = { "%s m behind you", "%s м позади" },
	ahead = { "%s in %s m", "%s через %s м" },
	of = { "%s of %s", "%s из %s" },
	best_far = { "Best so far: %s m", "Рекорд: %s м" },
	far = { "%s m", "%s м" },
	rate = { "speed, +%s a second", "скорость, +%s в секунду" },
	jump = { "Jump", "Прыг" },
	mush = { "Mush", "Вперёд" },
	m_today = { "Today", "Сегодня" },
	m_trail = { "Trail", "Трасса" },
	m_sled = { "Sled", "Сани" },
	m_pets = { "Pets", "Звери" },
	run = { "Go", "Пошли" },
	go = { "Hit the trail", "В путь" },
	close = { "close one", "чуть не задел" },
	smash = { "SMASH!", "ВДРЕБЕЗГИ!" },
	shield = { "The bumper took it", "Бампер выдержал" },
	boost = { "BOOST!", "РАЗГОН!" },
	fly = { "WHOOSH!", "ПОЛЕТЕЛИ!" },
	nitro = { "NITRO!", "НИТРО!" },
	egg_found = { "Egg in the basket", "Яйцо в корзине" },
	saved = { "You made it", "Оторвались" },
	escape = { "Slip away", "Вырваться" },
	free = { "free", "даром" },
	give_up = { "Back to camp", "В лагерь" },
	record = { "New best", "Новый рекорд" },
	distance = { "Distance", "Дистанция" },
	coins = { "Coins", "Монеты" },
	again = { "Go again", "Ещё раз" },
	camp = { "Camp", "В лагерь" },
	speed = { "Speed", "Скорость" },
	zone = { "ZONE", "ЗОНА" },
	pets = { "Pets", "Звери" },
	nests = { "Nests", "Гнёзда" },
	upgrades = { "Workshop", "Мастерская" },
	shop = { "Shop", "Магазин" },
	quests = { "Chores", "Дела" },
	gifts = { "Parcels", "Посылки" },
	daily = { "Calendar", "Календарь" },
	index = { "Field notes", "Дневник" },
	rebirth = { "Start over", "Начать заново" },
	top = { "Leaderboard", "Лучшие" },
	settings = { "Settings", "Настройки" },
	codes = { "Got a code?", "Есть код?" },
	best_team = { "Pick the best", "Лучшие" },
	equip = { "Harness", "Запрячь" },
	unequip = { "Unhitch", "Распрячь" },
	fuse = { "Merge 4 into 1", "Слить 4 в 1" },
	delete = { "Set free", "Отпустить" },
	sure = { "Really?", "Точно?" },
	power = { "Pull", "Тяга" },
	hatch = { "Open it", "Открыть" },
	hatch_now = { "Open now", "Открыть сразу" },
	empty_nest = { "Empty. Bring an egg from the trail", "Пусто. Привези яйцо с трассы" },
	in_bag = { "Eggs waiting: %d", "Яиц ждёт: %d" },
	new = { "First one", "Первый" },
	treadmill = { "Treadmill %d", "Дорожка %d" },
	treadmill_info = { "Training ×%s", "Тренировка ×%s" },
	level = { "Level %d / %d", "Уровень %d из %d" },
	max = { "top level", "предел" },
	up_runners = { "Waxed runners", "Натёртые полозья" },
	up_runners_d = { "0.6% faster per level", "+0,6% скорости за уровень" },
	up_magnet = { "Coin magnet", "Магнит" },
	up_magnet_d = { "Reaches further for coins", "Тянет монеты издалека" },
	up_nitro = { "Louder whistle", "Громкий свист" },
	up_nitro_d = { "The sprint lasts longer", "Рывок длится дольше" },
	rebirth_gain = { "Training and coins from here on. Right now you have ×%s.", "Тренировка и монеты с этого дня. Сейчас ×%s." },
	rebirth_slot = { "One more spot in the harness", "Ещё одно место в упряжке" },
	rebirth_need = { "You need speed %s first", "Нужна скорость %s" },
	rebirth_do = { "Start over", "Начать заново" },
	claim = { "Take it", "Забрать" },
	claimed = { "Taken", "Взято" },
	day = { "Day %d", "День %d" },
	tomorrow = { "That is all for today. Next page tomorrow.", "На сегодня всё. Следующий листок завтра." },
	code_hint = { "Type a code", "Введи код" },
	redeem = { "Use", "Применить" },
	code_ok = { "It worked, check your bag", "Сработало, загляни в сумку" },
	code_bad = { "No such code", "Такого кода нет" },
	code_used = { "You already used that one", "Этот код уже был" },
	music = { "Music", "Музыка" },
	sound = { "Sounds", "Звуки" },
	on = { "On", "Вкл" },
	off = { "Off", "Выкл" },
	soon = { "soon", "скоро" },
	owned = { "yours", "твоё" },
	passes = { "Keeps forever", "Остаётся навсегда" },
	boosts = { "Used once", "На один раз" },
	intro_end = { "The team ran home without you. Two of them stayed, and there is an egg in the nest.", "Упряжка убежала домой. Двое остались, и в гнезде лежит яйцо." },
	quests_new = { "New chores in %s", "Новые дела через %s" },
	luck = { "Luck now ×%s.", "Удача сейчас ×%s." },
	offline = { "They kept running", "Они бежали без тебя" },
	offline_info = { "You were away for %s", "Тебя не было %s" },
	great = { "Fair enough", "Ладно" },
	not_enough = { "Short on coins", "Монет не хватает" },
	full = { "The harness is full", "В упряжке нет места" },
	bag_full = { "Too many pets. Set a few free", "Зверей слишком много, отпусти часть" },
	restricted = { "Not sold in your region", "В твоём регионе не продаётся" },
	failed = { "That did not go through. Try again", "Не прошло. Попробуй ещё раз" },
	event_on = { "The Yeti is up. Run 800 m for one of its eggs", "Йети не спит. Проедь 800 м и забери его яйцо" },
	event_by = { "%s woke the Yeti", "%s разбудил йети" },
	event_in = { "Yeti wakes in %s", "Йети проснётся через %s" },
	hatched_by = { "%s got a %s", "У игрока %s теперь %s" },
	hint_steer = { "A and D to steer", "Руль: A и D" },
	-- Обучение на ходу
	l_steer = { "Steer around it", "Объезжай" },
	l_jump = { "Too wide to go around. Jump", "Не объехать. Прыгай" },
	l_mush = { "The team is ready. Mush smashes walls", "Звери готовы. Рывок ломает стены" },
	l_roller = { "It rolls across the trail. Let it pass", "Катится поперёк. Пропусти" },
	l_swing = { "It swings. Pass when it is off to the side", "Качается. Проезжай, когда он сбоку" },
	l_pulse = { "It blows every few seconds. Wait for the pause", "Бьёт раз в несколько секунд. Лови паузу" },
	l_drop = { "Something lands on the red circle", "На красный круг что-то упадёт" },
	l_mud = { "Slow ground. Better go around", "Здесь вязко. Лучше объехать" },
	l_bounce = { "It throws you over the next rock", "Перебросит через следующий камень" },
	l_ramp = { "The ramp clears the gap", "Трамплин перенесёт через пропасть" },
	l_egg = { "An egg. Drive through the light", "Яйцо. Проезжай сквозь луч" },
	l_power = { "Drive through it to pick it up", "Проезжай насквозь, чтобы взять" },
	l_wild = { "A wild one. Stay right behind it", "Дикий зверь. Держись прямо за ним" },
	hint_nitro = { "They have a sprint in them. Hit Mush", "Звери готовы к рывку. Жми «Вперёд»" },
	hint_nest = { "Something is moving in the nest", "В гнезде кто-то шевелится" },
	potion_speed = { "Double training", "Двойная тренировка" },
	potion_coins = { "Double coins", "Двойные монеты" },
	potion_luck = { "Extra luck", "Больше удачи" },
	use = { "Drink", "Выпить" },
	friend_boost = { "Friends around: +%d%% coins", "Друзья рядом: +%d%% монет" },
	index_bonus = { "Every new entry trains the team 2%% faster. So far: +%d%%", "Каждая новая запись: +2%% к тренировке. Уже +%d%%" },
	week = { "This week", "За неделю" },
	rebirths = { "Fresh starts", "Начато заново" },
	eggs_lost = { "%d more fell off. Bigger sleds hold more.", "Ещё %d выпало. Нужны сани побольше." },
	caught = { "%s got you", "%s: попались" },
	combo = { "%d in a row", "%d подряд" },
	combo_coins = { "coins ×%s", "монеты ×%s" },
	rage = { "Stampede", "Несутся напролом" },
	shield_up = { "Spare bumper", "Запасной бампер" },
	magnet_up = { "Magnet", "Магнит" },
	mud = { "Bogged down", "Завязли" },
	wild_near = { "Something wild ahead. Stay on its tail", "Впереди дикий зверь. Держись за ним" },
	tamed = { "%s is yours", "%s теперь твой" },
	escaped = { "It got away", "Ушёл" },
	lasso = { "Lasso it", "Лассо" },
	lasso_info = { "%s slipped away", "%s ускользает" },
	goal_record = { "%s m short of your best", "До рекорда не хватило %s м" },
	goal_zone = { "%s m short of %s", "%s м не доехал до мира «%s»" },
	goal_wild = { "%s m short of %s", "%s м не доехал до %s" },
	tracks = { "Footprints", "Следы" },
	tracks_info = { "Who lives along this trail. Each one can be tamed once.", "Кто живёт у этой трассы. Каждого можно приручить один раз." },
	tracks_none = { "Nobody this time", "Сейчас никого" },
	tracks_new = { "The trail changes in %s", "Трасса сменится через %s" },
	track_by = { "%s changed the trail", "%s меняет трассу" },
	track_new = { "The trail changed. %s, %s", "Трасса сменилась. %s, %s" },
	all_caught = { "Nobody left to tame", "Здесь все уже твои" },
	garage = { "Sleds", "Сани" },
	wear = { "Ride this one", "Взять эти" },
	worn = { "On the trail now", "Сейчас на трассе" },
	garage_best = { "Your best sled sets the stats. Ride whichever you like.", "Сила берётся от лучших саней. Кататься можно на любых." },
	garage_zone = { "Reach %s", "Доедь до мира: %s" },
	s_speed = { "%d%% faster", "скорость +%d%%" },
	s_shields = { "takes %d hits", "держит ударов: %d" },
	s_basket_1 = { "room for one egg", "яиц: 1" },
	s_shields_1 = { "takes one hit", "держит 1 удар" },
	s_basket = { "room for %d eggs", "яиц: %d" },
	s_coins = { "%d%% more coins", "монеты +%d%%" },
	s_look = { "looks only", "только вид" },
	s_tufts = { "Yeti fur %d/%d", "Шерсть йети %d/%d" },
	s_album = { "Fill all 37 field notes", "Все 37 записей в дневнике" },
	trade = { "Trader", "Торговец" },
	trade_info = { "Restocks when the trail changes", "Товар меняется вместе с трассой" },
	sold_out = { "Gone", "Разобрали" },
	left = { "%d left", "Осталось: %d" },
	treat = { "Treat", "Лакомство" },
	tuft = { "Yeti fur", "Шерсть йети" },
	feed = { "Feed (%d)", "Накормить (%d)" },
	fuse_all = { "Merge everything", "Слить всё" },
	fused = { "New pets: %d", "Новых зверей: %d" },
	age = { "Level %d", "Уровень %d" },
	level_up = { "%s is now level %d", "%s: уровень %d" },
	pity = { "Guaranteed at the latest: %s in %d, %s in %d, %s in %d eggs.", "Наверняка не позже: %s через %d, %s через %d, %s через %d яиц." },
	crack = { "Knock on it", "Постучи" },
	caught_wild = { "Tamed", "Приручён" },
	step_done = { "That is done", "Готово" },
	album_done = { "%d kinds met", "Встречено видов: %d" },
	rebirth_keep = { "You keep", "Останется" },
	rebirth_keep_d = { "Pets and their levels, sleds, treadmill, workshop, field notes", "Звери и их уровни, сани, дорожка, мастерская, дневник" },
	rebirth_lose = { "You lose", "Обнулится" },
	rebirth_lose_d = { "Speed and coins", "Скорость и монеты" },
	j_hatch = { "Hatch eggs", "Открой яйца" },
	j_far = { "Get %s m in one run", "Проедь %s м за заезд" },
	j_sled = { "Buy the %s", "Купи: %s" },
	j_wild = { "Tame something wild", "Приручи дикого зверя" },
	j_tread = { "Buy treadmill %s", "Купи дорожку %s" },
	j_near = { "Shave past obstacles", "Проедь впритирку" },
	j_up = { "Improve the sled", "Улучши сани" },
	j_level = { "Raise a pet to level %s", "Вырасти зверя до уровня %s" },
	j_rebirth = { "Start over once", "Начни заново" },
	j_combo = { "Chain %s close ones", "Собери серию %s" },
	j_smash = { "Break things", "Разнеси препятствия" },
	j_index = { "Fill the field notes", "Заполни дневник" },
	j_fuse = { "Merge four of a kind", "Слей четырёх одинаковых" },
	j_event = { "Run 800 m with the Yeti up", "Проедь 800 м, пока йети не спит" },
	j_trade = { "Buy from the trader", "Купи у торговца" },
	z_snow = { "Cold Start", "Холодный старт" },
	z_pine = { "Old Pines", "Старые сосны" },
	z_crystal = { "Glass Hollow", "Стеклянная лощина" },
	z_desert = { "Dry Sea", "Сухое море" },
	z_candy = { "Sweet Tooth", "Сладкоежка" },
	z_lava = { "The Kettle", "Котёл" },
	z_shroom = { "Nightcap Woods", "Ночной колпак" },
	z_space = { "Past the Sky", "Выше неба" },
	film_egg = { "One egg. He won't notice.", "Одно яйцо. Он не заметит." },
	film_noticed = { "He noticed.", "Заметил." },
	skip = { "Skip", "Пропустить" },
}

local L = {}
L.ru = false -- ставит Main из настроек игрока до постройки экрана

function L.t(key: string, ...: any): string
	local row = TEXT[key]
	local text = if row then row[if L.ru then 2 else 1] else key
	return if select("#", ...) > 0 then string.format(text, ...) else text
end

-- Строка с числом: у единицы свой текст, ключ с _1.
function L.count(key: string, n: number): string
	return if n == 1 and TEXT[key .. "_1"] then L.t(key .. "_1") else L.t(key, n)
end

-- Имя из таблиц данных: у записи есть поля en и ru.
function L.name(row: any): string
	return if L.ru then row.ru else row.en
end

-- Имя предмета из сумки: яйца из таблицы яиц, остальное из текстов.
function L.item(id: string): string
	return if Eggs.eggs[id] then L.name(Eggs.eggs[id]) else L.t(id)
end

-- Расстояние целиком, с запятыми: 12,480.
function L.far(n: number): string
	local text = tostring(math.floor(n))
	while true do
		local out, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
		text = out
		if count == 0 then
			return text
		end
	end
end

local SUFFIX = { "K", "M", "B", "T", "Qa", "Qi" }
function L.num(n: number): string
	if n < 1000 then
		return if n < 100 and n % 1 > 0.05 then string.format("%.1f", n) else tostring(math.floor(n))
	end
	local i = math.min(#SUFFIX, math.floor(math.log10(n) / 3))
	local v = n / 1000 ^ i
	return string.format(if v < 10 then "%.2f" elseif v < 100 then "%.1f" else "%.0f", math.floor(v * 100) / 100) .. SUFFIX[i]
end

function L.time(sec: number): string
	sec = math.max(0, math.ceil(sec))
	if sec >= 3600 then
		return string.format("%d:%02d:%02d", sec // 3600, sec % 3600 // 60, sec % 60)
	end
	return string.format("%d:%02d", sec // 60, sec % 60)
end

return L
