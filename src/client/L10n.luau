--!strict
-- Тексты: русский для русскоязычных игроков, английский для остальных. Короткая запись чисел.
local Env = require(script.Parent.Env)

local TEXT: { [string]: { string } } = {
	run = { "RUN!", "БЕГИ!" },
	go = { "RUN!", "В ПУТЬ!" },
	close = { "CLOSE!", "ВПРИТИРКУ!" },
	smash = { "SMASH!", "ВДРЕБЕЗГИ!" },
	shield = { "Bumper saved you", "Бампер выдержал" },
	boost = { "BOOST!", "РАЗГОН!" },
	fly = { "WHOOSH!", "ПОЛЕТЕЛИ!" },
	nitro = { "NITRO!", "НИТРО!" },
	egg_found = { "EGG!", "ЯЙЦО!" },
	saved = { "ESCAPED!", "ВЫРВАЛИСЬ!" },
	yeti = { "Yeti", "Йети" },
	caught = { "THE YETI GOT YOU!", "ЙЕТИ ПОЙМАЛ!" },
	escape = { "ESCAPE", "СПАСТИСЬ" },
	free = { "FREE", "БЕСПЛАТНО" },
	give_up = { "Give up", "Сдаться" },
	result = { "RUN OVER", "ЗАЕЗД ОКОНЧЕН" },
	record = { "NEW RECORD!", "НОВЫЙ РЕКОРД!" },
	best = { "Best", "Рекорд" },
	distance = { "Distance", "Дистанция" },
	coins = { "Coins", "Монеты" },
	eggs = { "Eggs", "Яйца" },
	eggs_lost = { "%d more didn't fit the basket", "Ещё %d не влезло в корзину" },
	again = { "RUN AGAIN", "ЕЩЁ РАЗ" },
	camp = { "Camp", "В лагерь" },
	speed = { "Speed", "Скорость" },
	sec = { "/s", "/с" },
	zone = { "ZONE", "ЗОНА" },
	pets = { "Pets", "Питомцы" },
	nests = { "Nests", "Гнёзда" },
	upgrades = { "Upgrades", "Прокачка" },
	shop = { "Shop", "Магазин" },
	quests = { "Quests", "Задания" },
	gifts = { "Gifts", "Подарки" },
	daily = { "Daily", "Награды" },
	index = { "Index", "Альбом" },
	rebirth = { "Rebirth", "Перерождение" },
	top = { "Top", "Топ" },
	settings = { "Settings", "Настройки" },
	codes = { "Codes", "Коды" },
	best_team = { "Best team", "Лучшие" },
	team = { "Team", "Упряжка" },
	equip = { "Equip", "В упряжку" },
	unequip = { "Remove", "Снять" },
	fuse = { "Fuse 4 → 1", "Слить 4 → 1" },
	delete = { "Release", "Отпустить" },
	sure = { "Sure?", "Точно?" },
	power = { "Power", "Сила" },
	hatch = { "HATCH", "ОТКРЫТЬ" },
	hatch_now = { "Hatch now", "Открыть сразу" },
	empty_nest = { "Bring an egg from the track", "Привези яйцо с трассы" },
	in_bag = { "Eggs in bag: %d", "Яиц в сумке: %d" },
	new = { "NEW!", "НОВЫЙ!" },
	tap = { "Tap to continue", "Нажми, чтобы продолжить" },
	treadmill = { "Treadmill %d", "Дорожка %d" },
	treadmill_info = { "Training ×%s", "Тренировка ×%s" },
	level = { "Level %d / %d", "Уровень %d из %d" },
	max = { "MAX", "МАКС" },
	up_runners = { "Runners", "Полозья" },
	up_runners_d = { "+0.6% sled speed per level", "+0,6% скорости саней за уровень" },
	up_bumper = { "Bumper", "Бампер" },
	up_bumper_d = { "Survives one more crash", "Держит ещё одно столкновение" },
	up_magnet = { "Magnet", "Магнит" },
	up_magnet_d = { "Pulls coins from further away", "Тянет монеты издалека" },
	up_nitro = { "Nitro", "Нитро" },
	up_nitro_d = { "Nitro burns longer", "Нитро горит дольше" },
	up_basket = { "Egg basket", "Корзина" },
	up_basket_d = { "Carry one more egg per run", "Ещё одно яйцо за заезд" },
	rebirth_info = { "Speed and coins reset. Pets, sled and treadmill stay.", "Скорость и монеты обнулятся. Питомцы, сани и дорожка останутся." },
	rebirth_gain = { "Training and coins ×%s → ×%s", "Тренировка и монеты ×%s → ×%s" },
	rebirth_slot = { "+1 team slot", "+1 место в упряжке" },
	rebirth_need = { "Needs speed %s", "Нужна скорость %s" },
	rebirth_do = { "REBIRTH", "ПЕРЕРОДИТЬСЯ" },
	claim = { "Claim", "Забрать" },
	claimed = { "Claimed", "Получено" },
	day = { "Day %d", "День %d" },
	tomorrow = { "Come back tomorrow", "Приходи завтра" },
	code_hint = { "Enter code", "Введи код" },
	redeem = { "Redeem", "Применить" },
	code_ok = { "Reward received", "Награда получена" },
	code_bad = { "This code doesn't work", "Такой код не подошёл" },
	code_used = { "Already used", "Уже использован" },
	music = { "Music", "Музыка" },
	sound = { "Sounds", "Звуки" },
	on = { "On", "Вкл" },
	off = { "Off", "Выкл" },
	soon = { "Coming soon", "Скоро" },
	owned = { "Owned", "Куплено" },
	passes = { "Forever", "Навсегда" },
	boosts = { "Boosts", "Усиления" },
	intro_end = { "The legends ran home. Hatch your own team!", "Легенды убежали домой. Собери свою упряжку!" },
	quests_new = { "New quests in", "Новые задания через" },
	luck = { "Luck ×%s", "Удача ×%s" },
	offline = { "While you were away", "Пока тебя не было" },
	offline_info = { "Your pets kept running for %s", "Питомцы бежали без тебя %s" },
	great = { "GREAT", "ОТЛИЧНО" },
	not_enough = { "Not enough coins", "Не хватает монет" },
	full = { "Team is full", "В упряжке нет места" },
	bag_full = { "Too many pets, release some", "Питомцев слишком много, отпусти часть" },
	restricted = { "Not available in your region", "Недоступно в твоём регионе" },
	failed = { "Didn't work, try again", "Не получилось, попробуй ещё раз" },
	event_on = { "THE YETI IS AWAKE! Run 800 m for a Yeti Egg", "ЙЕТИ ПРОСНУЛСЯ! Проедь 800 м — получишь яйцо йети" },
	event_by = { "%s woke the Yeti!", "%s разбудил йети!" },
	event_in = { "Yeti event in %s", "Йети проснётся через %s" },
	hatched_by = { "%s hatched %s!", "%s получает: %s!" },
	hint_steer = { "Steer: A / D or drag", "Руль: A / D или палец" },
	hint_nitro = { "Nitro is ready!", "Нитро готово!" },
	hint_nest = { "Your egg is ready, open the nest!", "Яйцо готово, открой гнездо!" },
	hint_go = { "Get further from the Yeti", "Уезжай от йети дальше" },
	potion_speed = { "Training ×2", "Тренировка ×2" },
	potion_coins = { "Coins ×2", "Монеты ×2" },
	potion_luck = { "Luck +1", "Удача +1" },
	potion = { "potion, 15 min", "зелье, 15 мин" },
	use = { "Use", "Выпить" },
	friend_boost = { "Friends here: +%d%% coins", "Друзья рядом: +%d%% монет" },
	index_bonus = { "Each new pet: +2%% training. Now +%d%%", "Каждый новый питомец: +2%% тренировки. Сейчас +%d%%" },
	week = { "This week", "За неделю" },
	rebirths = { "Rebirths", "Перерождения" },
	m = { "m", "м" },
	odds = { "Odds", "Шансы" },
	vip_tag = { "VIP", "VIP" },
	z_snow = { "Snowfields", "Снежные поля" },
	z_pine = { "Pine Forest", "Сосновый лес" },
	z_crystal = { "Crystal Cave", "Хрустальная пещера" },
	z_desert = { "Desert", "Пустыня" },
	z_candy = { "Candy Land", "Сладкая долина" },
	z_lava = { "Volcano", "Вулкан" },
	z_shroom = { "Glow Woods", "Светящийся лес" },
	z_space = { "Outer Space", "Космос" },
}

local L = {}
local ru = string.sub(string.lower(Env.player.LocaleId or "en-us"), 1, 2) == "ru"
L.ru = ru

function L.t(key: string, ...: any): string
	local row = TEXT[key]
	local text = if row then row[if ru then 2 else 1] else key
	return if select("#", ...) > 0 then string.format(text, ...) else text
end

-- Имя из таблиц данных: у записи есть поля en и ru.
function L.name(row: any): string
	return if ru then row.ru else row.en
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
