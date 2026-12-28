-- Горка: очередь, отправка, поезд, спрыгнул на ходу, концы, уход посреди дела. bash tools/roblox/run_luau.sh tools/test/hill.luau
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
local Rules, Marks = require(RS.Shared.Hill), require(RS.Shared.Places)
local Places, Hill = require(G.Places), require(G.Hill)
local clock, dice = 1000, {}
Places.now = function() return clock end
Places.roll = function() return table.remove(dice, 1) or 0.99 end
local TOP = Rules.AT * Vector3.new(6, Rules.TOP + 3, 9)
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
Places.Init() Hill.Init()
local function use(p, kind, a) calls["Place.Use"].handler(p, "hill", kind, a or 0) end
local function leave(p) calls["Place.Leave"].handler(p) end
local function mark(p) return Marks.read(p.attrs.Place) end
local function kind(p) local m = mark(p) return m and m.kind end
local function pass(sec) for _ = 1, math.floor(sec * 20 + 0.5) do clock += 0.05 Places.tick() end end
local function reset(...) for _, p in { ... } do Places.clear(p) people[p].at = TOP people[p].d = nil people[p].duel = nil p.attrs.Lake = nil p.Parent = true end dice = {} pass(30) end
local a, b, c, d, e, f = person(1), person(2), person(3), person(4), person(5), person(6)
-- Один
use(a, "ride") use(a, "nope") check("чужие дела не проходят", kind(a) == nil)
people[a].at = Rules.AT * Vector3.new(0, 3, -60) use(a, "sit") check("снизу не сесть", kind(a) == nil) people[a].at = TOP
people[a].duel = true use(a, "sit") check("на дуэли нельзя", kind(a) == nil) people[a].duel = nil
use(a, "sit") check("сел первым", kind(a) == "sit" and mark(a).a == 1, a.attrs.Place)
check("идёт не быстрее, чем может", select(2, Rules.seated(mark(a).b)) >= Rules.WALK, mark(a).b)
use(a, "sit") check("второй раз не садится", mark(a).a == 1)
pass(4) check("ждёт друзей", kind(a) == "sit") pass(2) check("поехал сам", kind(a) == "ride" and mark(a).a == 11, a.attrs.Place)
pass(0.4) use(a, "spill") check("до толчка не спрыгнуть кувырком", kind(a) == "ride")
pass(1.8) leave(a) check("на ходу не исчезает", kind(a) == "ride") use(a, "spill") check("спрыгнул на ходу", kind(a) == "spill" and mark(a).a == 11 and mark(a).b > Rules.PUSH, a.attrs.Place)
leave(a) check("кубарем уйти нельзя", kind(a) == "spill") pass(Rules.SPILL + 0.2) check("встал и свободен", kind(a) == nil)
-- Полёт и сугроб
reset(a, b, c, d, e, f) dice = { 0.05 } use(a, "sit") pass(6.2) local m = mark(a) check("бросок записан", m.b == 0.05, m.b)
clock = m.at + Rules.jump(1, 1).at + 0.2 Places.tick() use(a, "spill") check("в воздухе не спрыгнуть", kind(a) == "ride") leave(a) check("из полёта не уйти", kind(a) == "ride")
clock = m.at + Rules.hit(1, 1) + 1 Places.tick() leave(a) check("из сугроба сразу не уйти", kind(a) == "ride") clock = m.at + Rules.hit(1, 1) + Rules.SIT + 0.1 Places.tick() leave(a) check("вынырнул: уйти можно", kind(a) == nil)
reset(a) use(a, "sit") pass(6.2) m = mark(a) clock = m.at + Rules.long(1, 1, m.b) + 0.1 Places.tick() check("в конце отпустили", kind(a) == nil)
-- Поезд
reset(a, b, c, d, e, f) for _, p in { a, b, c, d, e, f } do use(p, "sit") pass(0.3) end
check("пятеро по порядку", mark(a).a == 1 and mark(b).a == 2 and mark(e).a == 5) check("шестому места нет", kind(f) == nil)
pass(3) check("полный уходит раньше", kind(a) == "ride" and kind(e) == "ride", a.attrs.Place) check("у всех одна секунда", mark(a).at == mark(e).at) check("номера в поезде", mark(a).a == 15 and mark(e).a == 55)
use(f, "sit") check("следующий садится первым", kind(f) == "sit" and mark(f).a == 1) pass(5.4) check("поезда не слипаются", kind(f) ~= "ride" or clock - mark(a).at >= Rules.NEXT)
local hits = true for i = 1, 5 do for k = i + 1, 5 do if (Rules.SPOTS[i] - Rules.SPOTS[k]).Magnitude < 5 then hits = false end end end check("у каждого свой сугроб", hits)
-- Друг добавляет время, но не бесконечно
reset(a, b, c, d, e, f) use(a, "sit") pass(4.5) use(b, "sit") pass(1.5) check("дождался второго", kind(a) == "sit") pass(3) check("вдвоём поехали", kind(a) == "ride" and mark(a).a == 12 and mark(b).a == 22, b.attrs.Place)
-- Встал из очереди
reset(a, b, c, d, e, f) use(a, "sit") use(b, "sit") use(c, "sit") pass(2.8) leave(a) check("первый встал", kind(a) == nil) check("остальные подвинулись", mark(b).a == 1 and mark(b).b == 2 and mark(c).a == 2 and mark(c).b == 3, c.attrs.Place)
use(a, "sit") check("вернулся в хвост", mark(a).a == 3)
reset(a, b, c, d, e, f) use(a, "sit") use(b, "sit") pass(0.4) leave(a) check("второй ещё шёл: просто сворачивает", mark(b).a == 1 and mark(b).b < 0, b.attrs.Place)
-- Пропал посреди дела
reset(a, b, c, d, e, f) use(a, "sit") use(b, "sit") use(c, "sit") pass(3) people[b].d = 1 pass(0.3) check("ушёл в заезд: очередь сомкнулась", kind(b) == nil and mark(c).a == 2, c.attrs.Place)
people[c].duel = true pass(0.3) check("дуэль снимает", kind(c) == nil) pass(4) check("оставшийся едет", kind(a) == "ride" and mark(a).a == 11, a.attrs.Place)
reset(a, b, c, d, e, f) use(a, "sit") use(b, "sit") pass(8) b.Parent = nil Places.clear(b) pass(3) check("вышел из игры на ходу", kind(a) == "ride") b.Parent = true
pass(20) check("место чистое", next(Places.busy) == nil) use(b, "sit") check("и принимает снова", mark(b) and mark(b).a == 1)
-- Форма: ватрушка не проваливается под лёд и не висит
local low, high = 0, 0
for n = 1, 5 do for i = 1, n do for t = 0, Rules.jump(n, i).at, 0.05 do local at, how, v = Rules.tube(n, i, t) if how == "ride" then local gap = at.Position.Y - Rules.height(-at.Position.Z) low, high = math.min(low, gap), math.max(high, gap) end end end end
check("ватрушка на льду", low > -0.25 and high < 0.8, string.format("%.2f %.2f", low, high))
table.insert(log, "FAIL всего " .. fails)
return table.concat(log, "\n")
