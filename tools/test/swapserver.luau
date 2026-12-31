-- Дописывается после начала pairserver.luau: там сервер, игроки а (хозяин саней) и б, call, last, count, wipe, board2.
local Hills, Zones, Track = require(RS.Shared.Hills), require(RS.Shared.Zones), require(RS.Shared.Track)
local STEP = 1 / 60
for _, id in require(RS.Shared.Lesson).IDS do da.Learned[id] = 9 end -- уроки пройдены: пока идёт урок, местами не меняются
-- Игрок за рулём: своя копия заезда и лента, которую он пишет сам. part: с какого куска.
local function pilot(p, sim, part)
	local reel = Tape.new() reel.part = part or 1
	return { p = p, s = sim, reel = reel }
end
local function send(me) local part, b = Tape.cut(me.reel, me.s) calls["Pair.Drive"].handler(me.p, part, b) return part end
local function step(me, input, hush)
	input = input or { steer = 0, jump = false, nitro = false }
	input.steer, input.jump, input.nitro = input.steer or 0, input.jump or false, input.nitro or false
	now += STEP
	local hands = me.s.hands
	local dt, eaten = Tape.write(me.reel, STEP, STEP, input)
	Tape.ride(me.s, dt, eaten)
	if not hush and (Tape.full(me.reel, true) or me.s.caught or me.s.quit or me.s.hands ~= hands) then send(me) end
end
local function start()
	check("вместе", board2().ok) call(a, "Pair.Ready") call(b, "Pair.Ready") now += 5
	local r = last(a, "Pair.Start").run
	local me = pilot(a, Sim.new(r.seed, r.stats, r.intro, r.done, r.home, r.open, r.calm))
	Foe.begin(me.s)
	return me
end
-- Обе копии сразу у горки: ехать до неё незачем.
local function jump(me, d)
	if me.reel.n > 0 then send(me) end
	for _, s in { me.s, Runs.sim(a) or Runs.sim(b) } do s.d, s.lead, s.ghost, s.wild, s.giant = d, 100, 0, nil, nil s.chunks = {} s.zone = Zones.indexAt(d) end
	me.s.wildNext = Runs.sim(a) and Runs.sim(a).wildNext or me.s.wildNext
end
local hill = Hills.list[1]
local function climb(me) jump(me, hill.from + 5) step(me) send(me) end
local function agree() call(a, "Pair.Ask") call(b, "Pair.Ask") end
-- Договорились и перелетели. Возвращает того, кто теперь рулит.
local function change(me)
	agree()
	step(me, { swap = 1 })
	while me.s.d <= Hills.at(me.s.d).lip do step(me) end
	if me.reel.n > 0 then send(me) end
	while me.s.swap do step(me, nil, true) end
	send(me)
	return pilot(if me.p == a then b else a, Sim.copy(me.s), me.reel.part)
end
local function calm() local out = {} for k, v in signals do if k ~= "late" then table.insert(out, k .. " " .. v) end end return #out == 0, table.concat(out, ", ") end
local function idle(p) return not Runs.isRunning(p) and p:GetAttribute("Rides") == nil and p:GetAttribute("Pal") == nil and p:GetAttribute("Ride") == nil end
local function close() for _, p in { a, b } do Runs.leave(p) end end

