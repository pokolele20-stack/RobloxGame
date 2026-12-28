-- Правила спящего йети и общей занятости мест: пятки, смех, глаз, чих, объятия, вызволение, уход посреди дела. bash tools/roblox/run_luau.sh tools/test/doze.luau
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
local Rules, Marks = require(RS.Shared.Doze), require(RS.Shared.Places)
local Places, Doze = require(G.Places), require(G.Doze)
local clock, dice, awake, text = 1000, {}, false, nil
Places.now = function() return clock end
Places.roll = function() return table.remove(dice, 1) or 0.99 end
Doze.awake = function() return awake end
Doze.tell = function(t) text = t end
local people = {}
local START = Rules.AT * Vector3.new(0, 3, -29)
local function person(id)
	local me = { UserId = id, Name = "P" .. id, Parent = true, attrs = {}, SetAttribute = function(s, k, v) s.attrs[k] = v end, GetAttribute = function(s, k) return s.attrs[k] end }
	people[me] = { at = START, data = { Intro = true } }
	return me
end
P.get = function(p) return people[p] and people[p].data end
Runs.where = function(p) return people[p].d end
Duels.busy = function(p) return people[p].duel or false end
Drill.busy = function() return false end
Places.place = function(p) return people[p].at end
Places.Init() Doze.Init()
local function use(p, kind, a) calls["Place.Use"].handler(p, "doze", kind, a) end
local function leave(p) calls["Place.Leave"].handler(p) end
local function kind(p) local m = Marks.read(p.attrs.Place) return m and m.kind, m end
local function pass(sec) for _ = 1, math.floor(sec * 4 + 0.5) do clock += 0.25 Places.tick() end end
local function st() return Rules.read(text) end
local function reset(...) for _, p in { ... } do Places.clear(p) people[p].at = START people[p].d = nil people[p].duel = nil p.attrs.Lake = nil p.Parent = true end dice = {} pass(12) end
local a, b, c, d, e = person(1), person(2), person(3), person(4), person(5)
-- Занять
use(a, "tickle", 2) check("встал к пятке", kind(a) == "tickle")
use(b, "tickle", 2) check("второй на то же место не встал", kind(b) == nil)
use(b, "tickle", 9) use(b, "tickle", 0) use(b, "sleep", 1) use(b, "wriggle", 0) check("чужие числа и дела не проходят", kind(b) == nil)
calls["Place.Use"].handler(b, "nowhere", "tickle", 1) check("незнакомое место не роняет", kind(b) == nil)
use(a, "tickle", 1) check("второе дело не берётся", select(2, kind(a)).a == 2)
people[b].at = Rules.AT * Vector3.new(0, 3, -90) use(b, "tickle", 1) check("издалека нельзя", kind(b) == nil)
people[b].at = START
b.attrs.Lake = "hand:1" use(b, "tickle", 1) check("с озера нельзя", kind(b) == nil) b.attrs.Lake = nil
people[b].duel = true use(b, "tickle", 1) check("на дуэли нельзя", kind(b) == nil) people[b].duel = nil
people[b].data.Intro = false use(b, "tickle", 1) check("во вступлении нельзя", kind(b) == nil) people[b].data.Intro = true
-- Смех
pass(1) check("пока крадётся, не смешно", Rules.level(st(), clock) == 0)
pass(2.25) local one = Rules.level(st(), clock) check("один щекочет, смех растёт", one > 0.2 and one < 0.5, one)
leave(a) pass(9) use(a, "tickle", 2) use(b, "tickle", 1) use(c, "tickle", 3) pass(3) local r1 = st().rate check("втроём быстрее", r1 > Rules.rate("calm", 1) * 1.3, r1)
leave(a) leave(b) leave(c) check("ушли сразу", kind(a) == nil and kind(b) == nil) pass(0.5) local was = Rules.level(st(), clock) pass(1) check("без щекотки смех гаснет", Rules.level(st(), clock) < was)
pass(8) check("и спит дальше", st().kind == "calm" and st().rate == 0 and Rules.level(st(), clock) == 0)
-- Глаз
use(a, "tickle", 2) use(b, "tickle", 3) dice = { 0.1 } local seen = false for _ = 1, 40 do pass(0.25) if st().kind == "eye" then seen = true break end end
check("приоткрыл глаз на половине", seen) local lv = st().level pass(2) check("смех замер", math.abs(Rules.level(st(), clock) - lv) < 0.02) pass(0.75) check("закрыл глаз, щекотка дальше", st().kind == "calm" and kind(a) == "tickle", st().kind)
-- Чих
leave(b) dice = { 0.9 } use(b, "tickle", 1) for _ = 1, 60 do pass(0.25) if st().kind == "sneeze" then break end end
check("чихнул", st().kind == "sneeze") check("сдуло обоих, каждого со своего места", kind(a) == "blown" and kind(b) == "blown" and select(2, kind(b)).a == 1)
leave(a) check("в полёте не уйти", kind(a) == "blown") use(c, "tickle", 1) check("на чихе новых не берёт", kind(c) == nil)
pass(4.75) check("встали и свободны", kind(a) == nil and kind(b) == nil) check("король спит", st().kind == "calm", st().kind)
-- Сгрёб
reset(a, b, c, d) dice = { 0.99, 0.1, 0.99 } use(a, "tickle", 2) use(b, "tickle", 4) for _ = 1, 60 do pass(0.25) if st().kind == "hold" then break end end
check("сгрёб одного", st().kind == "hold") local h, o = a, b if kind(b) == "held" then h, o = b, a end
check("второй щекочет дальше", kind(h) == "held" and kind(o) == "tickle" and st().who == h.UserId) check("его место у пятки свободно", (function() use(c, "tickle", select(2, kind(h)).a) return kind(c) == "tickle" end)())
leave(h) check("до объятий рывок не считается", Rules.level(st(), clock) < 0.1) pass(3.25) local l0 = Rules.level(st(), clock) leave(h) check("прыжок не отпускает, а смешит", kind(h) == "held" and Rules.level(st(), clock) > l0 + 0.05)
use(o, "wriggle", 0) local l1 = Rules.level(st(), clock) check("чужой рывок не считается", math.abs(l1 - Rules.level(st(), clock)) < 1e-6)
for _ = 1, 60 do pass(0.25) if st().kind == "laugh" then break end end check("вызволили: подбросил", st().kind == "laugh" and kind(h) == "flung") pass(5) check("и свободен", kind(h) == nil and st().kind == "calm", st().kind)
-- Лягнул
reset(a, b, c) dice = { 0.99, 0.5, 0.1 } use(a, "tickle", 2) use(b, "tickle", 4) use(c, "tickle", 1) for _ = 1, 60 do pass(0.25) if st().kind == "kick" then break end end
do local L, R = kind(c), kind(a) check("лягнул: улетели те, кто у этой пятки", st().kind == "kick" and (L == "kicked") ~= (R == "kicked") and kind(b) == R, tostring(L) .. " " .. tostring(R)) end
pass(4) check("лягнутые встали, король спит, второй щекочет", st().kind == "calm" and (kind(a) == nil or kind(c) == nil) and (kind(a) == "tickle" or kind(c) == "tickle"), st().kind)
reset(a, b, c) dice = { 0.5, 0.1 } use(a, "tickle", 2) local t0 = clock for _ = 1, 60 do pass(0.25) if st().kind == "kick" then break end end check("одному развязка за 6 секунд", kind(a) == "kicked" and clock - t0 < 6, clock - t0)
-- Отпустил сам
reset(a, b, c) dice = { 0.1, 0.1 } use(a, "tickle", 2) for _ = 1, 60 do pass(0.25) if st().kind == "hold" then break end end
check("одного тоже сгребает", kind(a) == "held") pass(Rules.HOLD - 1) check("держит", kind(a) == "held") pass(1.5) check("отпустил сам", st().kind == "drop" and kind(a) == "slid") pass(5) check("свободен", kind(a) == nil)
-- Один вертится и выбирается
reset(a) dice = { 0.1, 0.1 } use(a, "tickle", 2) for _ = 1, 60 do pass(0.25) if st().kind == "hold" then break end end pass(3.25) local n = 0 while st().kind == "hold" and n < 40 do use(a, "wriggle", 0) n += 1 pass(0.25) end check("сам вывернулся за шесть прыжков", kind(a) == "flung" and n > 4 and n < 9, n)
-- Уход посреди дела
for name, act in { ["вышел из игры"] = function(p) p.Parent = nil Places.clear(p) end, ["начал заезд"] = function(p) people[p].d = 5 end, ["дуэль"] = function(p) people[p].duel = true end } do
	reset(a, b) dice = { 0.1, 0.1 } use(a, "tickle", 2) for _ = 1, 60 do pass(0.25) if st().kind == "hold" then break end end
	pass(1) act(a) pass(0.5) check(name .. " в объятиях: лапы пусты", Places.busy[a] == nil and st().kind == "drop", st().kind)
	reset(a, b) use(a, "tickle", 2) pass(2) act(a) pass(0.5) use(b, "tickle", 2) check(name .. " у пятки: место свободно", kind(b) == "tickle")
