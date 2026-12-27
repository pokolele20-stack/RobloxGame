-- Правила озера: скольжение, руки, хоровод, лунка, падения, уход посреди дела. bash tools/roblox/run_luau.sh tools/test/lake.luau
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (cond and "ok   " or "FAIL ") .. name .. (extra ~= nil and (" | " .. tostring(extra)) or ""))
end
local G = SSS.Server.Game
local Net = require(RS.LihFolk.Net)
local calls = {}
Net.Listen = function(name, spec) if calls[name] then error("имя " .. name .. " занято") end calls[name] = spec end
local P, Runs, Duels, Drill = require(G.Profile), require(G.Runs), require(G.Duels), require(G.Drill)
local Rules = require(RS.Shared.Lake)
local Lake = require(G.Lake)
local clock, dice = 1000, 0.9
Lake.now = function() return clock end
Lake.roll = function() return dice end
local people = {}
local function person(id, x, z)
	local me = { UserId = id, Name = "P" .. id, DisplayName = "P" .. id, Parent = true, attrs = {}, SetAttribute = function(s, k, v) s.attrs[k] = v end, GetAttribute = function(s, k) return s.attrs[k] end }
	people[me] = { at = Rules.AT + Vector3.new(x, 3, z), data = { Intro = true, Settings = {} } }
	return me
end
P.get = function(p) return people[p] and people[p].data end
Runs.where = function(p) return people[p].d end
Duels.busy = function(p) return people[p].duel or false end
Drill.busy = function() return false end
Lake.place = function(p) return people[p].at end
Lake.Init()
local function call(name, p, ...) calls["Lake." .. name].handler(p, ...) end
local function kind(p) local m = Rules.read(p.attrs.Lake) return m and m.kind, m end
local function put(p, x, z) people[p].at = Rules.AT + Vector3.new(x, 3, z) end
-- Скольжение
do
	local s = Rules.skate(0, 40, 0, 0, 0)
	for _ = 1, 45 do Rules.slide(s, 0, -1, 1 / 30) end
	local v = math.sqrt(s.vx ^ 2 + s.vz ^ 2)
	check("разгон за полторы секунды", v > 18 and v < 32, v)
	for _ = 1, 30 do Rules.slide(s, 0, 0, 1 / 30) end
	check("отпустил стик и едет дальше", math.sqrt(s.vx ^ 2 + s.vz ^ 2) > v * 0.6)
	local far, wet = 0, 99
	local rnd = Random.new(4)
	local dx, dz = 1, 0
	for i = 1, 9000 do
		if i % 20 == 0 then local a = rnd:NextNumber(0, 6.28) dx, dz = math.cos(a), math.sin(a) end
		Rules.slide(s, dx, dz, 1 / 30)
		local a = math.atan2(s.z, s.x)
		local out = math.sqrt(s.x ^ 2 + s.z ^ 2) - Rules.edge(a)
		if Rules.open(a) and out > 0 then s = Rules.skate(0, 0, 0, 0, 0) else far = math.max(far, out) end -- выехал через проход: это можно
		wet = math.min(wet, math.sqrt((s.x - Rules.HOLE.x) ^ 2 + (s.z - Rules.HOLE.z) ^ 2))
	end
	check("пять минут наугад: за берег не вылетел", far < 1.5, far)
	check("и в лунку не упал", wet > Rules.HOLE.r + 0.5, wet)
