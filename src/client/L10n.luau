--!strict
-- Тексты: английский, русский включается в настройках. Короткая запись чисел.
-- Слова самые простые, как в популярных играх (Race, Quests, Rebirth, Equip). Не усложнять и не украшать. Одна вещь называется одним словом: заезд race, рывок boost, позвать Бо call.
-- Тон: коротко и по-человечески, без восклицаний. Событие видно по картинке, текст только добавляет то, чего не видно.
local Eggs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Eggs"))
local PetData = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PetData"))

local TEXT: { [string]: { string } } = {
	big_bo = { "Big Bo", "Большой Бо" },
	forest_leshy = { "Old Leshy", "Леший" }, -- хранитель леса: питомцем не бывает, поэтому в таблице зверей его нет
	big_bo_call = { "Call me when you get caught", "Поймают, зови меня" },
	offline_gain = { "+%s speed", "+%s скорости" },
	rebirth_have = { "Speed %s of %s", "Скорость %s из %s" },
	top_empty = { "No races yet", "Пока никого" },
	top_best = { "All time", "За всё время" },
	sled_new = { "New sled", "Новые сани" },
	strongest = { "Best", "Лучшие" },
	fuse_why = { "Need 4 of the same pet", "Нужно 4 одинаковых питомца" },
	fuse_have = { "Merge %d/4", "Соединить %d/4" },
	pulls = { "Power %s", "Сила %s" },
	in_harness = { "Team %d/%d", "Команда %d/%d" },
	not_sold = { "Coming soon", "Скоро" },
	intro_go = { "Show me", "Показать" },
	haul_none = { "Nothing this time", "Ничего" },
	caught_at = { "%s m", "%s м" },
	some_5_low = { "a secret pet", "секретного зверя" },
	some_4_low = { "a legendary pet", "легендарного зверя" },
	some_3_low = { "an epic pet", "эпического зверя" },
	some_2_low = { "a rare pet", "редкого зверя" },
	some_1_low = { "a wild pet", "дикого зверя" },
	some_5 = { "Secret", "Секретный" },
	some_4 = { "Legendary", "Легендарный" },
	some_3 = { "Epic", "Эпический" },
	some_2 = { "Rare", "Редкий" },
	some_1 = { "Common", "Обычный" },
	beast_far = { "%s m away", "%s м от старта" },
	ahead = { "%s in %s m", "%s через %s м" },
	of = { "%s of %s", "%s из %s" },
	best_far = { "Best: %s m", "Рекорд: %s м" },
	far = { "%s m", "%s м" },
	rate = { "+%s/s", "+%s/с" },
	jump = { "Jump", "Прыжок" },
	mush = { "Boost", "Рывок" },
	m_today = { "Today", "Сегодня" },
	m_up = { "Upgrade", "Прокачка" },
	m_rebirth = { "Rebirth", "Ребёрт" },
	m_pets = { "Pets", "Питомцы" },
	run = { "Go", "Вперёд" },
	go = { "Race", "Старт" },
	go_yes = { "Let's go", "Поехали" },
	close = { "Close call", "Впритирку" },
	giant_near = { "Dodged", "Увернулся" },
	shield = { "Shield saved you", "Щит спас" },
	egg_found = { "Got an egg", "Яйцо твоё" },
	saved = { "You escaped", "Побег удался" },
	call = { "Call Big Bo", "Позвать Бо" },
	call_on = { "Bo is coming", "Бо бежит" },
	call_paid = { "Paid", "Оплачено" },
	call_kept = { "Bo will come next time", "Бо придёт в следующий раз" },
	call_late = { "Purchase is loading. Bo will come next time", "Покупка загружается. Бо придёт в следующий раз" },
	free_gone = { "Free call already used today", "Бесплатный зов сегодня уже был" },
	held_far = { "It lost you, %d s", "Отстал, %d с" },
	held = { "Bo holds it, %d s", "Бо держит, %d с" },
	free = { "Free", "Бесплатно" },
	duel_ask = { "Race me", "На гонку" },
	pair_ask = { "Ride with me", "Поехали вместе" },
	pair_wants = { "wants you on the sled", "зовёт в свои сани" },
	pair_yes = { "Hop on", "Сажусь" },
	pair_off = { "Hop off", "Сойти" },
	pair_hit = { "Hit", "Попал" },
	pair_face = { "In the face", "В морду" },
	pair_hold = { "Hold on", "Держись" },
	pair_slip = { "Almost fell off", "Чуть не вылетел" },
	pair_stun = { "Knocked back", "Сбили с ног" },
	egg_near = { "Hot egg. Drive close to it", "Горячее яйцо. Проедь рядом" },
	egg_grab = { "Hot egg ahead", "Впереди горячее яйцо" },
	egg_soft = { "Sharp moves knock the egg out", "От резких движений яйцо выскальзывает" },
	egg_tap = { "If it slips, tap to catch it", "Выскользнет, жми и лови" },
	egg_both = { "You both got %s", "У вас обоих новый питомец: %s" },
	pair_leap = { "%s jumped on the guardian", "%s прыгает на хранителя" },
	pair_left = { "%s hopped off", "%s больше не в санях" },
	pair_done = { "You rode with %s", "Ты ехал с %s" },
	pair_hits = { "%s hits, %s in the face", "Попаданий %s, из них в морду %s" },
	pair_ok = { "OK", "Хорошо" },
	dive_yeti_king = { "BIG|MONSTER", "ЗДОРОВЕННЫЙ|МОНСТР" },
	dive_forest_leshy = { "BAD|TREE", "ПЛОХОЕ|ДЕРЕВО" },
	dive_crystal_dimetrodon = { "NICE|FAN", "КЛАССНЫЙ|ВЕЕР" },
	dive_dune_ammit = { "OPEN|WIDE", "ОТКРОЙ|ПОШИРЕ" },
	dive_candy_kraken = { "FREE|HUGS", "ОБНИМАШКИ|ДАРОМ" },
	dive_inferno_dragon = { "NO|SMOKING", "НЕ|КУРИТЬ" },
	dive_toxic_hydra = { "THREE|ON ONE", "ТРОЕ|НА ОДНОГО" },
	dive_void_tarasque = { "NAP|TIME", "ТИХИЙ|ЧАС" },
	dive_go = { "Jump on it", "Прыгнуть" },
	dive_can = { "%s can save you", "%s может тебя спасти" },
	dive_need = { "Hits left before you can save your friend: %s", "Осталось попаданий, чтобы спасти друга: %s" },
	dive_ready = { "If you two get caught, jump", "Если вас поймают, прыгай" },
	dive_done = { "You saved %s", "Ты спас: %s" },
	dive_gone = { "%s saved you", "Тебя спас %s" },
	duel_stop = { "Cancel", "Отмена" },
	duel_wants = { "wants to race", "зовёт на гонку" },
	duel_yes = { "Accept", "Едем" },
	duel_no = { "Not now", "Не сейчас" },
	duel_lane = { "Your lane: %s", "Твоя дорожка: %s" },
	duel_go = { "Go", "Вперёд" },
	duel_fair = { "Same sled and wolves. Driving decides.", "Сани и волки одинаковые, решает езда" },
	duel_streak = { "Streak %s", "Серия %s" },
	duel_speed = { "%s m/s", "%s м/с" },
	duel_hits = { "Crashes %s, streak %s", "Удары %s, серия %s" },
	duel_worst_turn = { "You crashed most on walls. Switch lanes earlier.", "Чаще всего ты бился о стены. Уходи с полосы раньше." },
	duel_worst_jump = { "You crashed most on long walls. Jump over them.", "Чаще всего ты бился о длинные стены. Их перепрыгивают." },
	duel_worst_duck = { "You crashed most on beams. Duck under them.", "Чаще всего ты бился о балки. Под ними пригибаются." },
	duel_worst_move = { "You crashed most on rolling logs. Wait for the gap.", "Чаще всего ты бился о катки. Лови просвет между ними." },
	duel_even = { "Even", "Вровень" },
	duel_time = { "Time is up", "Время вышло" },
	duel_caught = { "Caught", "Пойман" },
	duel_left = { "%s m to win", "До победы %s м" },
	duel_his = { "%s wins", "Победа: %s" },
	duel_their = { "Their lane", "Его дорожка" },
	duel_hint = { "Tap a player to race", "Нажми на игрока и позови на гонку" },
	duel_watch = { "Waiting for %s", "Ждём: %s" },
	duel_won = { "You won", "Победа" },
	duel_lost = { "You lost", "Проигрыш" },
	duel_draw = { "Tie", "Ничья" },
	duel_gone = { "Left", "Вышел" },
	duel_total = { "%s total", "всего %s" },
	duel_none = { "Too short a race. No prize.", "Гонка слишком короткая. Награды нет." },
	duel_unpaid = { "No prizes left this hour. This race is for fun.", "Награды за этот час кончились. Эта гонка без неё." },
	duel_again_ask = { "Rematch", "Реванш" },
	duel_again_wait = { "Waiting", "Ждём ответа" },
	duel_again_call = { "Accept rematch", "Принять реванш" },
	duel_again_gone = { "No rematch", "Реванша не будет" },
	snow_throw = { "Throw", "Кинуть" },
	snow_kick = { "Kick", "Пнуть" },
	snow_out = { "Get out", "Вылезти" },
	snow_you = { "%s turned you into a snowman", "Тебя слепил %s" },
	snow_made = { "%s is a snowman now", "%s теперь снеговик" },
	snow_face = { "Snow from %s", "Снег от %s" },
	snow_got = { "You hit %s", "Ты попал в %s" },
	snow_dug = { "You dug out %s", "Ты откопал %s" },
	snow_saved = { "%s dug you out. +%s coins", "Тебя откопал %s. +%s монет" },
	snow_set = { "Snowballs", "Снежки" },
	duel_set = { "Race invites", "Вызовы на гонку" },
	duel_wins = { "Races", "Гонки" },
	duel_invite = { "Invite to game", "Друга в игру" },
	duel_broken = { "The race was cancelled", "Гонка отменена" },
	duel_refused = { "%s said not now", "%s: не сейчас" },
	duel_late = { "%s did not answer", "%s не отвечает" },
	duel_missed = { "The invite is gone", "Вызов уже пропал" },
	duel_New = { "Still learning the game", "Ещё проходит обучение" },
	duel_Dueling = { "In another race", "В другой гонке" },
	duel_Racing = { "On a run now", "Сейчас в заезде" },
	duel_Training = { "Training now", "Сейчас тренируется" },
	duel_Hatching = { "Hatching a pet", "Встречает питомца" },
	duel_DuelsOff = { "Race invites are off", "Не принимает вызовы" },
	duel_Asked = { "Has another invite", "Его уже позвали" },
	duel_Cooldown = { "Ask again later", "Позови чуть позже" },
	duel_Gone = { "Left the game", "Вышел из игры" },
	duel_Busy = { "Busy now", "Сейчас занят" },
	duel_failed = { "No connection", "Нет связи" },
	jump_off = { "Jump off", "Спрыгнуть" },
	jump_sure = { "Sure?", "Точно?" },
	give_up = { "Give up", "Сдаться" },
	record = { "New record", "Новый рекорд" },
	coins = { "Coins", "Монеты" },
	again = { "Race again", "Ещё раз" },
	camp = { "Camp", "В лагерь" },
	speed = { "Speed", "Скорость" },
	pets = { "Pets", "Питомцы" },
	nests = { "Eggs", "Яйца" },
	upgrades = { "Upgrades", "Прокачка" },
	shop = { "Shop", "Магазин" },
	quests = { "Quests", "Задания" },
	gifts = { "Gifts", "Подарки" },
	daily = { "Daily", "Награды" },
	index = { "Pet index", "Коллекция" },
	rebirth = { "Rebirth", "Ребёрт" },
	top = { "Leaderboard", "Топ" },
	settings = { "Settings", "Настройки" },
	codes = { "Codes", "Коды" },
	best_team = { "Equip best", "Взять лучших" },
	equip = { "Equip", "Взять" },
	unequip = { "Unequip", "Убрать" },
	fuse = { "Merge", "Соединить" },
	delete = { "Release", "Отпустить" },
	sure = { "Sure?", "Точно?" },
	drop_who = { "Who to release?", "Кого отпустить?" },
	drop_upto = { "Everyone up to", "Все до редкости" },
	drop_none = { "Clear all", "Снять всё" },
	drop_n = { "Release %d", "Отпустить %d" },
	drop_sure = { "Release them?", "Отпустить их?" },
	drop_ever = { "You can't get them back", "Вернуть их нельзя" },
	drop_done = { "Released: %d", "Отпущено: %d" },
	drop_team = { "This pet is on your team", "Этот питомец в команде" },
	drop_bond = { "Release this one on its own", "Этого отпускают отдельно" },
	hatch = { "Open", "Открыть" },
	hatch_now = { "Now", "Сразу" },
	back = { "Back", "Назад" },
	ready = { "Ready", "Готово" },
	sure_by = { "Guaranteed:", "Точно выпадет:" },
	sure_in = { "%s in %d", "%s через %d" },
	empty_nest = { "Empty. Find eggs on the track", "Пусто. Яйца лежат на трассе" },
	new = { "New", "Новый" },
	treadmill = { "Treadmill %d", "Дорожка %d" },
	max = { "Max", "Максимум" },
	up_runners = { "Sled speed", "Скорость саней" },
	up_magnet = { "Magnet", "Магнит" },
	up_nitro = { "Boost", "Рывок" },
	rebirth_gain = { "Speed and coins", "Скорость и монеты" },
	rebirth_slot = { "+1 pet in your team", "+1 питомец в команду" },
	rebirth_need = { "Need speed %s", "Нужна скорость %s" },
	rebirth_do = { "Rebirth", "Переродиться" },
	claim = { "Claim", "Забрать" },
	claimed = { "Claimed", "Забрано" },
	day = { "Day %d", "День %d" },
	tomorrow = { "Tomorrow", "Завтра" },
	code_hint = { "Enter a code", "Введи код" },
	redeem = { "Redeem", "Ввести" },
	code_ok = { "Code worked. Check your bag", "Код сработал. Подарок в сумке" },
	code_bad = { "Wrong code", "Неверный код" },
	code_used = { "Already used", "Код уже использован" },
	music = { "Music", "Музыка" },
	sound = { "Sounds", "Звуки" },
	on = { "On", "Вкл" },
	off = { "Off", "Выкл" },
	soon = { "Soon", "Скоро" },
	owned = { "Owned", "Куплено" },
	passes = { "Forever", "Навсегда" },
	boosts = { "Coins and boosts", "Монеты и бусты" },
	intro_end = { "You keep these two pets and the egg. Go open it.", "Эти два питомца и яйцо твои. Открой его." },
	quests_new = { "New quests in %s", "Новые задания через %s" },
	luck = { "Luck ×%s", "Удача ×%s" },
	offline = { "While you were away", "Пока тебя не было" },
	offline_info = { "You were away for %s", "Тебя не было %s" },
	great = { "OK", "Ок" },
	not_enough = { "Not enough coins", "Не хватает монет" },
	full = { "Your team is full", "В команде нет места" },
	bag_full = { "Your bag is full", "Сумка полная" },
	pass_wait = { "Purchase is loading", "Покупка загружается" },
	restricted = { "Not sold in your region", "В твоём регионе не продаётся" },
	admin = { "Admin", "Админ" },
	admin_tag = { "ADMIN", "АДМИН" },
	admin_in = { "%s joined", "%s на сервере" },
	admin_full = { "Player's bag is full", "Сумка игрока полная" },
	admin_gift = { "Gift from the admin", "Подарок от админа" },
	admin_gone = { "Player left", "Игрок вышел" },
	admin_done = { "Given", "Выдано" },
	admin_players = { "Players", "Игроки" },
	admin_bring = { "Bring", "К себе" },
	admin_visit = { "Go to", "К нему" },
	admin_kick = { "Kick", "Выгнать" },
	admin_ban = { "Ban", "Забанить" },
	admin_sure = { "Ban for how long?", "Бан на сколько?" },
	admin_kick_sure = { "Kick this player?", "Выгнать игрока?" },
	admin_week = { "Week", "Неделя" },
	admin_ever = { "Forever", "Навсегда" },
	admin_no = { "Cancel", "Отмена" },
	admin_pets = { "Pets", "Питомцы" },
	admin_items = { "Items", "Вещи" },
	admin_sleds = { "Sleds", "Сани" },
	admin_stats = { "Stats", "Статы" },
	admin_tags = { "Tag", "Плашка" },
	admin_words = { "Up to 20 letters", "До 20 букв" },
	admin_color = { "Color", "Цвет" },
	admin_off = { "Remove", "Снять" },
	admin_plain = { "Normal", "Обычный" },
	admin_level = { "Level", "Уровень" },
	admin_count = { "Amount", "Сколько" },
	admin_give = { "Give", "Дать" },
	admin_tread = { "Treadmill", "Дорожка" },
	admin_yeti = { "Wake the Yeti", "Разбудить йети" },
	admin_track = { "New track", "Новая трасса" },
	who = { "Players", "Игроки" },
	admin_film = { "Watch intro", "Показать фильм" },
	admin_say = { "Send", "Отправить" },
	admin_say_hint = { "Message to everyone", "Сообщение всем" },
	g_nest = { "Open your egg to get a pet", "Открой яйцо, там питомец" },
	g_mill = { "Run on the treadmill. More speed makes your sled faster", "Беги на дорожке. Чем больше скорости, тем быстрее сани" },
	g_drill = { "Walk up to your pet and train it", "Подойди к питомцу и начни тренировку" },
	g_team = { "Pick your team. Strong pets run faster", "Собери команду. Сильные питомцы бегут быстрее" },
	g_ride = { "Press Race or walk through the gate", "Нажми «Старт» или иди к воротам" },
	g_sled = { "Spend coins here to ride farther", "Трать монеты здесь, чтобы ехать дальше" },
	g_trail = { "Get faster to open new worlds", "Качай скорость, она открывает миры" },
	g_again = { "Train and race again", "Потренируйся и проедь ещё раз" },
	g_look = { "Show me", "Показать" },
	g_fuse = { "4 of the same pet", "4 одинаковых питомца" },
	g_fuse_d = { "Merge them into 1 stronger pet", "Соедини их в одного, он будет сильнее" },
	g_rebirth = { "Rebirth", "Перерождение" },
	g_rebirth_d = { "You are fast enough. Speed and coins start over, then grow ×%s faster for good. Pets and sleds stay.", "Скорости хватает. Скорость и монеты начнутся заново и дальше растут в ×%s быстрее. Питомцы и сани останутся." },
	g_world_d = { "You are fast enough for its gate. Ride there. Pets and eggs are stronger", "Скорости на его ворота хватает. Доедь туда сам. Питомцы и яйца там сильнее" },
	g_start_d = { "You made it here. Now you can start races from this world", "Ты сюда доехал. Теперь заезды можно начинать отсюда" },
	g_trade = { "Trader", "Торговец" },
	g_trade_d = { "Buy eggs and potions for coins", "Продаёт яйца и зелья за монеты" },
	how = { "How to play", "Как играть" },
	how_open = { "Open", "Открыть" },
	guide = { "How to play", "Как играть" },
	how_egg = { "Open eggs to get pets", "Открывай яйца, в них питомцы" },
	how_pull = { "Pets pull your sled", "Питомцы тянут сани" },
	how_mill = { "Run on the treadmill. More speed makes your sled faster", "Беги на дорожке. Чем больше скорости, тем быстрее сани" },
	how_drill = { "Train pets to make them stronger", "Тренируй питомцев, они станут сильнее" },
	how_sled = { "Buy sleds and upgrades with coins", "Покупай сани и улучшения за монеты" },
	how_far = { "Don't let the Yeti catch you", "Не дай йети себя поймать" },
	how_fuse = { "Merge 4 of the same pet into 1", "Соедини 4 одинаковых в одного" },
	how_over = { "Rebirth to grow faster", "Перерождайся, чтобы расти быстрее" },
	how_again = { "Play the tutorial", "Пройти обучение" },
	offer_once = { "One per player", "Можно купить один раз" },
	translate = { "Language", "Язык" },
	failed = { "Something went wrong. Try again", "Не получилось. Попробуй ещё раз" },
	event_on = { "The Yeti is awake. Go 800 m to get an egg", "Йети проснулся. Проедь 800 м и получи яйцо" },
	event_by = { "%s woke the Yeti", "%s будит йети" },
	event_in = { "Yeti wakes up in %s", "Йети проснётся через %s" },
	hatched_by = { "%s got %s", "%s получает: %s" },
	hatched_tier = { "%s got %s, %s. That's 1 in %s", "%s получает: %s, %s. Такой один из %s" },
	-- Ступени: что умеют и как часто выпадают
	sk_power = { "Power ×%s", "Сила ×%s" },
	sk_power_d = { "This pet is %s times stronger", "Этот питомец сильнее в %s раз" },
	sk_magnet = { "Magnet", "Магнит" },
	sk_magnet_d = { "Coins fly in from farther away", "Монеты летят издалека" },
	sk_shields = { "Shield", "Щит" },
	sk_shields_d = { "First crash doesn't count", "Первый удар не считается" },
	sk_shields2 = { "Double shield", "Двойной щит" },
	sk_shields2_d = { "First %s crashes don't count", "Первые %s удара не считаются" },
	sk_basket = { "Egg slot", "Место для яйца" },
	sk_basket_d = { "Bring home %s more egg", "Увозишь на %s яйцо больше" },
	sk_nitro = { "Long boost", "Долгий рывок" },
	sk_nitro_d = { "Boost lasts %s second longer", "Рывок дольше на %s секунду" },
	sk_coins = { "More coins", "Больше монет" },
	sk_coins_d = { "+%s%% coins every race", "+%s%% монет за заезд" },
	tier_odds = { "Any pet can also be", "Любой зверь может быть ещё и" },
	tier_odd = { "1 in %s", "1 из %s" },
	no_tier = { "No tier", "Без ступени" },
	-- Обучение на ходу
	l_steer = { "Go around it", "Объезжай" },
	l_jump = { "Jump over it", "Прыгай" },
	l_mush = { "Press Boost to break it", "Жми «Рывок» и сломай" },
	l_roller = { "It rolls. Let it pass", "Катится. Пропусти" },
	l_swing = { "It swings. Wait, then go", "Качается. Подожди и проезжай" },
	l_pulse = { "It explodes. Wait, then go", "Взрывается. Подожди и проезжай" },
	l_drop = { "Stay out of the red circle", "Объезжай красный круг" },
	l_mud = { "It's slow here. Go around", "Здесь медленно. Объезжай" },
	l_bounce = { "Drive onto the jump pad", "Заезжай на батут" },
	l_ramp = { "Drive onto the ramp", "Заезжай на трамплин" },
	l_duck = { "Duck", "Пригнись" },
	l_ball = { "Get out of its way", "Уйди с его пути" },
	l_thin = { "Thin ice. Get off fast", "Тонкий лёд. Быстро съезжай" },
	l_slab = { "It sinks. Keep changing lanes", "Тонет. Меняй полосу" },
	l_fall = { "Jump over the trunk", "Прыгай через ствол" },
	l_crack = { "Hit the cracked glass", "Бей в треснувшее стекло" },
	l_pit = { "It pulls you in. Get to the side", "Затягивает. Уходи вбок" },
	l_column = { "It rolls at you. Change lane", "Катится на тебя. Смени полосу" },
	l_jelly = { "Bounce over the wall", "Отсюда перелетишь стену" },
	l_wheel = { "Jump over the arm", "Прыгай через лапу" },
	l_flame = { "Go where it's not hot", "Езжай, где не горячо" },
	l_cap = { "Coins up there", "Наверху монеты" },
	l_vine = { "Vines grab you. Go around", "Лозы хватают. Объезжай" },
	l_portal = { "Take the green one", "Тебе в зелёный" },
	l_float = { "No road here. You float", "Дороги нет. Ты летишь" },
	l_egg = { "Grab the egg", "Хватай яйцо" },
	l_power = { "Grab the power-up", "Хватай бонус" },
	l_giant = { "Stay off the stripes", "Объезжай полосы" },
	l_wild = { "Wild pet. Stay behind it to catch it", "Дикий зверь. Держись за ним, чтобы поймать" },
	hint_nitro = { "Boost is ready", "Рывок готов" },
	hint_nest = { "Your egg is ready", "Яйцо готово" },
	potions = { "Potions", "Зелья" },
	potion_stop = { "Time stops when you leave the game", "Выйдешь из игры, и время встанет" },
	st_potion_speed = { "Speed grows ×2 for 15 min", "Скорость растёт ×2, 15 мин" },
	st_potion_coins = { "Coins ×2 for 15 min", "Монеты ×2, 15 мин" },
	st_potion_luck = { "Rare pets more often, 15 min", "Редкие питомцы чаще, 15 мин" },
	g_potion = { "You got a potion", "У тебя есть зелье" },
	g_potion_d = { "Drink it here when you want. Time runs only while you play", "Пей, когда захочешь. Время идёт, только пока ты в игре" },
	potion_speed = { "Speed potion", "Зелье скорости" },
	potion_coins = { "Coin potion", "Зелье монет" },
	potion_luck = { "Luck potion", "Зелье удачи" },
	use = { "Use", "Выпить" },
	friend_boost = { "Friends: +%d%% coins", "Друзья: +%d%% монет" },
	index_bonus = { "Speed +%d%%", "Скорость +%d%%" },
	week = { "This week", "За неделю" },
	rebirths = { "Rebirths", "Перерождения" },
	eggs_lost = { "No room for %d more eggs", "Не влезло яиц: %d" },
	caught = { "%s caught you", "%s хватает тебя" },
	combo = { "Combo %d", "Комбо %d" },
	combo_coins = { "Coins ×%s", "Монеты ×%s" },
	rage = { "Rage", "Ярость" },
	shield_up = { "Shield", "Щит" },
	magnet_up = { "Magnet", "Магнит" },
	mud = { "Slowed", "Медленно" },
	vine = { "Swipe to break free", "Дёргай вбок и вырвешься" },
	wild_near = { "Wild pet ahead", "Впереди дикий зверь" },
	tamed = { "You caught %s", "Пойман: %s" },
	escaped = { "It got away", "Сбежал" },
	lasso = { "Catch it", "Поймать" },
	lasso_info = { "%s is getting away", "%s убегает" },
	goal_record = { "%s m to your record", "До рекорда %s м" },
	goal_zone = { "%s m to %s", "%s м до мира «%s»" },
	goal_wild = { "%s m to %s", "%s м до %s" },
	tracks = { "Worlds", "Миры" },
	world_go = { "Start here", "Старт отсюда" },
	world_gate = { "%s opens at speed %s", "%s: нужна скорость %s" },
	world_have = { "%s / %s", "%s / %s" },
	world_ride = { "Ride there: %s / %s m", "Доедь: %s / %s м" },
	world_next = { "Next world: %s %s / %s", "Откроется %s: %s / %s" },
	world_coins = { "×%s coins", "×%s монет" },
	tracks_none = { "Empty", "Никого" },
	tracks_new = { "New track in %s", "Новая трасса через %s" },
	trade_new = { "New items in %s", "Новый товар через %s" },
	sky = { "%s: %s, %s left", "%s: %s, ещё %s" },
	track_by = { "%s changed the track", "%s меняет трассу" },
	track_new = { "New track. %s, %s", "Новая трасса. %s, %s" },
	all_caught = { "All caught", "Все пойманы" },
	garage = { "Sleds", "Сани" },
	wear = { "Use", "Выбрать" },
	worn = { "In use", "Выбраны" },
	garage_zone = { "Reach %s", "Доедь: %s" },
	s_look = { "Skin only", "Только скин" },
	s_shields = { "Shields", "Щиты" },
	s_basket = { "Egg slots", "Места для яиц" },
	s_tufts = { "Yeti fur %d/%d", "Шерсть йети %d/%d" },
	s_album = { "Complete the pet index", "Собери всю коллекцию" },
	trade = { "Trader", "Торговец" },
	sold_out = { "Sold out", "Продано" },
	treat = { "Treat", "Вкусняшка" },
	tuft = { "Yeti fur", "Шерсть йети" },
	feed = { "Feed", "Кормить" },
	fuse_all = { "Merge all", "Соединить все" },
	fused = { "New pets: %d", "Новых питомцев: %d" },
	age = { "Level %d", "Уровень %d" },
	level_up = { "%s is level %d", "%s: уровень %d" },
	crack = { "Tap the egg", "Жми на яйцо" },
	caught_wild = { "Caught", "Пойман" },
	step_done = { "Done", "Готово" },
	album_done = { "%d pets found", "Найдено питомцев: %d" },
	rebirth_keep = { "You keep", "Останется" },
	rebirth_lose = { "You lose", "Обнулится" },
	j_hatch = { "Open eggs", "Открой яйца" },
	j_drill = { "Train a pet", "Потренируй питомца" },
	j_far = { "Reach %s m", "Проедь %s м" },
	j_sled = { "Buy the %s", "Купи: %s" },
	j_wild = { "Catch a wild pet", "Поймай дикого зверя" },
	j_tread = { "Buy treadmill %s", "Купи дорожку %s" },
	j_near = { "Drive close to obstacles", "Проедь впритирку" },
	j_up = { "Upgrade your sled", "Улучши сани" },
	j_level = { "Get a pet to level %s", "Подними питомца до уровня %s" },
	j_rebirth = { "Rebirth once", "Переродись" },
	j_combo = { "Get a combo of %s", "Собери комбо %s" },
	j_smash = { "Break obstacles", "Ломай препятствия" },
	j_index = { "Fill the pet index", "Заполни коллекцию" },
	j_fuse = { "Merge 4 pets", "Соедини 4 питомцев" },
	j_event = { "Go 800 m while the Yeti is awake", "Проедь 800 м, пока йети не спит" },
	j_trade = { "Buy from the trader", "Купи у торговца" },
	run_here = { "Train here", "Тренируйся здесь" },
	run_sled = { "Sled speed %s", "Сани: скорость %s" },
	hint_mill = { "Catch paws to gain Speed faster", "Лови лапки, скорость растёт быстрее" },
	play = { "Play", "Играть" },
	stop = { "Stop", "Стоп" },
	mill_keys = { "A, D and Space", "A, D и пробел" },
	mill_touch = { "Swipe or tap", "Проведи вбок или нажми" },
	mill_pad = { "Stick and A", "Стик и A" },
	mill_catch = { "Catch the paws", "Лови лапки" },
	mill_left = { "Go left", "Беги влево" },
	mill_right = { "Go right", "Беги вправо" },
	mill_left_touch = { "Swipe left", "Проведи влево" },
	mill_right_touch = { "Swipe right", "Проведи вправо" },
	mill_jump = { "Jump", "Прыгай" },
	mill_jump_touch = { "Swipe up to jump", "Проведи вверх, чтобы прыгнуть" },
	mill_faster = { "Faster now", "Теперь быстрее" },
	mill_open = { "New world is open", "Открыт новый мир" },
	sec = { "%s s", "%s с" },
	first = { "Do this first", "Сначала это" },
	st_tread = { "Speed grows faster", "Скорость растёт быстрее" },
	st_runners = { "Your sled goes faster", "Сани едут быстрее" },
	st_sled = { "Faster and stronger", "Быстрее и прочнее" },
	st_magnet = { "Grabs coins from farther away", "Дальше тянет монеты" },
	st_nitro = { "Boost lasts longer", "Рывок длится дольше" },
	st_team_n = { "Team", "Команда" },
	st_team = { "More pets, more Speed", "Больше зверей, больше скорости" },
	st_drill_n = { "Pet training", "Тренировка" },
	st_drill = { "Makes a pet stronger", "Зверь станет сильнее" },
	st_drill_no = { "Resting", "Отдыхают" },
	st_fuse = { "4 same pets make 1 stronger", "4 одинаковых станут 1 сильным" },
	st_rebirth = { "Speed always grows faster", "Скорость всегда растёт быстрее" },
	st_rebirth_at = { "Opens at Speed %s", "Нужна скорость %s" },
	st_have = { "You have %d", "Есть: %d" },
	st_potion = { "Speed grows ×2 for 15 min", "Рост скорости ×2 на 15 мин" },
	why_gate = { "You need Speed %s to go on", "Дальше нужна скорость %s" },
	why_slow = { "%s is faster than you", "%s быстрее тебя" },
	why_crash = { "You hit %d obstacles", "Ударов о препятствия: %d" },
	why_boost = { "Boost breaks obstacles", "На рывке удары не страшны" },
	why_basket = { "Not all eggs fit in", "Не все яйца влезли" },
	why_run = { "Run on your treadmill", "Беги на своей дорожке" },
	why_go = { "Run", "Бежать" },
	why_done = { "Bought. Try again", "Куплено. Попробуй ещё" },
	mill_got = { "+%s speed from paws", "+%s скорости за лапки" },
	mill_streak = { "Streak %d", "Серия %d" },
	mill_record = { "best %d", "рекорд %d" },
	too_early = { "Not yet", "Ещё рано" },
	late_help = { "All pets are max level. Take this instead", "Все питомцы на максимуме. Держи взамен" },
	too_late = { "Too late", "Уже поздно" },
	taken = { "Already claimed", "Уже забрано" },
	nest_empty = { "No egg here", "Здесь нет яйца" },
	last_pet = { "You need at least one pet", "Нужен хотя бы один питомец" },
	gone = { "You don't have this", "У тебя этого нет" },
	none_left = { "None left", "Больше нет" },
	slow = { "Need more speed", "Нужно больше скорости" },
	busy = { "Wait a second", "Секунду" },
	no_link = { "No connection. Try again", "Нет связи. Попробуй ещё раз" },
	code_wait = { "Too many tries. Wait a bit", "Слишком много попыток. Подожди" },
	z_snow = { "Snow Valley", "Снежная долина" },
	z_pine = { "Pine Forest", "Сосновый лес" },
	z_crystal = { "Crystal Cave", "Кристальная пещера" },
	z_desert = { "Desert", "Пустыня" },
	z_candy = { "Candy Land", "Сладкая страна" },
	z_lava = { "Volcano", "Вулкан" },
	z_shroom = { "Mushroom Forest", "Грибной лес" },
	z_space = { "Space", "Космос" },
	-- Магазин: что даёт товар, одной строкой
	training = { "Speed", "Скорость" },
	pack_bond = { "As strong as your best pet", "Сила как у лучшего питомца" },
	buy = { "Buy", "Купить" },
	w_SpeedX2 = { "Speed grows 2x faster", "Скорость растёт в 2 раза быстрее" },
	w_CoinsX2 = { "2x coins from every race", "В 2 раза больше монет" },
	w_PackLeader = { "2 more pets in your team", "Ещё 2 питомца в команду" },
	w_Vip = { "+20% speed and coins, 1 free call per race", "+20% скорости и монет, 1 зов Бо за заезд" },
	w_Nests = { "Open 6 eggs at once", "6 яиц сразу" },
	w_Magnet = { "Grabs coins from half the track", "Тянет монеты с половины трассы" },
	w_Drakkar = { "Dragon skin for your sled", "Скин дракона для саней" },
	w_Lucky = { "+50% luck for rare pets", "+50% удачи на редких" },
	w_TrackReroll = { "New wild pets and trader items for everyone", "Новые звери и товары торговца для всех" },
	w_TrainHour = { "1 hour of training right now", "Час тренировки сразу" },
	w_CoinsS = { "Same as 15 best races", "Как за 15 лучших заездов" },
	w_CoinsM = { "Same as 60 best races", "Как за 60 лучших заездов" },
	w_CoinsL = { "Same as 200 best races", "Как за 200 лучших заездов" },
	w_Potions = { "3 speed and 3 coin potions", "3 скорости и 3 монет" },
	w_YetiEvent = { "Bonus eggs for the whole server", "Яйца в подарок всему серверу" },
	-- Тренировка вдвоём
	train = { "Train", "Тренировать" },
	drill_resting = { "Resting %s", "Отдых %s" },
	drill_adult = { "Max level", "Максимум" },
	drill_tap = { "Tap to pull", "Жми, чтобы тянуть" },
	drill_sign = { "Tap the number", "Жми на число" },
	drill_flag = { "Treat at %d m", "Вкусняшка на %d м" },
	drill_got = { "You got a treat", "Вкусняшка твоя" },
	drill_first = { "First %d m", "Впервые %d м" },
	drill_short = { "%s m to the flag", "До флага %s м" },
	drill_next = { "Next", "Дальше" },
	drill_wait = { "Your team is resting. Ready in %s", "Команда отдыхает. Готова через %s" },
	drill_grown_all = { "All your pets are max level", "Все питомцы на максимуме" },
	drill_tired = { "Tired. Wait for the next track", "Устал. Отдохнёт к новой трассе" },
	drill_max = { "Already max level", "Уже максимум" },
	drill_late = { "%s is level %d", "%s: уровень %d" },
	film_egg = { "Just one egg. He won't notice.", "Всего одно яйцо. Он не заметит." },
	film_noticed = { "He noticed.", "Заметил." },
	gate_left = { "%s to go", "ещё %s" },
	tap_skip = { "Tap to skip", "Нажми, чтобы пропустить" },
	skip = { "Skip", "Пропустить" },
	tap_close = { "Tap to go back", "Нажми, чтобы вернуться" },
}