local ran, why = xpcall(function()
-- Согласие
local me = start() table.clear(signals)
step(me) agree() check("не на горке ничего не происходит", count(a, "Pair.Swap") == 0 and count(b, "Pair.Swap") == 0)
climb(me)
call(a, "Pair.Ask") check("попросил один: второй видит", count(b, "Pair.Swap") == 1 and last(b, "Pair.Swap") == false and count(a, "Pair.Swap") == 0)
for _ = 1, 30 do step(me) end check("без второго ничего", not Runs.sim(a).swap)
call(b, "Pair.Ask") check("согласны оба: разрешение каюру", last(a, "Pair.Swap") == true, last(a, "Pair.Swap"))
local helped = count(a, "Pair.Help") call(b, "Pair.Hit", 1) check("решено: снежки до земли не в счёт", count(a, "Pair.Help") == helped)
step(me, { swap = 1 }) while me.s.d < hill.lip do step(me) end
send(me) check("на сервере обмен идёт", Runs.sim(a).swap == hill.id)
while me.s.swap do step(me, nil, true) end
local from = count(b, "Pair.Tape") send(me)
check("полёт пришёл другу одним куском", count(b, "Pair.Tape") == from + 1)
check("руль у друга", b:GetAttribute("Pal") == 1 and a:GetAttribute("Rides") == 2 and b:GetAttribute("Rides") == nil and a:GetAttribute("Pal") == nil and string.match(b:GetAttribute("Ride") or "", "^1|") ~= nil, b:GetAttribute("Ride"))
local you = pilot(b, Sim.copy(me.s), me.reel.part)
local d0 = Runs.sim(a).d
step(me, nil, true) send(me) check("прежний каюр ленту больше не пишет", Runs.sim(a).d == d0)
calls["Run.Tape"].handler(a, you.reel.part, (function() local t = Tape.new() Tape.write(t, STEP, STEP, { steer = 1, jump = false, nitro = false }) local _, x = Tape.cut(t, me.s) return x end)())
check("и другим каналом тоже", Runs.sim(a).d == d0)
from = count(a, "Pair.Tape")
for i = 1, 120 do step(you, { steer = if i % 40 == 0 then Sim.toward(you.s, if i % 80 == 0 then 0 else 18) else 0 }) end if you.reel.n > 0 then send(you) end
check("друг рулит, хозяин видит", Runs.sim(a).d == you.s.d and Runs.sim(a).x == you.s.x and count(a, "Pair.Tape") > from, Runs.sim(a).d)
now += 1 helped = count(b, "Pair.Help") call(a, "Pair.Throw", 1, 0, 0) call(a, "Pair.Hit", 2)
check("хозяин сзади кидает и попадает", count(b, "Pair.Help") == helped + 1 and last(b, "Pair.Help") == 2 and count(b, "Pair.Thrown") == 1)
now += 1 local own = count(a, "Pair.Help") call(b, "Pair.Hit", 2) check("из-за руля не попасть", count(a, "Pair.Help") == own)
step(you, { help = 2 }) for _ = 1, 20 do step(you) end
check("сторож молчит", calm())
-- Глыба после смены: отбивает хозяин, он теперь сзади
if you.reel.n > 0 then send(you) end
for _, x in { you.s, Runs.sim(a) } do x.foe = { id = 77, zone = x.zone, t = Foe.HIT, d = x.d, over = false } end
helped = count(b, "Pair.Help") call(b, "Pair.Bat", 8) check("из-за руля глыбу не отбить", count(b, "Pair.Help") == helped and count(a, "Pair.Help") == own)
call(a, "Pair.Bat", 8) check("хозяин сзади отбил глыбу", count(b, "Pair.Help") == helped + 1 and last(b, "Pair.Help") == 8)
step(you, { help = 8 }) while not you.s.foe.over do step(you) end if you.reel.n > 0 then send(you) end
check("отбитая глыба одна у всех", Runs.sim(a).foe.over and Runs.sim(a).foe.back == 8 and Runs.sim(a).aid == you.s.aid and calm(), (select(2, calm())))
for _, x in { you.s, Runs.sim(a) } do x.foe = nil end
-- Обратно на второй горке
hill = Hills.list[2] climb(you) you.s.nearCount += 7 Runs.sim(a).nearCount += 7
local back = change(you)
check("поменялись обратно", a:GetAttribute("Pal") == 2 and b:GetAttribute("Rides") == 1 and b:GetAttribute("Ride") == nil and back.p == a)
for _ = 1, 60 do step(back) end send(back) check("хозяин снова рулит", Runs.sim(a).d == back.s.d)
local cash, had, best, others = Cur.Get(a, "Coins"), Cur.Get(b, "Coins"), da.Best, db.Best
now += 500 local r = call(a, "Run.Finish", back.reel.part, buffer.create(8)) local e = last(b, "Pair.End")
check("итог обоим, метры одни", r.ok and e and e.distance == r.data.distance and e.coins > 0, `{r.code or r.data.distance} и {e and e.distance}`)
check("каждый получил своё", Cur.Get(a, "Coins") - cash == r.data.coins and Cur.Get(b, "Coins") - had == e.coins, `{r.data.coins} и {e.coins}`)
check("рекорд друга не тронут", db.Best == others) check("все свободны", idle(a) and idle(b))

-- Горячее яйцо после смены: рулит друг, поэтому держит и ловит яйцо хозяин, а ответ вписывает в ленту друг
-- Яйцо здесь кладётся руками, мимо Egg3.place, поэтому трасса берётся та, где там, где оно катится, нет великана, дикого зверя и развилки: с ними оно не катится.
local quiet = 0
do
	local from = Hills.list[1].lip
	local to = from + 10 * require(RS.Shared.Balance).paceAt(from)
	local function free(seed)
		if Track.giantAt(Track.giantsOf(seed), from, to) or Track.forkBusy(seed, from, to) then return false end
		for _, w in Track.wildOf(seed) do if w.pet ~= "" and w.d > from - 1500 and w.d < to then return false end end
		return true
	end
	repeat quiet += 1 until free(quiet) or quiet > 300
	check("нашлась спокойная трасса", quiet <= 300, quiet)
end
for _, way in { "довезли", "поймали", "упустил", "друг бросил руль" } do
	workspace:SetAttribute("TrackSeed", quiet)
	hill = Hills.list[1] me = start() climb(me) you = change(me) table.clear(signals)
	for _, d in { da, db } do d.HotEgg = { Day = 0, Got = 0 } end
	local v = you.s.stats.cruise
	local spec = { zone = 1, lane = 0, side = 1, at = you.s.d + v * 3, goal = you.s.d + v * 22, gate = false }
	for _, x in { you.s, Runs.sim(a) } do x.held, x.lead, x.foeAt, x.plans, x.giantNext, x.wildNext = 999, 90, nil, {}, 0, x.wildNext Sim.clear(x, { 0, 9000 }) Sim.clear(x, { 0, 9000 }, "road") Egg3.begin(x, spec, Sim.clear) end
	local function mode() return you.s.egg3 and you.s.egg3.mode end
	local function go(secs, done, steer) for i = 1, secs * 60 do if done() then break end step(you, { steer = if steer then steer(i) else Sim.toward(you.s, 0) }) end if you.reel.n > 0 then send(you) end end
	go(12, function() return mode() == "hold" end) check(way .. ": яйцо в руках", mode() == "hold" and Runs.sim(a).egg3.mode == "hold", `{mode()} зерно {workspace:GetAttribute("TrackSeed")} d {you.s.d // 1} яйцо {spec.at // 1} x {you.s.x // 1} y {you.s.y // 1} | {you.s.lesson} {you.s.giant} {you.s.wild} {you.s.foe} {you.s.swap} {you.s.ghost} {you.s.quit} {you.s.caught}`)
	local toA, toB = count(a, "Pair.Help"), count(b, "Pair.Help")
	now += 1 call(a, "Pair.Hit", 1) call(b, "Pair.Hit", 1) check(way .. ": с яйцом в руках не кидают", count(a, "Pair.Help") == toA and count(b, "Pair.Help") == toB)
	if way == "поймали" then
		for _, x in { you.s, Runs.sim(a) } do x.lead, x.ghost, x.held, x.grace, x.aid = -50, 0, 0, 0, 0 end
		go(9, function() return you.s.caught end)
		check("поймали с яйцом: его нет ни у кого", you.s.caught and Runs.sim(a).caught and not mode() and not Runs.sim(a).egg3 and count(a, "Pair.Pet") == 0 and count(b, "Pair.Pet") == 0, `{you.s.caught} {Runs.sim(a).caught} {mode()} {you.s.lead} {you.s.v} {you.s.held} {you.s.ghost}`)
		for i = 1, 9 do now += 1 call(a, "Pair.Hit", 1) end
		check("поймали с яйцом: сторож молчит", calm(), (select(2, calm())))
	elseif way == "друг бросил руль" then
		call(b, "Pair.Leave")
		local mine = pilot(a, Sim.copy(Runs.sim(a)), last(a, "Pair.Wheel")) step(mine, { swap = 2 }) step(mine, { help = last(a, "Pair.Help") }) for _ = 1, 60 do step(mine) end send(mine)
		check("друг бросил руль: хозяин один, яйца нет", last(a, "Pair.Help") == Foe.ALONE and not mine.s.egg3 and not Runs.sim(a).egg3 and Runs.sim(a).d == mine.s.d and count(a, "Pair.Pet") == 0)
	else
		go(12, function() return mode() == "air" end, function(i) return if you.s.egg3.safe <= 0 and i % 20 == 0 then (if i % 40 == 0 then 1 else -1) else 0 end)
		go(1, function() return false end)
		call(b, "Pair.Egg", true) check(way .. ": из-за руля яйцо не поймать", mode() == "air" and count(a, "Pair.Help") == toA and count(b, "Pair.Help") == toB, mode())
		call(a, "Pair.Egg", way == "довезли") local kind = last(b, "Pair.Help")
		check(way .. ": отвечает хозяин, слышит друг", count(b, "Pair.Help") == toB + 1 and count(a, "Pair.Help") == toA and kind == (if way == "довезли" then Egg3.CATCH else Egg3.DROP), kind)
		step(you, { help = kind }) send(you)
		if way == "довезли" then
			check("довезли: поймано и на сервере", mode() == "hold" and Runs.sim(a).egg3.mode == "hold")
			go(40, function() return you.s.hatched ~= nil end)
			check("довезли: питомец у обоих один", count(a, "Pair.Pet") == 1 and count(b, "Pair.Pet") == 1 and last(a, "Pair.Pet").s == last(b, "Pair.Pet").s and da.HotEgg.Got == 1 and db.HotEgg.Got == 1, `{count(a, "Pair.Pet")} и {count(b, "Pair.Pet")}`)
		else check("упустил: яйца нет", not mode() and not Runs.sim(a).egg3 and count(a, "Pair.Pet") == 0) end
		check(way .. ": лента друга принята", Runs.sim(a).d == you.s.d and calm(), (select(2, calm())))
	end
	close()
end
-- Пока яйцо у саней, местами не меняются
me = start() climb(me) for _, x in { me.s, Runs.sim(a) } do x.egg3 = { spec = { zone = 1, lane = 0, side = 1, at = 0, goal = 1e6, gate = false }, mode = "hold", t = 0, gap = 0, shake = 0, safe = 0, outs = 0, way = 0 } end
agree() step(me, { swap = 1 }) send(me) check("с яйцом местами не меняются", count(a, "Pair.Swap") == 0 and count(b, "Pair.Swap") == 0 and not me.s.swap and not Runs.sim(a).swap) close()

-- Рекорд и задания: друг довёз дальше, чем рулил хозяин
hill = Hills.list[1] da.Best = 0 local week = board.Week and board.Week[a] or 0
me = start() climb(me) you = change(me) jump(you, Hills.list[2].a + 9000)
for _ = 1, 30 do step(you) end send(you)
now += 500 r = call(a, "Run.Finish", me.reel.part, buffer.create(8))
check("метры и монеты за весь путь", r.ok and r.data.distance > hill.land + 5000, r.code or r.data.distance)
check("рекорд: докуда рулил сам", da.Best >= hill.land and da.Best < hill.land + 60 and not (r.data.distance == da.Best), da.Best)
check("неделя: только свои метры", board.Week[a] - week < hill.land + 60, board.Week[a] - week)

-- Идёт урок
me = start() climb(me) Runs.sim(a).lesson = { id = "hill", from = hill.from, to = hill.to, first = true, hit = false, void = false } table.clear(signals)
local asked = count(b, "Pair.Swap") call(a, "Pair.Ask") check("идёт урок: просьба не уходит", count(b, "Pair.Swap") == asked) close()

-- Чужая метка без разрешения
me = start() climb(me) table.clear(signals) step(me, { swap = 1 }) send(me)
check("обмена без согласия сервер не делает", Runs.sim(a).swap == nil and signals.help == 1, signals.help) close()

-- Друг за рулём ушёл: поводья у хозяина
for _, way in { "вышел сам", "пропал", "молчит", "портит ленту" } do
	me = start() climb(me) you = change(me) for _ = 1, 30 do step(you) end if you.reel.n > 0 then send(you) end table.clear(signals)
	had = Cur.Get(b, "Coins")
	if way == "вышел сам" then r = call(b, "Pair.Leave") check("вышел без прыжка", r.ok and r.data == false, r.code)
	elseif way == "пропал" then call(b, "Pair.Leave", nil)
	elseif way == "молчит" then now += 11 Pairs.tick()
	else step(you, nil, true) buffer.writeu16(you.reel.b, (you.reel.n - 1) * 4, 65000) send(you) end
	local part, spot = last(a, "Pair.Wheel")
	check(way .. ": руль у хозяина", part ~= nil and last(a, "Pair.Off") == false and Runs.isRunning(a) and a:GetAttribute("Pal") == nil and a:GetAttribute("Rides") == nil and b:GetAttribute("Ride") == nil, part)
	check(way .. ": другу заплатили", last(b, "Pair.End") and Cur.Get(b, "Coins") - had == last(b, "Pair.End").coins)
	local mine = pilot(a, Sim.copy(Runs.sim(a)), part)
	step(mine, { swap = 2 }) check(way .. ": полторы секунды покоя", mine.s.ghost > 1) for _ = 1, 60 do step(mine) end send(mine)
	check(way .. ": хозяин едет дальше", Runs.sim(a).d == mine.s.d)
	check(way .. ": хозяин ни при чём", (signals.help or 0) == 0 and (signals.drift or 0) == 0 and (signals.fast or 0) == 0, (select(2, calm())))
	close() check(way .. ": все свободны", idle(a) and idle(b))
end

-- Хозяин ушёл, пока рулит друг: друг доезжает
for _, way in { "прыгнул", "пропал", "спас", "бо" } do
	me = start() climb(me) you = change(me) for _ = 1, 30 do step(you) end
	if you.reel.n > 0 then send(you) end
	if way == "спас" or way == "бо" then
		for i = 1, 9 do now += 1 call(if i < 5 then a else b, "Pair.Hit", 1) call(a, "Pair.Hit", 1) end
		for _, s in { you.s, Runs.sim(a) } do s.lead, s.ghost, s.held, s.grace, s.aid = 0.01, 0, 0, 0, 0 end
		while not you.s.caught do step(you) end
	end
	table.clear(signals) cash, had = Cur.Get(a, "Coins"), Cur.Get(b, "Coins") local d = Runs.sim(a).d
	if way == "прыгнул" then r = call(a, "Pair.Leave") check("прыжок хозяина", r.ok and r.data == true, r.code) elseif way == "спас" then call(a, "Pair.Jump") else if way == "бо" then Runs.canRevive(a) check("бо: вызван", Runs.grantRevive(a)) end Runs.leave(a) end
	check(way .. ": глыб больше не кидают", last(b, "Pair.Help") == Foe.ALONE, last(b, "Pair.Help"))
	check(way .. ": друг едет дальше", Runs.isRunning(b) and Runs.sim(b) ~= nil and b:GetAttribute("Running") == true and last(b, "Pair.Wheel") == you.reel.part and b:GetAttribute("Ride") ~= nil, last(b, "Pair.Wheel"))
	check(way .. ": вторых саней нет, пока хозяин летит", a:GetAttribute("Rides") == (if way == "прыгнул" or way == "спас" then 2 else nil), a:GetAttribute("Rides"))
	if way ~= "пропал" and way ~= "бо" then
		now += 500 r = call(a, "Run.Finish", me.reel.part, buffer.create(8)) check(way .. ": итог хозяина на этом месте", r.ok and r.data.distance == math.floor(d) and Cur.Get(a, "Coins") - cash == r.data.coins, r.code or r.data.distance)
	else check(way .. ": итог хозяина посчитан", Cur.Get(a, "Coins") > cash) end
	check(way .. ": хозяин свободен", idle(a))
	if way == "спас" or way == "бо" then step(you, { revive = true }) send(you) check(way .. ": сани едут", not you.s.caught and not Runs.sim(b).caught) elseif way == "прыгнул" then step(you, { help = 4 }) end
	for _ = 1, 90 do step(you) end if you.reel.n > 0 then send(you) end
	check(way .. ": лента друга принята", Runs.sim(b).d == you.s.d and calm(), (select(2, calm())))
	local runs, record = db.Runs, db.Best
	r = call(b, "Run.Finish", you.reel.part, buffer.create(8)) e = last(b, "Pair.End")
	check(way .. ": другу доля пассажира", r.code == "Loan" and e and e.coins > 0 and Cur.Get(b, "Coins") - had == e.coins and e.distance == math.floor(you.s.d), e and e.coins)
	check(way .. ": рекорда и заезда другу нет", db.Runs == runs and db.Best == record) check(way .. ": все свободны", idle(a) and idle(b))
end

-- Кто угодно уходит в любой миг. Остаётся тот, кто может ехать, и ничего не падает.
local bad, tries = {}, 0
for who = 1, 2 do for way = 1, 2 do for moment = 1, 7 do
	tries += 1
	me = start() climb(me)
	local p = if who == 1 then a else b
	local function out() local ok, err = pcall(function() if way == 1 then local x = call(p, "Pair.Leave") assert(not string.find(x.code or "", "ERROR"), x.code) elseif p == a then Runs.leave(a) else call(b, "Pair.Leave") end end) if not ok then table.insert(bad, `{who}{way}{moment}: {err}`) end end
	call(b, "Pair.Ask") if moment == 1 then out() end
	call(a, "Pair.Ask") if moment == 2 then out() end
	step(me, { swap = 1 }) send(me) if moment == 3 then out() end
	while me.s.d <= hill.lip do step(me) end if me.reel.n > 0 then send(me) end if moment == 4 then out() end
	while me.s.swap do step(me, nil, true) end send(me) if moment == 5 then out() end
	you = pilot(b, Sim.copy(me.s), me.reel.part) step(you) send(you) if moment == 6 then out() end
	for _ = 1, 20 do step(you) end if you.reel.n > 0 then send(you) end if moment == 7 then out() end
	Pairs.tick()
	for _, x in { a, b } do
		local s = Runs.sim(x)
		if s and x ~= p and x:GetAttribute("Rides") == nil then
			-- Едет дальше с того куска, который назвал сервер.
			local part = Runs.swap(x)
			local on = pilot(x, Sim.copy(s), part) on.s.ghost = s.ghost
			for _ = 1, 20 do step(on) end if on.reel.n > 0 then send(on) end
			if s.d ~= on.s.d then table.insert(bad, `{who}{way}{moment}: {x.Name} не едет, {s.d} и {on.s.d}, кусок {part}`) end
		end
	end
	close() now += 20 Pairs.tick()
	if not idle(a) or not idle(b) then table.insert(bad, `{who}{way}{moment}: кто-то занят`) end
	call(b, "Pair.Leave")
end end end
check(`выход в любой миг, случаев {tries}`, #bad == 0, table.concat(bad, "; "))
end, debug.traceback)
if not ran then fails += 1 table.insert(log, "FAIL упало: " .. why) end
table.insert(log, 1, `проверок {#log}, не прошло {fails}`)
return table.concat(log, "\n")
