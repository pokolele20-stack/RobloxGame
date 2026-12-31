-- Дорога с вопросом на сервере: исход решает он, в ленту годится только он, счастливое яйцо доходит до гнезда и вылупляется.
-- Дописывается после начала pairserver.luau (там сервер, игроки, call, last, count, wipe). Запуск: bash tools/test/askserver.sh, мир леса: ZONE=2 bash tools/test/askserver.sh (Fork.WORLDS включает сама).
local ZONE = 1
local Fork, Ask, Track, Zones, Eggs, Balance = require(RS.Shared.Fork), require(RS.Shared.Ask), require(RS.Shared.Track), require(RS.Shared.Zones), require(RS.Shared.Eggs), require(RS.Shared.Balance)
local Inventory, PetData = require(LF.Inventory), require(RS.Shared.PetData)
Fork.ASK, Fork.EACH, Fork.WORLDS[ZONE] = true, 1, true
local COMMON = ({ "egg_snow", "egg_pine" })[ZONE]
local LUCKY = (string.gsub(COMMON, "^egg_", "egg_lucky_"))
local STEP = 1 / 60
for _, id in require(RS.Shared.Lesson).IDS do da.Learned[id] = 9 db.Learned[id] = 9 end
da.Runs = 9
local roll, real = nil, Ask.roll
Ask.roll = function(x) return roll or real(x) end -- исход задаёт проверка
local function news(p) for i = #(inbox[p] or {}), 1, -1 do if inbox[p][i][1] == "Run.Ask" then return inbox[p][i][2], inbox[p][i][3] end end return nil end
local seed, f
for try = 1, 400 do
	for _, one in Track.forksOf(try) do if one.ask and one.zone == ZONE and one.from > 1500 then seed, f = try, one break end end
	if f then break end
end
workspace:SetAttribute("TrackSeed", seed)
local pace = Balance.paceAt(f.from)
-- Свой заезд: копия клиента и лента.
local function begin(p)
	Runs.leave(p) wipe() now += 100
	local r = call(p, "Run.Start", 1) assert(r.ok, r.code)
	local d = r.data
	local s = Sim.new(d.seed, d.stats, d.intro, d.done, d.home, d.open, d.calm, d.learn)
	local me = { p = p, s = s, reel = Tape.new(), channel = "Run.Tape" }
	now += 60 -- запас часов: ленту подставляем быстрее, чем едут сани
	for _, one in { s, Runs.sim(p) } do one.d, one.lead, one.ghost, one.wild, one.giant, one.lane, one.x = f.from - 10, 100, 0, nil, nil, f.ask, f.ask * 18 one.chunks = {} one.zone = ZONE one.v = pace one.giantNext, one.wildNext = 1e9, 1e9 end
	return me
end
local function send(me) if me.reel.n > 0 then local part, b = Tape.cut(me.reel, me.s) calls[me.channel].handler(me.p, part, b) end end
-- Едет, пока keep. answer: что вписать в ленту (nil: ничего). Возвращает, на каком расстоянии от начала дороги ответ стал известен.
local function drive(me, keep, answer)
	local put, saw, felt = false, {}, 0
	while keep(me.s) do
		now += STEP
		local input = { steer = 0, jump = false, nitro = false }
		me.s.lead, me.s.ghost = math.max(me.s.lead, 60), 9 Runs.sim(me.p).lead, Runs.sim(me.p).ghost = me.s.lead, 9
		if me.s.ask and me.s.ask.pull then felt += STEP if felt > 0.5 then input.steer, felt = -me.s.ask.pull, 0 end else felt = 0 end -- малинник: оттаскивает от ягод
		if answer and not put and me.s.ask and not me.s.ask.what and news(me.p) then input.help, put = answer(news(me.p)), true end
		local dt, eaten = Tape.write(me.reel, STEP, STEP, input)
		local asked = false
		Tape.ride(me.s, dt, eaten, function(_, events) for _, e in events do saw[e.kind] = e.value or true if e.kind == "ask" then asked = true end end end)
		if asked or Tape.full(me.reel) then send(me) end
	end
	send(me)
	return saw