local L = {}
L.ru = false -- русские строки, выбирает L.choose до постройки экрана

-- Перевод включают в настройках. Русский из наших строк, остальные языки переводит Roblox (тогда ответ true), без перевода всё по-английски.
-- У кого сам Roblox на английском, тому второй язык русский.
local NAMES = { es = "Español", pt = "Português", fr = "Français", de = "Deutsch", it = "Italiano", pl = "Polski", tr = "Türkçe", id = "Indonesia", vi = "Tiếng Việt", th = "ไทย", ja = "日本語", ko = "한국어", zh = "中文", ar = "العربية" } :: { [string]: string }
function L.other(locale: string): string
	return NAMES[string.lower(string.sub(locale, 1, 2))] or "Русский"
end
function L.choose(on: boolean, locale: string): boolean
	L.ru = on and L.other(locale) == "Русский"
	return on and not L.ru
end

-- Строка другого языка: по ней экран переписывают без перезахода. Имена зверей и вещей приходят из L.name, их запоминаем.
local named: { [any]: boolean } = {}
local function lua(text: string): string
	return (string.gsub(string.gsub(string.gsub(text, "%%[sd]", "\1"), "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"), "\1", "(.+)"))
end
function L.turner(): (string) -> string?
	local from, to = if L.ru then 1 else 2, if L.ru then 2 else 1 -- язык уже переключён, на экране ещё прежний
	local exact: { [string]: string }, forms = {}, {} :: { { string } }
	for _, row in TEXT do
		if string.find(row[from], "%%[sd]") then
			table.insert(forms, { "^" .. lua(row[from]) .. "$", (string.gsub(row[to], "%%d", "%%s")) })
		else
			exact[row[from]] = row[to]
		end
	end
	for row in named do
		exact[if L.ru then row.en else row.ru] = if L.ru then row.ru else row.en
	end
	table.sort(forms, function(a: { string }, b: { string })
		return #a[1] > #b[1] -- «%s из %s» не должна съесть длинную строку
	end)
	return function(text: string): string?
		if exact[text] then
			return exact[text]
		end
		for _, form in forms do
			local got = { string.match(text, form[1]) }
			if got[1] then
				for i, part in got do
					got[i] = exact[part :: string] or part
				end
				return string.format(form[2], table.unpack(got))
			end
		end
		return nil
	end
