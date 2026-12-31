-- Дописывается после начала pairserver.luau: а зовёт б и в, один в сани, второй на ватрушку. bash tools/test/trioserver.sh
local Track, Tow, Tows = require(RS.Shared.Track), require(RS.Shared.Tow), require(G.Tows)
Tows.Init()
local trips_ = {} -- кто с кем доехал: по этому событие «Сияющее яйцо» ставит отметки
local rodeWas = Pairs.rode
Pairs.rode = function(d, g, far, secs) if rodeWas then rodeWas(d, g, far, secs) end table.insert(trips_, { d, g, far, secs }) end
Tows.rode = function(d, t, far, secs) table.insert(trips_, { d, t, far, secs }) end
for _, id in require(RS.Shared.Lesson).IDS do da.Learned[id] = 9 end
local function calm() return next(signals) == nil end
-- first: кто согласился первым, тот в санях; second на ватрушке.
local function invite(first, second)
	pass(700) wipe()
	local one, two = call(a, "Duel.Ask", 2, 1, true), call(a, "Duel.Ask", 3, 1, true)
	call(first, "Duel.Answer", true, 1)
	return one.ok and two.ok, one.code, two.code
end
local function trio(first, second)
	local ok = invite(first, second)
	call(second, "Duel.Answer", true, 1)
	return ok and last(first, "Pair.Start") ~= nil and last(second, "Pair.Start") ~= nil
end
local function go() call(a, "Pair.Ready") call(b, "Pair.Ready") call(c, "Pair.Ready") now += 5 table.clear(signals) end
local function none(p) return not Tows.tailed(p) and p:GetAttribute("Running") ~= true and p:GetAttribute("Rides") == nil and Runs.held[p] == nil end
local function clear() Runs.leave(a) check("все свободны", none(b) and none(c) and Tows.tail(a) == nil and Duels.idle(a) and Duels.idle(b) and Duels.idle(c)) end