end
-- Короля разбудили
reset(a, b) use(a, "tickle", 2) pass(3) awake = true pass(0.5) check("разбудили: щекотуны отпущены", kind(a) == nil and st().kind == "calm") use(a, "tickle", 2) check("бодрствующего не щекочут", kind(a) == nil) awake = false
reset(a) dice = { 0.1, 0.1 } use(a, "tickle", 2) for _ = 1, 60 do pass(0.25) if st().kind == "hold" then break end end awake = true pass(0.5) check("разбудили в объятиях: игрок свободен", kind(a) == nil) awake = false
-- Числа
for i = 1, 4 do for k = i + 1, 4 do check("места " .. i .. " и " .. k .. " не тесно", (Rules.spot(i).Position - Rules.spot(k).Position).Magnitude > 3.2, (Rules.spot(i).Position - Rules.spot(k).Position).Magnitude) end end
local s = { kind = "hold", at = 1234.567, from = 1235, level = 0.5, rate = -0.16, who = 99, spot = 3 } local q = Rules.read(Rules.write(s)) check("строка туда и обратно", q.kind == "hold" and math.abs(q.at - s.at) < 0.01 and q.rate == -0.16 and q.spot == 3)
table.insert(log, 1, "FAIL " .. fails .. ", всего " .. #log)
return table.concat(log, "\n")
