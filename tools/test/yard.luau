-- Правила дворов: кто живёт, кого и откуда можно погладить, как стоят и идут часы, встреча хозяина. bash tools/roblox/run_luau.sh tools/test/yard.luau
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (cond and "ok   " or "FAIL ") .. name .. (extra ~= nil and (" | " .. tostring(extra)) or ""))
end
local G = SSS.Server.Game
local Net = require(RS.LihFolk.Net)
local calls, sent, left = {}, {}, {}
Net.Listen = function(name, spec) calls[name] = spec end
Net.Handle = Net.Listen
Net.Push = function(name) local to = if name == "Yard.Left" then left else sent return { Fire = function(_, p, m) table.insert(to, m) end, FireAll = function(_, m) table.insert(to, m) end } end
local P, Runs, Duels, Drill = require(G.Profile), require(G.Runs), require(G.Duels), require(G.Drill)
local Rules, Plots, Walk, Decor, Paths = require(RS.Shared.Yard), require(RS.Shared.Plots), require(RS.Shared.Walk), require(RS.Shared.Decor), require(G.Paths)
local Yard = require(G.Yard)
local clock, queue = 1000, {}
Yard.now = function() return clock end
Yard.delay = function(t, f) table.insert(queue, { at = clock + t, f = f }) end
local function pass(secs)
	for _ = 1, math.round(secs * 20) do
		clock += 0.05
		for i = #queue, 1, -1 do if queue[i].at <= clock then table.remove(queue, i).f() end end
	end
end
local people = {}
local function person(id, plot)
	local me = { UserId = id, DisplayName = "P" .. id, Parent = true, attrs = { Plot = plot }, SetAttribute = function(s, k, v) s.attrs[k] = v end, GetAttribute = function(s, k) return s.attrs[k] end }
	people[me] = { at = Vector3.zero, data = { Intro = true, Settings = {}, Met = {} } }
	return me
end
P.changed = function() end
P.get = function(p) return people[p] and people[p].data end
Runs.where = function(p) return people[p].d end
Duels.busy = function(p) return people[p].duel or false end
Drill.busy = function() return false end
Duels.find = function(id) for p in people do if p.UserId == id then return p end end return nil end
Yard.place = function(p) return people[p].at end
Yard.Init()
local pet = calls["Yard.Pet"].handler
-- План двора: настоящий, на готовой расстановке. T секунды плана.
local S = nil
local function live(home)
	S = Walk.new(Decor.unpack(Decor.pack(Decor.START[2])), 7, 1000)
	for _, one in Rules.home(home) do assert(Walk.add(S, one), one.s) end
	while Walk.step(S, 1080) do end
end
local keep = Paths.tracks
Paths.tracks = function() return S.pets end
local function track(role) for _, a in S.pets do if a.role == role then return a end end return nil end
-- Когда зверь стоит (still) или идёт, не раньше from.
local function when(role, from, still)
	for t = from, 1078, 0.1 do
		local a, b = Walk.place(track(role), t) local c, d = Walk.place(track(role), t + 0.3)
		if ((a - c) ^ 2 + (b - d) ^ 2 < 1e-4) == still and Walk.calm(S.pets, t) == t then return t end
	end
	error("нет такой секунды")
end
live("storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10")
do -- отметка и часы
	local c = Rules.clock(nil, 50) check("без отметки часы идут по серверу", c.t == 50 and c.rate == 1 and not c.held)
	local m = Rules.hold(Rules.go(100, 1000), 104, "") local last, worst, back = nil, 0, false
	for t = 1000, 1008, 1 / 60 do local k = Rules.clock(m, t).t if last then worst = math.max(worst, k - last) back = back or k < last - 1e-9 end last = k end
	check("к остановке часы встают плавно", not back and worst < 1 / 60 + 1e-3 and math.abs(last - 104) < 1e-6, last)
	m = Rules.go(104, 2000) last = nil back = false
	for t = 2000, 2004, 1 / 60 do local k = Rules.clock(m, t).t back = back or last and (k < last - 1e-9 or k - last > 1 / 60 + 1e-3) last = k end
	check("и пускаются плавно", not back and last > 107, last)
