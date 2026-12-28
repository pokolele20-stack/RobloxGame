-- Источник: места, жар, гейзер, брызги, уход. bash tools/roblox/run_luau.sh tools/test/spring.luau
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
local Rules, Marks = require(RS.Shared.Spring), require(RS.Shared.Places)
local Places, Spring = require(G.Places), require(G.Spring)
local clock, dice = 1000, {}
Places.now = function() return clock end
Places.roll = function() return table.remove(dice, 1) or 0.99 end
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
Places.Init() Spring.Init()
local function use(p, kind, a) calls["Place.Use"].handler(p, "spring", kind, a or 0) end
local function leave(p) calls["Place.Leave"].handler(p) end
local function mark(p) return Marks.read(p.attrs.Place) end
local function kind(p) local m = mark(p) return m and m.kind end
local function pass(sec) for _ = 1, math.floor(sec * 20 + 0.5) do clock += 0.05 Places.tick() end end
local function reset(...) for _, p in { ... } do Places.clear(p) people[p].at = TOP people[p].d = nil people[p].duel = nil p.attrs.Lake = nil p.Parent = true end dice = {} pass(30) end
local a, b, c, d, e, f = person(1), person(2), person(3), person(4), person(5), person(6)
local LOW = (Rules.AT * Rules.FOOT).Position + Vector3.new(0, 3, 0)
local told = "" Spring.tell = function(x) told = x end
local function wet(p) return p.attrs.Splash end
people[a].at = LOW use(a, "splash") check("с берега не брызнуть", wet(a) == nil) use(a, "sit") check("полез", kind(a) == "sit" and mark(a).a == 1, a.attrs.Place)
people[b].at = LOW use(b, "sit") check("второму другое место", mark(b).a == 2) people[c].at = Rules.AT * Vector3.new(0, 3, 9) use(c, "sit") check("с дальней стороны нельзя", kind(c) == nil)
use(a, "splash") check("пока входит, не брызгает", wet(a) == nil) pass(Rules.ENTER + 1.2) dice = { 0.9, 0.1 } use(a, "splash") check("брызнул в соседа", wet(a) ~= nil and string.split(wet(a), ":")[2] == "2", wet(a))
local was = wet(a) use(a, "splash") check("чаще нельзя", wet(a) == was) pass(1.5) dice = { 0.1, 0.1 } use(a, "splash") check("в капибару, она ответит", string.find(wet(a), ":0:1$") ~= nil, wet(a))
local s = Rules.read(told) check("греется", s.rate > 0, told) check("вдвоём быстрее", Rules.rate(2) > Rules.rate(1) and Rules.rate(6) > Rules.rate(3))
dice = { 0.25 } local n = 0 repeat pass(0.25) n += 1 until kind(a) == "fly" or n > 160 check("закипело", kind(a) == "fly" and kind(b) == "fly", n / 4) check("у всех одна секунда", mark(a).at == mark(b).at and mark(a).b == mark(b).b) check("гейзер объявлен", Rules.read(told).boom == mark(a).at)
leave(a) check("со столба не уйти", kind(a) == "fly") people[c].at = LOW use(c, "sit") check("новый входит во время гейзера", kind(c) == "sit") pass(Rules.FLY + 0.3) check("снова сидят", kind(a) == "sit" and mark(a).b == -1 and kind(b) == "sit") check("новый не взлетал", kind(c) == "sit" and mark(c).b > 0)
leave(a) check("ушёл сразу", kind(a) == nil and wet(a) == nil) people[b].d = 1 pass(0.3) check("заезд снимает", kind(b) == nil) people[b].d = nil
people[a].at = LOW use(a, "sit") check("место снова первое", mark(a).a == 1) reset(a, b, c) pass(40) check("остыло", Rules.level(Rules.read(told), clock) == 0, told)
for i = 0, 6 do local top, last = 0, 0 for t = 0, Rules.FLY, 1 / 60 do local y = Rules.lift(i, t) top = math.max(top, y) if math.abs(y - last) > 2.2 then check("без рывка " .. i, false, t .. " " .. y - last) break end last = y end check("высота " .. i, top > 8 and top < 24, top) end
table.insert(log, 1, "FAIL " .. fails .. ", всего " .. #log)
return table.concat(log, "\n")