end
local honest = function(_, what) return what and Ask.MARK + what end
local past = function(s) return s.d < f.to and not s.caught end
local same = function(me) local s = Runs.sim(me.p) return s and s.d == me.s.d and s.x == me.s.x and s.coins == me.s.coins and #s.eggs == #me.s.eggs end
local function calm() for k in signals do if k ~= "late" then return false end end return true end -- late: часы перемотаны нарочно
local ran, why = xpcall(function()
	-- Яйцо: весь путь.
	roll = Ask.EGG
	local me = begin(a)
	da.Nests = {} local have = Inventory.Count(a, LUCKY)
	drive(me, function(s) return s.d < f.at - 5 end) check("до въезда об исходе ни слова", news(a) == nil)
	local saw = drive(me, past, honest)
	check("ответ один, с номером развилки", count(a, "Run.Ask") == 1 and (news(a)) == f.id, count(a, "Run.Ask"))
	check("яйцо: клиент и сервер сошлись", same(me) and saw.answer == Ask.EGG and saw.lucky, saw.answer)
	check("заслонка не ругается", calm(), next(signals))
	Runs.sim(a).eggs = table.clone(Runs.sim(a).eggs) for _, one in { me.s, Runs.sim(a) } do table.insert(one.eggs, 1, 1000 * 30 + 1) table.insert(one.eggs, 1, 1000 * 31 + 1) table.insert(one.eggs, 1, 1000 * 32 + 1) end
	while not me.s.caught do now += STEP for _, one in { me.s, Runs.sim(a) } do one.lead, one.ghost, one.grace, one.shields = 0.01, 0, 0, 0 end local dt, eaten = Tape.write(me.reel, STEP, STEP, { steer = 0, jump = false, nitro = false }) Tape.ride(me.s, dt, eaten) if me.reel.n > 250 then send(me) end end
	now += 60 local part, b = Tape.cut(me.reel, me.s)
	local his = Runs.sim(a)
	local r = call(a, "Run.Finish", part, b)
	check("финиш", r.ok, r.code)
	local got = r.ok and r.data.eggs or {}
	check("в корзине первым счастливое, остальные обычные", got[1] == LUCKY and table.find(got, LUCKY, 2) == nil, table.concat(got, ","))
	check("корзина не больше своей", r.data.lost == #his.eggs - me.s.stats.basket, `{#got} и {r.data.lost} из {#his.eggs}: {table.concat(his.eggs, " ")} у клиента {table.concat(me.s.eggs, " ")}`)
	local nest = nil for i, one in da.Nests do if one.egg == LUCKY then nest = i end end
	check("счастливое в гнезде", nest ~= nil or Inventory.Count(a, LUCKY) == have + 1, nest)
	if not nest then da.Nests = {} Pets.fillNests(a) for i, one in da.Nests do if one.egg == LUCKY then nest = i end end end
	da.Hatched = 5 da.Nests[nest].at = 0
	local h = call(a, "Nest.Open", nest)
	check("вылупился зверь этого мира", h.ok and table.find((function() local out = {} for _, t in Eggs.eggs[COMMON].tiers do for _, item in t.items do table.insert(out, item.id) end end return out end)(), h.data.s) ~= nil, h.ok and h.data.s or h.code)
	-- Гора и беда.
	for _, what in { Ask.HEAP, Ask.WOE } do
		roll = what me = begin(a) local before = me.s.coins
		saw = drive(me, past, honest)
		if what == Ask.WOE and ZONE == 2 then check("звери тянули к ягодам, каюр оттащил", saw.tug and saw.yank) end
		check("сошлось " .. what, same(me) and saw.answer == what and calm(), `{next(signals)} монет {me.s.coins - before}`)
	end
	-- Обман: беда выпала, а в ленту вписана гора.
	roll = Ask.WOE me = begin(a) drive(me, past, function() return Ask.MARK + Ask.HEAP end)
	check("чужой исход не принят", signals.help == 1 and Runs.sim(a).coins < me.s.coins and #Runs.sim(a).eggs == 0, `{Runs.sim(a).coins} против {me.s.coins}`)
	-- Скрыл ответ: беда.
	roll = Ask.HEAP me = begin(a) saw = drive(me, past) check("скрыл ответ: неприятность", saw.answer == Ask.WOE and same(me), saw.answer)
	-- Старый ответ не годится на другой дороге.
	roll = Ask.EGG me = begin(a) drive(me, past) check("вписать позже нельзя", (function() me.s.d += 0 local dt, eaten = Tape.write(me.reel, STEP, STEP, { steer = 0, jump = false, nitro = false, help = Ask.MARK + Ask.EGG }) Tape.ride(me.s, dt, eaten) send(me) return Runs.sim(a) and #Runs.sim(a).eggs == 0 end)())
	Runs.leave(a)
	-- Доли.
	roll = nil local n = { 0, 0, 0 } local rnd = Random.new(4) for _ = 1, 1e5 do n[real(rnd:NextNumber())] += 1 end
	check("доли 30, 10 и 60", math.abs(n[1] - 3e4) < 700 and math.abs(n[2] - 1e4) < 500, table.concat(n, " "))
	-- Удача: редких из счастливого яйца заметно больше.
	local lucky, plain = Eggs.eggs[LUCKY], Eggs.eggs[COMMON]
	local rare = { 0, 0 } for i, egg in { plain, lucky } do for _ = 1, 40000 do local id = Eggs.species(egg, egg.luck, rnd:NextNumber()) if PetData.pets[id].rarity >= 3 then rare[i] += 1 end end end
	check("удача больше", rare[2] > rare[1] * 1.5, `{rare[1] / 400} % и {rare[2] / 400} %`)
end, function(e) return tostring(e) .. debug.traceback() end)
check("без ошибок", ran, why)
local bad = {} for _, line in log do if string.sub(line, 1, 4) == "FAIL" then table.insert(bad, line) end end
print(table.concat(log, "\n")) print(if fails == 0 then "ВСЁ ПРОШЛО" else `плохо {fails}`)
if fails > 0 then error("askserver") end