end
do
	local all = Rules.home("storm_wolf:normal:3::pa,storm_wolf:gold:9::pb,frost_jerboa:ice:1:rare:pc,sun_lion:normal:2::pd")
	check("во дворе живёт весь набор, у каждого своё имя", #all == 4 and all[1].role == "pa" and all[2].role == "pb" and all[3].g == "rare" and all[4].s == "sun_lion")
end
-- Рука
local a, b = person(1, 1), person(2, 4)
local two = when("chief", 1003, true) + 0.05
local function to(role, c, dx) local x, z = Walk.place(track(role), c) people[b].at = (Plots.yard(1) * CFrame.new(x + dx, 3, z)).Position return x, z end
local function set(c) a.attrs.Yard = string.format("%.3f", clock - c) end
local function now() return Rules.clock(a.attrs.Yard, clock) end
set(two) local x, z = to("chief", two, 8)
check("часы ставятся", math.abs(now().t - two) < 0.01)
pet(b, 1, "chief", 1, x, z, 1, two) check("чужого вожака погладил", #sent == 1 and sent[1].owner == 1 and sent[1].by == 2)
local c = now() check("двор замер", c.held and math.abs(c.stop - two) < 0.01, a.attrs.Yard)
pet(b, 1, "guard", 1, x, z, 1, two) check("второй раз сразу нельзя", #sent == 1)
pass(Rules.TURN + Rules.TIME.storm_wolf[1] + 0.5) check("сцена кончилась, звери идут на места", now().held and now().flag == "o", a.attrs.Yard)
pass(Rules.BACK + 0.01) pass(0.8) c = now() check("пошёл с того же места", not c.held and math.abs(c.t - two) < 1, c.t - two)
set(two) to("chief", two, 40) pet(b, 1, "chief", 1, x, z, 1, two) check("издалека нельзя", #sent == 1)
set(two) x, z = to("chief", two, 8) pet(b, 1, "chief", 1, x + 40, z, 1, two) check("чужое место сцены не принимается", #sent == 1)
b.attrs.Running = true pet(b, 1, "chief", 1, x, z, 1, two) check("в заезде нельзя", #sent == 1) b.attrs.Running = nil
people[b].duel = true pet(b, 1, "chief", 1, x, z, 1, two) check("в гонке вдвоём нельзя", #sent == 1) people[b].duel = nil
b.attrs.Snowman = 5 pet(b, 1, "chief", 1, x, z, 1, two) check("снеговиком нельзя", #sent == 1) b.attrs.Snowman = nil
live("frost_jerboa:normal:10") pet(b, 1, "chief", 1, x, z, 1, two) check("кого нет дома, того не погладишь", #sent == 1)
live("storm_wolf:normal:10") two = when("chief", 1003, true) + 0.05 set(two) x, z = to("chief", two, 8) pet(b, 1, "nobody", 1, x, z, 1, two) pet(b, 77, "chief", 1, x, z, 1, two) check("чужие имена не роняют сервер", #sent == 1)
pet(b, 1, "chief", 1, x, z, 1, two) check("а теперь можно", #sent == 2)
-- На ходу тоже можно: зверь тормозит. Встреча хозяина не мешает, чужая рука мешает.
local run = when("chief", 1010, false)
pass(30) set(run - 0.5) x, z = to("chief", run, 5) pet(b, 1, "chief", 1, x, z, 1, run) check("на бегу можно", #sent == 3 and math.abs(now().stop - run) < 0.01) table.remove(sent)
pass(30) set(two) a.attrs.Yard = Rules.hold(a.attrs.Yard, two, "h") x, z = to("chief", two, 8) pet(b, 1, "chief", 1, x, z, 1, two) check("во время встречи можно", #sent == 3) table.remove(sent)
pass(30) set(two) a.attrs.Yard = Rules.hold(a.attrs.Yard, two, "") pet(b, 1, "chief", 1, x, z, 1, two) check("пока гладит другой, нельзя", #sent == 2) set(two) people[b].data.Met = {} pet(b, 1, "chief", 1, x, z, 1, two) table.remove(sent)
do -- зов через Net: ответ обязан быть Result, иначе экран получает ошибку
	local real, asked = Paths.beckon, nil
	Paths.beckon = function(_, role, x, z, yaw) asked = { role, x, z, yaw } return true end
	people[a].data.Pets = { wolf1 = { s = "storm_wolf", m = "normal", x = 0 } }
	set(two) people[a].at = (Plots.yard(1) * CFrame.new(3, 3, 20)).Position
	local call = calls["Yard.Beckon"].handler
	local yes, no = call(a, "wolf1"), call(a, "чужой")
	check("зов: ответ по правилам Net, зверь побежал", type(yes) == "table" and yes.ok == true and yes.data == true, asked and asked[1])
	check("зов: имя зверя и место игрока", asked and asked[1] == Rules.name("wolf1") and math.abs(asked[2] - 3) < 0.1 and math.abs(asked[3] - 20) < 0.1)
	call(a, "wolf1", 2.5) check("зов: садится там, куда смотрит камера", asked and asked[4] == 2.5)
	call(a, "wolf1") check("зов без камеры: по взгляду тела", asked and type(asked[4]) == "number" and asked[4] ~= 2.5)
	check("зов чужого: ответ есть, но нет", type(no) == "table" and no.ok == true and no.data == false)
	people[a].at = (Plots.yard(1) * CFrame.new(3, 3, 200)).Position
	check("издалека не зовут", call(a, "wolf1").data == false)
	Paths.beckon = real
end
-- Знакомство и уход посреди сцены
pass(30)
check("досмотрел до конца: знакомы", people[b].data.Met.storm_wolf == true)
pass(4) set(two) pet(b, 1, "chief", 7, x, z, 1, two) check("сцены с таким номером нет", #sent == 2)
local gone = calls["Yard.Leave"].handler
gone(b) check("уход без поглаживания ничего не делает", #left == 0)
people[b].data.Met = {}
set(two) pet(b, 1, "chief", 1, x, z, 1, two) pass(2) gone(b)
check("ушёл сразу: остальным сказали, встреча не засчитана", #sent == 3 and #left == 1 and left[1].owner == 1 and not people[b].data.Met.storm_wolf)
c = now() check("зверь ещё встаёт", c.held and c.flag == "")
pass(Rules.RISE + 0.1) pass(Rules.BACK + 0.8) c = now() check("и двор живёт дальше", not c.held and math.abs(c.t - two) < 1, c.t - two) set(two)
pet(b, 1, "chief", 2, x, z, 1, two) check("после ухода рука свободна", #sent == 4 and sent[4].n == 2)
pass(4) gone(b) check("короткая сцена встречи не засчитывает", not people[b].data.Met.storm_wolf)
pass(30) set(two) pet(b, 1, "chief", 1, x, z, 1, two) pass(8) gone(b) check("посмотрел больше половины: знакомы", people[b].data.Met.storm_wolf == true)
pass(30) c = now() check("старая остановка новую не держит", not c.held)
-- Угощение (8) и мяч (9)
do
	local names = {}
	for kind in Rules.PLAY do table.insert(names, kind) end
	check("угощают шестерых", #names == 6, table.concat(names, " "))
	local count = #sent
	local function offer(home, n) pass(30) live(home) two = when("chief", 1003, true) + 0.05 set(two) x, z = to("chief", two, 8) pet(b, 1, "chief", n, x, z, 1, two) return #sent end
	people[b].data.Met = {}
	check("волка угостил", offer("storm_wolf:normal:10", 8) == count + 1 and sent[#sent].n == 8 and sent[#sent].s == "storm_wolf")
	local d = person(3, 5) people[d].at = people[b].at pet(d, 1, "chief", 9, x, z, 1, two) check("двое разом: второму отказ", #sent == count + 1)
	live("") pass(1) check("хозяин увёл зверя: остановка доиграна", now().held)
	pass(Rules.TURN + Rules.time("storm_wolf", 8)) pass(Rules.FAR + 0.8) check("потом двор свободен", not now().held)
	check("угощение знакомства не даёт", not people[b].data.Met.storm_wolf)
	check("мяч волку бросил", offer("storm_wolf:normal:10", 9) == count + 2)
	pet(b, 1, "chief", 9, x, z, 1, two) check("подряд нельзя", #sent == count + 2)
	pass(Rules.TURN + 2) gone(b) pass(Rules.RISE + 0.5) check("бросил мяч и ушёл: волк ещё бежит", now().held)
	pet(d, 1, "chief", 9, x, z, 1, two) check("пока бежит, другому отказ", #sent == count + 2)
	pass(3) pass(Rules.FAR + 0.8) check("прибежал: двор свободен", not now().held)
	check("у кого мяча нет, тому не бросают", offer("phoenix:normal:10", 9) == count + 2) check("у кого угощения нет, того не кормят", offer("sun_lion:normal:10", 8) == count + 2)
	check("номер между сценами не принят", offer("storm_wolf:normal:10", 7) == count + 2)
	pass(30) set(two) x, z = to("chief", two, 8) people[a].at = people[b].at pet(a, 1, "chief", 8, x, z, 1, two) check("своего тоже можно", #sent == count + 3 and sent[#sent].by == 1)
	pass(30) set(two) to("chief", two, 40) pet(b, 1, "chief", 8, x, z, 1, two) check("угостить издалека нельзя", #sent == count + 3)
	do -- зверя поселили, пока двор встречает хозяина: его план начинается позже секунды, на которой двор стоит
		pass(30) set(two) x, z = to("chief", two, 8) local k = track("chief") local from = k.from
		a.attrs.Yard = Rules.hold(a.attrs.Yard, two, "h") k.from = two + 0.4 pet(b, 1, "chief", 1, x, z, 1, two) k.from = from
		check("поселился во время встречи: гладить можно", #sent == count + 4) count += 1
	end
	pass(30) set(two) x, z = to("chief", two, 8) pet(b, 1, "chief", Rules.CLOSE, x, z, 1, two) check("тесно: короткая сцена без знакомства", #sent == count + 4 and sent[#sent].n == 0) count += 1 pass(8) check("и двор скоро свободен", not now().held)
	people[d] = nil
end
-- Настоящий Paths: расстановка, жильцы, гость, правка. Игрок здесь папка: атрибуты и дети у неё есть.
do
	local me, t0 = Instance.new("Folder"), 5e8
	local T = t0
	Paths.now = function() return T end
	me:SetAttribute("Decor", Decor.pack(Decor.START[2])) me:SetAttribute("Home", "sun_lion:normal:9,moss_shoebill:normal:10,frost_jerboa:normal:10") me:SetAttribute("Team", "storm_wolf:gold:40,snow_markhor:normal:20")
	Paths.join(me)
	local worst, busy, frames, seen = 0, 0, 0, nil
	local function run(secs, f)
		for _ = 1, secs * 60 do
			T += 1 / 60 frames += 1
			local s = os.clock() Paths.step() s = os.clock() - s
			worst = math.max(worst, s) busy += s
			if frames % 15 == 0 then task.wait() end
			if f then f() end
		end
	end
	local function read() return Walk.read(me.Walk.Value) end
	run(3) local list = read()
	check("план готов за 3 с, трое дома", #list == 3 and list[1].legs[1] ~= nil, #list .. ", знаков " .. #me.Walk.Value)
	run(100)
	-- Решено наперёд: конец последнего пути или дела, что позже. Долго лежит у костра: пути нет, а дело есть.
	local far, whose for _ = 1, 3 do -- только что позвали гостя: план ещё удлиняется
	far, whose = math.huge, "" for _, k in read() do
		local l, a = k.legs[#k.legs], k.acts[#k.acts]
		local till = math.max(if l then l.b - T else -99, if a then a.b - T else -99)
		if till < far then far, whose = till, `{k.s} {k.role} путь {l and l.b - T} дело {a and a.act} {a and a.b - T}` end
	end
	if far > 15 then break end run(1) end
	check("план всегда впереди", far > 15, whose)
	print(string.format("спокойный двор: %.1f мс на 50 с, худший кадр %.1f мс", busy / 103 * 50 * 1000, worst * 1000)) worst = 0
	-- Новая вещь: план пришёл сразу, к вещи подошли, и никто не прыгнул с места на место
	local L = Decor.unpack(me:GetAttribute("Decor")) local before = read()
	local aim for _, k in before do for _, a in k.acts do if a.cx >= 0 and a.a > T + 4 and not aim then aim = a end end end check("к вещи кто-то идёт", aim ~= nil)
	for i, t in L do if aim and t.cx == aim.cx and t.cz == aim.cz then table.remove(L, i) break end end -- вещь, к которой уже идут: план обязан измениться
	me:SetAttribute("Decor", Decor.pack(L)) local was = me.Walk.Value local late, new = nil, {}
	run(3, function() if not late and me.Walk.Value ~= was then late, new = T, read() end end) -- план того мига: через 3 с пройденные отрезки из него уже вычеркнуты
	local jump = 0 for _, k in new do for _, o in before do if o.role == k.role then local x, z = Walk.place(k, late or T) local a, b = Walk.place(o, late or T) jump = math.max(jump, math.sqrt((x - a) ^ 2 + (z - b) ^ 2)) end end end
	check("правка дошла", late ~= nil, late and (late - T + 3)) check("и никого не перенесло", jump < 0.3, jump)
	print(string.format("правка: худший кадр %.1f мс", worst * 1000))
	me:SetAttribute("Home", "frost_jerboa:normal:10") run(3) local n = 0 for _, k in read() do n += if k.role ~= "visit" then 1 else 0 end check("жильцы ушли в упряжку", n == 1, n)
	Paths.leave(me)
end
-- Дорога двор, сани, двор: в заезде звери живут дома (замечание 01.01.2027: убегали по дороге и пропадали). Сцена с санями выключена (Yard.sled), проверяется сама по себе: вернулись, стоят у двора (Parked), по слову хозяина или сами через 20 с идут домой.
do
	local me, T = Instance.new("Folder"), 6e8
	Paths.now = function() return T end
	local a, b, c = Rules.name("wolf-1"), Rules.name("mark-2"), Rules.name("lion-3")
	local one, two, three = `storm_wolf:normal:40:normal:{a}`, `snow_markhor:normal:20:normal:{b}`, `sun_lion:normal:9:normal:{c}`
	people[me] = { at = Vector3.zero, data = { Intro = true, Settings = {}, Met = {}, Team = { "wolf-1", "mark-2" } } }
	me:SetAttribute("Decor", Decor.pack(Decor.START[2])) me:SetAttribute("Home", `{one},{two},{three}`)
	Paths.join(me)
	local frames = 0
	local function run(secs) for _ = 1, secs * 60 do T += 1 / 60 frames += 1 Paths.step() if frames % 15 == 0 then task.wait() end end end
	local function here() local out = {} for _, k in Walk.read(me.Walk.Value) do if k.till == nil or k.till > T then out[k.role] = true end end return out end
	local function parked() return me:GetAttribute("Parked") end
	run(4) local h = here() check("дома трое", h[a] and h[b] and h[c], me.Walk.Value:len())
	me:SetAttribute("Running", true) local since = {} for _, k in Walk.read(me.Walk.Value) do since[k.role] = k.from end run(30) h = here() check("в заезде все дома", h[a] and h[b] and h[c]) for _, k in Walk.read(me.Walk.Value) do check("и никуда не уходили", since[k.role] == k.from, k.role) end
	me:SetAttribute("Running", false) Paths.park(me) check("вернулись: упряжка у двора", parked() and string.find(parked(), a) and string.find(parked(), b) and not string.find(parked(), c), parked())
	run(2) h = here() check("пока стоит в постромках, в плане её нет", not h[a] and not h[b])
	me:SetAttribute("Running", true) Paths.free(me) run(2) check("второй заезд подряд снимает отметку", parked() == nil, parked())
	run(2) me:SetAttribute("Running", false) Paths.park(me) run(1) Paths.free(me) run(3) h = here() check("отпустили: идут домой", parked() == nil and h[a] and h[b], parked())
	run(8) me:SetAttribute("Running", true) run(2) me:SetAttribute("Running", false) Paths.park(me) run(18) check("молчит: стоят до 20 с", parked() ~= nil) run(7) h = here() check("а потом сами домой", parked() == nil and h[a] and h[b], parked())
	run(8) me:SetAttribute("Running", true) run(2) me:SetAttribute("Home", `{two},{three}`) me:SetAttribute("Running", false) Paths.park(me) check("проданный в упряжке не стоит", parked() == b, parked())
	Paths.leave(me) Paths.free(me) check("вышел из игры: без ошибок", true)
	me:SetAttribute("Parked", nil) people[me].data.Team = {} Paths.join(me) Paths.park(me) check("пустая упряжка: отметки нет", parked() == nil) Paths.leave(me)
end
-- Дорога из двора (Kerb): кто прыгает, дуга, времени у сервера хватает, никто не идёт сквозь крупные вещи.
do
	local Kerb, n, late, high, heavy, slow = require(RS.Shared.Kerb), 0, 0, 0, 0, 0
	local order = Kerb.order({ { role = "a", body = Walk.body("storm_wolf") }, { role = "b", body = Walk.body("snow_markhor") }, { role = "c", body = Walk.body("frost_jerboa") } })
	check("отпускают с головы упряжки", order[1] == "c", table.concat(order, " "))
	for g = 1, 3 do
		local F = Walk.land(Decor.START[g])
		for s in Walk.SIZE do
			local b, leaps = Walk.body(s), Kerb.LEAP[s] == true
			for _, from in { { -16, 20 }, { 12, 34 }, { 0, 62 } } do
				local trail = Kerb.trail(Kerb.out(-1, 3, F, b, from[1], from[2], 10), 5)
				if leaps then
					Kerb.over(trail, Kerb.ground(-1, 3, F), F, b, Kerb.run(b))
					Kerb.hop(trail, b, Kerb.run(b))
				end
				for _, hop in trail.hops do
					if not leaps then heavy += 1 end
					high = math.max(high, hop[3] / b.tall)
				end
				local _, long = Kerb.turns(trail, Kerb.run(b), 46, 30, Kerb.spin(b))
				n += 1
				if long + Kerb.FIRST > Kerb.need(Walk.DOOR.road, b, from[1], from[2], 1) + 0.6 then late += 1 end
				local x, z = Kerb.at(trail, trail.long)
				if z > Kerb.FAR then slow += 1 end
			end
			task.wait()
		end
	end
	check("каждый доходит до дороги", slow == 0, `{slow} из {n}`)
	check("тяжёлые не прыгают", heavy == 0, heavy)
	check("прыжок не выше 0,85 роста", high <= 0.85, high)
	check("сервер даёт добежать", late <= n * 0.03, `{late} из {n}`)
end
check("ступень двора растёт", Rules.level(1, 0) == 1 and Rules.level(2, 0) == 1 and Rules.level(3, 0) == 2 and Rules.level(1, 1) == 2 and Rules.level(6, 0) == 3 and Rules.level(1, 3) == 3)
print(table.concat(log, "\n")) print("провалов " .. fails)
return fails
