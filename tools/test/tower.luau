-- Вышка: лестница, очередь, гирлянда, отпустил руки, уход посреди дела. bash tools/roblox/run_luau.sh tools/test/tower.luau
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
local Rules, Marks = require(RS.Shared.Tower), require(RS.Shared.Places)
local Places, Tower = require(G.Places), require(G.Tower)
local clock, dice = 1000, {}
Places.now = function() return clock end
Places.roll = function() return table.remove(dice, 1) or 0.99 end
local TOP = Rules.AT * Vector3.new(2, Rules.TOP + 3, 2)
local LOW = Rules.AT * Vector3.new(3, 3, 13)
local people = {}
local function person(id)
	local me = { UserId = id, Name = "P" .. id, Parent = true, attrs = {}, SetAttribute = function(s, k, v) s.attrs[k] = v end, GetAttribute = function(s, k) return s.attrs[k] end }
	people[me] = { at = TOP, data = { Intro = true } }
	return me
end
P.get = function(p) return people[p] and people[p].data end
Runs.where = function(p) return people[p].d end
Duels.busy = function(p) return people[p].duel or false end
Drill.busy = function() return false end
Places.place = function(p) return people[p].at end
Places.Init() Tower.Init()
local function use(p, kind, a) calls["Place.Use"].handler(p, "tower", kind, a or 0) end
local function leave(p) calls["Place.Leave"].handler(p) end
local function mark(p) return Marks.read(p.attrs.Place) end
local function kind(p) local m = mark(p) return m and m.kind end
local function pass(sec) for _ = 1, math.floor(sec * 20 + 0.5) do clock += 0.05 Places.tick() end end
local function reset(...) for _, p in { ... } do Places.clear(p) people[p].at = TOP people[p].d = nil people[p].duel = nil p.attrs.Lake = nil p.Parent = true end dice = {} pass(30) end
local a, b, c, d, e, f = person(1), person(2), person(3), person(4), person(5), person(6)
-- Лестница
people[a].at = LOW use(a, "hang") check("снизу за ручку не взяться", kind(a) == nil) use(a, "climb") check("полез", kind(a) == "climb", a.attrs.Place)
people[b].at = LOW use(b, "climb") check("на пятки не наступает", kind(b) == nil) pass(1.6) use(b, "climb") check("второй следом", kind(b) == "climb") check("идёт к лестнице не меньше срока", mark(b).a / 100 >= Rules.WALK)
leave(b) check("спрыгнул с лестницы", kind(b) == nil) pass(6) check("долез и свободен", kind(a) == nil)
people[c].at = Rules.AT * Vector3.new(60, 3, 0) use(c, "climb") check("издалека нельзя", kind(c) == nil)
reset(a, b, c) people[a].at = LOW dice = { 0.1 } use(a, "climb") local long = Rules.climb(0.1, mark(a).a / 100) check("испугался: дольше", long > Rules.climb(0.9, mark(a).a / 100) + 1) pass(long - 0.2) check("ещё лезет", kind(a) == "climb") pass(0.4) check("и свободен", kind(a) == nil)
-- Один по канату
reset(a, b, c, d) use(a, "zip") check("сразу не поехать", kind(a) == nil) use(a, "hang") check("взялся", kind(a) == "hang" and mark(a).a == 1, a.attrs.Place) pass(3) check("ждёт друзей", kind(a) == "hang")
dice = { 0.9 } pass(3) check("поехал", kind(a) == "zip" and mark(a).a == 11 and mark(a).b == 0.9, a.attrs.Place)
use(a, "drop") check("в первый миг не отпустить", kind(a) == "zip") local at = mark(a).at clock = at + 3 Places.tick() leave(a) check("в пути не исчезает", kind(a) == "zip")
use(b, "hang") check("следующий уже у края", kind(b) == "hang") use(a, "drop") check("отпустил руки", kind(a) == "drop" and math.abs(mark(a).b - 3) < 0.01, a.attrs.Place) leave(a) check("из падения не уйти", kind(a) == "drop") pass(Rules.DROP + 0.2) check("встал", kind(a) == nil)
check("второй ждёт гуся", kind(b) == "hang") clock = at + Rules.NEXT + 0.1 Places.tick() check("гусь вернулся: поехал", kind(b) == "zip", b.attrs.Place)
clock = mark(b).at + Rules.hit(1) + 1 Places.tick() leave(b) check("от колокола сразу не уйти", kind(b) == "zip") clock = mark(b).at + Rules.hit(1) + Rules.FREE + 0.1 Places.tick() leave(b) check("потом можно", kind(b) == nil)
-- Гирлянда
reset(a, b, c, d) use(a, "hang") use(b, "hang") use(c, "hang") use(d, "hang") check("трое по порядку", mark(a).a == 1 and mark(b).a == 2 and mark(c).a == 3) check("четвёртому места нет", kind(d) == nil)
pass(3) check("полная уходит раньше", kind(a) == "zip" and mark(a).a == 13 and mark(c).a == 33, c.attrs.Place) check("у всех одна секунда и один бросок", mark(a).at == mark(c).at and mark(a).b == mark(c).b)
clock = mark(a).at + 3.5 Places.tick() use(b, "drop") check("второй отпустил: третий с ним, первый едет", kind(a) == "zip" and kind(b) == "drop" and kind(c) == "drop") check("с одной секунды", mark(b).b == mark(c).b)
pass(Rules.DROP + 0.2) check("оба встали", kind(b) == nil and kind(c) == nil) pass(12) check("первый доехал", kind(a) == nil)
-- Очередь смыкается
reset(a, b, c, d) use(a, "hang") use(b, "hang") use(c, "hang") pass(2) leave(b) check("средний ушёл", kind(b) == nil and mark(c).a == 2 and mark(c).b == 3, c.attrs.Place) people[a].d = 1 pass(0.3) check("заезд снял первого", kind(a) == nil and mark(c).a == 1) people[a].d = nil
reset(a, b, c, d) use(a, "hang") use(b, "hang") pass(6) clock = mark(a).at + 2 Places.tick() people[a].duel = true pass(0.3) check("дуэль снимает и с каната", kind(a) == nil and kind(b) == "zip") people[a].duel = nil b.Parent = nil Places.clear(b) pass(20) b.Parent = true check("место чистое", next(Places.busy) == nil)
-- Числа
for n = 1, 3 do local s = Rules.stop(n) check("дорога на " .. n, s > 5.5 and s < 8.5, s) local top, last = 0, -1 for t = 0, s, 0.05 do local x, v = Rules.gone(n, t) top = math.max(top, v) if x < last then check("назад не едет", false, t) end last = x end check("скорость", top > 35 and top < 60, top) end
table.insert(log, 1, "FAIL " .. fails .. ", всего " .. #log)
return table.concat(log, "\n")
