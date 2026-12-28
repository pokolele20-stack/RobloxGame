-- Барабаны: места, занятость, уход, партия. bash tools/roblox/run_luau.sh tools/test/drums.luau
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
local Rules, Marks = require(RS.Shared.Drums), require(RS.Shared.Places)
local Places, Drums = require(G.Places), require(G.Drums)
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
Places.Init() Drums.Init()
local function use(p, kind, a) calls["Place.Use"].handler(p, "drums", kind, a or 0) end
local function leave(p) calls["Place.Leave"].handler(p) end
local function mark(p) return Marks.read(p.attrs.Place) end
local function kind(p) local m = mark(p) return m and m.kind end
local function pass(sec) for _ = 1, math.floor(sec * 20 + 0.5) do clock += 0.05 Places.tick() end end
local function reset(...) for _, p in { ... } do Places.clear(p) people[p].at = TOP people[p].d = nil people[p].duel = nil p.attrs.Lake = nil p.Parent = true end dice = {} pass(30) end
local a, b, c, d, e, f = person(1), person(2), person(3), person(4), person(5), person(6)
local function at(i) return (Rules.seat(i) * CFrame.new(0, 3, 3)).Position end
people[a].at = at(1) use(a, "play", 1) check("сел", kind(a) == "play" and mark(a).a == 1 and mark(a).b >= 0.5, a.attrs.Place)
people[b].at = at(1) use(b, "play", 1) check("место занято", kind(b) == nil) use(b, "play", 9) use(b, "play", 0) use(b, "jump", 2) check("чужих дел и мест нет", kind(b) == nil)
use(b, "play", 2) check("сосед рядом", kind(b) == "play" and mark(b).a == 2) people[c].at = Vector3.new(60, 3, 222) use(c, "play", 3) check("издалека нельзя", kind(c) == nil)
pass(60) check("играют сколько хотят", kind(a) == "play" and kind(b) == "play") leave(a) check("ушёл сразу", kind(a) == nil) people[c].at = at(1) use(c, "play", 1) check("место свободно другому", kind(c) == "play")
people[c].d = 1 pass(0.3) check("заезд снимает", kind(c) == nil) people[c].d = nil people[b].duel = true pass(0.3) check("дуэль снимает", kind(b) == nil) people[b].duel = nil
reset(a, b, c, d) people[a].at = at(4) use(a, "play", 4) a.Parent = nil Places.clear(a) a.Parent = true people[b].at = at(4) use(b, "play", 4) check("вышел из игры: место чистое", kind(b) == "play")
-- Партия: у каждого в фразе общий удар, руки по очереди, прошлый и следующий удар сходятся через границу
for i = 1, 4 do
	for _, e in { "leap", "out" } do
		local last, slam = -1, 0
		for _, h in Rules.score(i, e) do if h.at < last then check("доли по порядку " .. i, false, h.at) end last = h.at if h.power > 1.5 then slam += 1 end end
		check("общий удар " .. i .. e, slam == (if e == "out" then 2 else 1))
	end
	for x = 0, 319 do
		local b2 = x / 10 local l, n = Rules.near(i, b2, 5, 0)
		if not (l.at <= b2 and n.at > b2 and n.at - l.at <= 12) then check("соседние удары " .. i, false, b2 .. " " .. l.at .. " " .. n.at) break end
	end
end
local kinds = {} for p = 1, 40 do kinds[Rules.ending(p)] = (kinds[Rules.ending(p)] or 0) + 1 end check("развязки две", kinds.out > 8 and kinds.leap > 18, kinds.out)
table.insert(log, 1, "FAIL " .. fails .. ", всего " .. #log)
return table.concat(log, "\n")