-- Приглашение
local ok, one, two = invite(b, c)
check("позвал двоих", ok, `{one} {two}`)
check("второму оставили всё время на ответ", last(b, "Together.Wait").wait > Tow.ASK, last(b, "Together.Wait").wait) check("первый согласился: ждём второго", count(b, "Together.Wait") == 1 and count(a, "Together.Now") == 1 and not last(a, "Pair.Start"))
call(c, "Duel.Answer", true, 1)
local sa, sb, sc = last(a, "Pair.Start"), last(b, "Pair.Start"), last(c, "Pair.Start")
check("у троих один заезд", sa and sb and sc and sa.run.seed == sb.run.seed and sb.run.seed == sc.run.seed)
check("третий не за рулём и видит, кто в санях", sc and not sc.drive and sc.rear == 2 and sc.id == 1, sc and `{sc.rear} {sc.id}`)
check("третий занят", Tows.tailed(c) and c:GetAttribute("Running") == true and c:GetAttribute("Rides") == 1 and call(c, "Run.Start").code == "Busy")
call(a, "Pair.Ready") call(b, "Pair.Ready") pass(1)
check("третий ещё грузит дорогу: стоим", count(a, "Pair.Go") == 0)
call(c, "Pair.Ready") pass(1)
check("старт у всех разом", count(a, "Pair.Go") == 1 and count(b, "Pair.Go") == 1 and count(c, "Pair.Go") == 1, `{count(a, "Pair.Go")} {count(b, "Pair.Go")} {count(c, "Pair.Go")}`)
now += 5 table.clear(signals)
-- Едем: третий берёт монеты со своей полосы
local took, sentTow, used, cheats, far = 0, 0, {}, 0, 0
call(c, "Tow.Lane", 1) check("куда он правит, видят оба", last(a, "Tow.At") == 1 and last(b, "Tow.At") == 1 and count(c, "Tow.At") == 0)
local before = count(a, "Pair.Help")
local s = ride(60, function(t, s)
	for _, x in { s, Runs.sim(a) } do x.lead = 90 end
	for i = math.max(0, s.d // Track.CHUNK - 1), s.d // Track.CHUNK do
		for _, item in Sim.chunk(s, i) do
			local serv = Runs.sim(a)
			if item.kind == "coin" and item.d < s.d - 15 and item.d > s.d - 40 and not used[item.id] and not serv.taken[item.id] then
				used[item.id] = true sentTow += 1 call(c, "Tow.Coin", item.id) call(c, "Tow.Coin", item.id)
			elseif item.kind ~= "coin" and cheats < 5 then cheats += 1 call(c, "Tow.Coin", item.id) end
		end
	end
	if t > 20 and far < 5 then far += 1 call(c, "Tow.Coin", (s.d // Track.CHUNK + 12) * 1000 + far) call(b, "Tow.Coin", (s.d // Track.CHUNK) * 1000 + far) end
end)
local boosts = 0 for _, m in inbox[a] do if m[1] == "Pair.Help" and m[2] == Sim.TOW then boosts += 1 end end
check("монеты третьего копят рывок саням", sentTow >= Tow.PUSH and boosts == sentTow // Tow.PUSH, `монет {sentTow}, прибавок {boosts}, метров {math.floor(s.d)}`)
check("заезд у сервера тот же", math.abs(Runs.sim(a).d - s.d) < 8, Runs.sim(a).d - s.d)
check("лента идёт обоим друзьям", count(b, "Pair.Tape") > 0 and count(b, "Pair.Tape") == count(c, "Pair.Tape"), `{count(b, "Pair.Tape")} {count(c, "Pair.Tape")}`)
check("третий снежком не попадает", (function() local n = count(a, "Pair.Help") now += 2 call(c, "Pair.Hit", 2) return count(a, "Pair.Help") == n end)())
check("сторож молчит", calm(), next(signals))
local purse = Cur.Get(c, "Coins")
Runs.leave(a)
local fin = last(c, "Pair.End")
check("поездка засчитана каюру с каждым из двоих", (function() local x, y for _, r in trips_ do if r[1] == a and r[2] == b then x = r elseif r[1] == a and r[2] == c then y = r end end return #trips_ == 2 and x and y and x[3] == y[3] and math.abs(x[4] - y[4]) < 0.01 and y[4] > 1 end)(), #trips_)
check("третьему заплатили", fin and fin.coins > 0 and Cur.Get(c, "Coins") == purse + fin.coins and fin.grabs == sentTow, fin and `{fin.coins} за {fin.distance} м, поймал {fin.grabs}`)
check("в счёте только настоящие монеты", fin and fin.grabs == sentTow)
check("другу в санях тоже", last(b, "Pair.End") and last(b, "Pair.End").coins > 0)
check("рекорда третьему нет", dc.Best == 0, dc.Best)
check("все свободны", none(b) and none(c) and Tows.tail(a) == nil and Duels.idle(c))

-- Подсечка: копит монетами, судит сервер по тому, что третий видел
workspace:SetAttribute("TrackSeed", 419692013) -- своя дорога: на иной сани врезаются перед самым нажатием, и хранитель уже близко
check("снова втроём", trio(b, c)) go() pass(1)
local stage, since, fixed, grabbed, caught2, more = 0, 0, 90, {}, 0, 0
local function trips(p) local n = 0 for _, m in inbox[p] do if m[1] == "Tow.Tripped" then n += 1 end end return n end
local function answer() for i = #inbox[c], 1, -1 do local m = inbox[c][i] if m[1] == "Tow.Tripped" then return m[2], m[3] end end return nil end
local function pull() now += 2 clock += 5 local n = trips(c) call(c, "Tow.Trip", Runs.sim(a).d - 8) local hit, left = answer() return trips(c) > n, hit, left end
local after
local s2 = ride(75, function(t, s)
	local serv = Runs.sim(a)
	if stage == 0 then
		for i = math.max(0, s.d // Track.CHUNK - 1), s.d // Track.CHUNK do
			for _, item in Sim.chunk(s, i) do
				if caught2 < 20 + more and item.kind == "coin" and item.d < s.d - 15 and item.d > s.d - 40 and not grabbed[item.id] and not serv.taken[item.id] then
					grabbed[item.id] = true caught2 += 1 call(c, "Tow.Coin", item.id)
				end
			end
		end
		if caught2 == 5 then local got, hit = pull() check("заряда мало: ничего не вышло", got and not hit) more = 1 caught2 = 6 end
		if caught2 == 20 + more then stage, since, fixed = 1, t, 30 end
	elseif t > since + 3 and Tow.open(serv) then
		since = t
		if stage == 1 then
			local a0 = count(a, "Tow.Tripped") local got, hit, left = pull()
			check("поймал лапы: минус заряд", got and hit == true and left == 8, `{hit} {left}`)
			check("каюр получил это в ленту, видят оба", last(a, "Pair.Help") == Sim.TRIP and count(a, "Tow.Tripped") == a0 + 1 and last(b, "Tow.Tripped") == true)
			after, stage, fixed = serv.lead, 2, nil
		elseif stage == 2 then
			check("хранитель отстал", serv.lead > after + 5, `{after} {serv.lead}`)
			caught2, stage, fixed = 16 + more, 3, 90
		elseif stage == 4 then
			local got, hit, left = pull()
			check("рано: перешагнул, половина осталась", got and hit == false and left == 6, `{hit} {left}`) stage, fixed = 5, 30
		elseif stage == 5 then
			local got, hit, left = pull()
			check("остатка на вторую не хватает", got and hit == false and left == 6, `{hit} {left}`) stage = 6
		end
	elseif stage == 3 then
		for i = math.max(0, s.d // Track.CHUNK - 1), s.d // Track.CHUNK do
			for _, item in Sim.chunk(s, i) do
				if caught2 < 20 + more and item.kind == "coin" and item.d < s.d - 15 and item.d > s.d - 40 and not grabbed[item.id] and not serv.taken[item.id] then
					grabbed[item.id] = true caught2 += 1 call(c, "Tow.Coin", item.id)
				end
			end
		end
		if caught2 == 20 + more then stage, since, fixed = 4, t, 55 end
	end
	if fixed then s.lead, serv.lead = fixed, fixed end
end)
check("все случаи подсечки пройдены", stage == 6, stage)
check("заезд у сервера тот же и после подсечки", math.abs(Runs.sim(a).d - s2.d) < 8, Runs.sim(a).d - s2.d)
check("метры, отыгранные третьим, сосчитаны у всех одинаково", s2.won > 100 and math.abs(Runs.sim(a).won - s2.won) < 3, `{s2.won} {Runs.sim(a).won}`)
check("друг и каюр подсекать не могут", (function() local n = trips(a) + trips(b) + trips(c) call(b, "Tow.Trip", s2.d) call(a, "Tow.Trip", s2.d) return trips(a) + trips(b) + trips(c) == n end)())
check("сторож молчит и тут", calm(), next(signals)) clear()

-- Кто раньше согласился, тот в санях
check("снова втроём", trio(c, b)) check("первым был в: он в санях", b:GetAttribute("Rides") == 1 and Tows.tailed(b) and last(b, "Pair.Start").rear == 3) clear()
-- Второй отказал
invite(b, c) call(c, "Duel.Answer", false, 1) check("второй отказал: едем вдвоём", last(b, "Pair.Start") ~= nil and not last(c, "Pair.Start") and Tows.tail(a) == nil) clear()
-- Второй молчит
invite(b, c) pass(Tow.ASK + 1) check("второй ещё думает: стоим", not last(b, "Pair.Start")) pass(require(RS.Shared.Duel).ANSWER) pass(1) check("второй молчит: едем вдвоём", last(b, "Pair.Start") ~= nil and Tows.tail(a) == nil) clear()
-- Первый отказал, второй согласился
pass(700) wipe() call(a, "Duel.Ask", 2, 1, true) call(a, "Duel.Ask", 3, 1, true) call(b, "Duel.Answer", false, 1) call(c, "Duel.Answer", true, 1)
check("первый отказал: второй сел в сани", last(c, "Pair.Start") ~= nil and last(c, "Pair.Start").rear == nil and not Tows.tailed(c)) clear()
-- Передумал
invite(b, c) call(a, "Duel.Cancel") check("хозяин передумал: никто не ждёт", Duels.idle(a) and Duels.idle(b) and Duels.idle(c) and not last(a, "Pair.Start"))
-- Позвал ещё одного: он вместо второго
local d4 = newbie("Г", 4, 100) pass(700) wipe() call(a, "Duel.Ask", 2, 1, true) call(a, "Duel.Ask", 3, 1, true)
check("четвёртый вместо третьего", call(a, "Duel.Ask", 4, 1, true).ok and Duels.idle(c) and not Duels.idle(b) and not Duels.idle(d4) and count(c, "Duel.Off") == 1) call(a, "Duel.Cancel") check("и всех отпустили", Duels.idle(b) and Duels.idle(d4))
-- Третий так и не загрузил дорогу
check("снова втроём", trio(b, c)) call(a, "Pair.Ready") call(b, "Pair.Ready") for _ = 1, 40 do pass(1) end
check("третий не грузится: едем без него", count(a, "Pair.Go") == 1 and count(a, "Tow.Off") == 1 and count(b, "Tow.Off") == 1 and count(c, "Pair.Off") == 1 and none(c)) clear()
-- Третий сошёл на ходу
check("снова втроём", trio(b, c)) go() pass(1) ride(12, function(_, x) x.lead = 90 Runs.sim(a).lead = 90 end)
call(c, "Pair.Leave") check("третий сошёл: сани едут дальше", none(c) and Runs.sim(a) ~= nil and count(a, "Tow.Off") == 1 and count(b, "Tow.Off") == 1 and last(c, "Pair.End") ~= nil and last(b, "Pair.End") == nil) clear()
-- Друг из саней сошёл, третий остался
check("снова втроём", trio(b, c)) go() pass(1) ride(12, function(_, x) x.lead = 90 Runs.sim(a).lead = 90 end)
call(b, "Pair.Leave") pass(2) call(b, "Pair.Leave") check("друг прыгнул: третий едет", Tows.tail(a) == c and Runs.sim(a) ~= nil and none(b), Tows.tail(a))
local tapes = count(c, "Pair.Tape") Runs.leave(a)
check("третьему без друга тоже платят", last(c, "Pair.End") ~= nil and none(c))
-- Старта ещё не было, каюр вышел
check("снова втроём", trio(b, c)) Runs.leave(a) check("каюр вышел до старта", none(b) and none(c) and (count(c, "Pair.Off") > 0 or last(c, "Pair.End") ~= nil))
local good = 0 for _, l in log do if string.sub(l, 1, 2) == "ok" then good += 1 end end
return `проверок {good + fails}, не прошло {fails}\n` .. table.concat(log, "\n")