end

function L.t(key: string, ...: any): string
	local row = TEXT[key]
	local text = if row then row[if L.ru then 2 else 1] else key
	return if select("#", ...) > 0 then string.format(text, ...) else text
end

-- Имя из таблиц данных: у записи есть поля en и ru.
function L.name(row: any): string
	named[row] = true
	return if L.ru then row.ru else row.en
end

-- Имя хранителя мира.
function L.guard(id: string): string
	local row = PetData.pets[id]
	return if row then L.name(row) else L.t(id)
end

-- Имя предмета из сумки: яйца из таблицы яиц, остальное из текстов.
function L.item(id: string): string
	return if Eggs.eggs[id] then L.name(Eggs.eggs[id]) else L.t(id)
end

-- Числа по-русски: дробь через запятую, тысячи через неразрывный пробел. По-английски 12,480 и 1.5.
local function dot(text: string): string
	return if L.ru then (string.gsub(text, "%.", ",")) else text
end
function L.percent(n: number): string
	return dot(string.format("%.1f", n)) .. "%"
end

-- Дробное число: не больше digits знаков, лишние нули отброшены.
function L.dec(n: number, digits: number): string
	local text = string.format(`%.{digits}f`, n)
	return dot(if string.find(text, ".", 1, true) then (string.gsub(string.gsub(text, "0+$", ""), "%.$", "")) else text)
end

-- Расстояние целиком.
function L.far(n: number): string
	local text = tostring(math.floor(n))
	while true do
		local out, count = string.gsub(text, "^(%d+)(%d%d%d)", if L.ru then "%1\u{A0}%2" else "%1,%2")
		text = out
		if count == 0 then
			return text
		end
	end
end

local SUFFIX = { "K", "M", "B", "T", "Qa", "Qi" }
function L.num(n: number): string
	if n < 1000 then
		return if n < 100 and n % 1 > 0.05 then dot(string.format("%.1f", n)) else tostring(math.floor(n))
	end
	local i = math.min(#SUFFIX, math.floor(math.log10(n) / 3))
	local v = n / 1000 ^ i
	return dot(string.format(if v < 10 then "%.2f" elseif v < 100 then "%.1f" else "%.0f", math.floor(v * 100) / 100)) .. SUFFIX[i]
end

function L.time(sec: number): string
	sec = math.max(0, math.ceil(sec))
	if sec >= 3600 then
		return string.format("%d:%02d:%02d", sec // 3600, sec % 3600 // 60, sec % 60)
	end
	return string.format("%d:%02d", sec // 60, sec % 60)
end

return L