end
for i = 1, Rules.SEATS do check("место " .. i .. " на льду", Rules.on(Rules.seat(i).Position + Vector3.new(0, 3, 0))) end
-- Руки
local a, b, c, d, e = person(1, 0, 0), person(2, 5, 0), person(3, -4, 3), person(4, 3, 5), person(5, 2, -6)
call("Hand", a) check("рука протянута", kind(a) == "hand")
clock += 1 call("Hand", b)
local ka, ma = kind(a) local kb, mb = kind(b)
check("второй взял руку: хоровод", ka == "ring" and kb == "ring" and ma.ring.id == mb.ring.id and ma.k ~= mb.k, b.attrs.Lake)
local _, w0 = Rules.spin(ma.ring, clock)
clock += 1 call("Push", a) call("Push", a)
local _, m1 = kind(b) local _, w1 = Rules.spin(m1.ring, clock)
check("толчок раскрутил, второй сразу не считается", w1 > w0 + 0.8 and w1 < w0 + 1.7, `{w0} {w1}`)
do local p0 = Rules.spin(ma.ring, clock) local p1 = Rules.spin(m1.ring, clock) check("угол после толчка тот же", math.abs((p1 - p0 + math.pi) % (2 * math.pi) - math.pi) < 0.02, p1 - p0) end
call("Hand", c) call("Hand", d) call("Hand", e)
local _, mc = kind(c)
check("до четырёх вместе, пятый с протянутой рукой", mc.ring.n == 4 and kind(d) == "ring" and kind(e) == "hand", e.attrs.Lake)
do local seen = {} for _, p in { a, b, c, d } do local _, m = kind(p) seen[m.k] = true end check("у каждого своё место", #seen == 4) end
call("Leave", b) local _, ma2 = kind(a)
check("один отпустил: летит, трое кружатся", kind(b) == "fling" and ma2.ring.n == 3 and kind(c) == "ring", b.attrs.Lake)
do local _, m = kind(b) check("летит со скоростью, а не стоит", math.sqrt(m.a ^ 2 + m.b ^ 2) > 5, math.sqrt(m.a ^ 2 + m.b ^ 2)) end
clock += 2 Lake.tick() check("долетел: свободен", b.attrs.Lake == nil)
people[c].d = 100 Lake.tick() check("третий ушёл в заезд: остались двое", c.attrs.Lake == nil and select(2, kind(a)).ring.n == 2) people[c].d = nil
people[d].duel = true Lake.tick() check("дуэль: хоровод распался, второй летит", d.attrs.Lake == nil and kind(a) == "fling", a.attrs.Lake) people[d].duel = nil
clock += 8 Lake.tick() check("никто не застрял", next({ a.attrs.Lake, b.attrs.Lake, c.attrs.Lake, d.attrs.Lake, e.attrs.Lake }) == nil)
-- Раскрутились до упора
call("Hand", a) call("Hand", b) dice = 0.1
for _ = 1, 12 do clock += 0.5 call("Push", a) end
check("не удержали: разлетелись оба", kind(a) ~= "ring" and kind(b) ~= "ring", a.attrs.Lake) dice = 0.9
clock += 9 Lake.tick()
put(b, 30, 0) call("Hand", a) call("Hand", b) check("далеко: рук не достать", kind(a) == "hand" and kind(b) == "hand")
clock += 9 Lake.tick() check("рука опустилась сама", a.attrs.Lake == nil)
put(b, 90, 0) call("Hand", b) check("с берега нельзя", b.attrs.Lake == nil) put(b, 5, 0)
a.attrs.Running = true call("Hand", a) check("в заезде нельзя", a.attrs.Lake == nil) a.attrs.Running = nil
a.attrs.Snowman = 5 call("Trick", a, "fall", 1) check("снеговиком нельзя", a.attrs.Lake == nil) a.attrs.Snowman = nil
-- Падения и вращение
dice = 0.2 call("Trick", a, "fall", 1) check("на спину", select(2, kind(a)).a == 1)
call("Trick", a, "fall", 2) check("пока лежит, второй раз не упадёт", select(2, kind(a)).a == 1)
clock += 4 Lake.tick() call("Trick", a, "fall", 2) check("на живот: снизу рыбина", select(2, kind(a)).a == 3) clock += 7 Lake.tick()
dice = 0.9 call("Trick", a, "fall", 2) check("на живот: никого", select(2, kind(a)).a == 2) clock += 7 Lake.tick()
call("Trick", a, "spin", 0) check("вращение", kind(a) == "spin") call("Leave", a) check("и бросил", a.attrs.Lake == nil)
call("Trick", a, "fly", 0) check("чужое слово не проходит", a.attrs.Lake == nil)
-- Лунка
local s1, s2 = Rules.seat(1).Position - Rules.AT, Rules.seat(2).Position - Rules.AT
call("Fish", a, 1) check("издалека не сядешь", a.attrs.Lake == nil)
put(a, s1.X, s1.Z) put(b, s1.X + 2, s1.Z)
call("Fish", a, 1) call("Fish", b, 1) check("на чурбаке один", kind(a) == "fish" and b.attrs.Lake == nil)
put(b, s2.X, s2.Z) call("Fish", b, 2) check("второй садится напротив", kind(b) == "fish", b.attrs.Lake)
call("Hand", a) check("с удочкой руку не подаёт", kind(a) == "fish")
local _, f = kind(a) clock += Rules.fishing(f.a % 10, f.b) + 0.1 Lake.tick() check("досмотрел: встал", a.attrs.Lake == nil)
call("Leave", b) call("Fish", a, 2) check("место освободилось", kind(a) == "fish")
a.Parent = nil Lake.tick() call("Fish", c, 2) put(c, s2.X, s2.Z) call("Fish", c, 2) check("вышел из игры: место свободно", kind(c) == "fish") call("Leave", c)
local got = { 0, 0, 0 } a.Parent = true a.attrs.Lake = nil put(a, s1.X, s1.Z)
for i = 1, 400 do dice = (i * 0.61803) % 1 call("Fish", a, 1) got[select(2, kind(a)).a % 10] += 1 call("Leave", a) end
check("все три развязки бывают", got[1] > 60 and got[2] > 60 and got[3] > 60, table.concat(got, " "))
people[a].at = nil call("Hand", a) call("Trick", a, "fall", 1) call("Fish", a, 1) Lake.tick() check("без тела ничего не падает", a.attrs.Lake == nil)
check("в сохранение ничего не пишется", next(people[a].data.Settings) == nil)
return table.concat(log, "\n") .. "\nошибок " .. fails
