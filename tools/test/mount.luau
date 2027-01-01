-- Правила езды верхом: кому можно, кому нельзя, что ссаживает, как уходит в другое дело. bash tools/roblox/run_luau.sh tools/test/mount.luau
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
P.changed = function() end
local Marks = require(RS.Shared.Mounts)
local Places, Mounts, Lake = require(G.Places), require(G.Mounts), require(G.Lake)
local clock = 1000
Places.now = function() return clock end
Lake.now = function() return clock end
local late = {}
Mounts.delay = function(t, f) table.insert(late, { at = clock + t, f = f }) end
local people = {}
local function person(id)
	local me = { UserId = id, Name = "P" .. id, DisplayName = "P" .. id, Parent = true, Character = {}, attrs = {}, SetAttribute = function(s, k, v) s.attrs[k] = v end, GetAttribute = function(s, k) return s.attrs[k] end }
	people[me] = { at = require(RS.Shared.Lake).AT + Vector3.new(0, 3, 0), data = { Intro = true, Settings = {}, Pets = { wolf = { s = "storm_wolf", m = "normal", x = 0 }, gold = { s = "storm_wolf", m = "gold", x = 0 }, tiny = { s = "void_tarasque", m = "normal", x = 0 } }, Trek = {}, Did = {} } }
	return me
end
P.get = function(p) return people[p] and people[p].data end
Runs.where = function(p) return people[p].d end
Duels.busy = function(p) return people[p].duel or false end
Drill.busy = function(p) return people[p].drill or false end
Places.place = function(p) return people[p].at end
Lake.place = function(p) return people[p].at end
Mounts.Init()
Places.Init()
Lake.Init()
local function on(p, uid) calls["Mount.On"].handler(p, uid) end
local function off(p) calls["Mount.Off"].handler(p) end
local function wait(t)
	clock += t
	for i = #late, 1, -1 do
		if late[i].at <= clock then table.remove(late, i).f() end
	end
end
local a = person(1)
on(a, "wolf")
local m = Marks.read(a.attrs.Mount)
check("сел на своего волка", m ~= nil and m.s == "storm_wolf" and m.m == "normal" and math.abs(m.at - clock) < 0.01, a.attrs.Mount)
on(a, "gold")
check("на втором сразу не сидит", Marks.read(a.attrs.Mount).m == "normal")
off(a)
check("слез", a.attrs.Mount == nil)
on(a, "wolf") check("тут же снова нельзя", a.attrs.Mount == nil)
clock += 1.2 on(a, "wolf") check("через секунду можно", a.attrs.Mount ~= nil)
local before = a.attrs.Mount
people[a].data.Pets.wolf.x = 1e9 Mounts.tick()
local grown = Marks.read(a.attrs.Mount)
check("подрос под седлом: посадка та же", a.attrs.Mount ~= before and grown.at == Marks.read(before).at and grown.level > 1, a.attrs.Mount)
-- Что ссаживает и не пускает.
local function both(name, set, clear)
	local p = person(#log + 100)
	on(p, "wolf") local sat = p.attrs.Mount ~= nil
	set(p) Mounts.tick()
	check(name .. ": ссадило", sat and p.attrs.Mount == nil)
	clock += 2 on(p, "wolf")
	check(name .. ": не пускает", p.attrs.Mount == nil)
	clear(p) clock += 2 on(p, "wolf")
	check(name .. " кончилось: можно", p.attrs.Mount ~= nil)
end
both("заезд", function(p) people[p].d = 10 end, function(p) people[p].d = nil end)
both("гонка", function(p) people[p].duel = true end, function(p) people[p].duel = false end)
both("тренировка", function(p) people[p].drill = true end, function(p) people[p].drill = false end)
both("снеговик", function(p) p.attrs.Snowman = clock + 99 end, function(p) p.attrs.Snowman = nil end)
do -- закидали снежками: выбрался, и зверь сам за ним вернулся (замечание 01.01.2027)
	local p = person(900)
	on(p, "gold") wait(3)
	p.attrs.Snowman = clock + 6 Mounts.tick()
	check("снеговик: слетел с седла", p.attrs.Mount == nil)
	wait(5) Mounts.tick() check("пока снеговик, зверь ждёт", p.attrs.Mount == nil)
	p.attrs.Snowman = nil Mounts.tick() check("сначала стряхивает снег", p.attrs.Mount == nil)
	wait(0.7) Mounts.tick()
	local back = Marks.read(p.attrs.Mount)
	check("выбрался: снова верхом на том же", back ~= nil and Mounts.rides[p].uid == "gold", p.attrs.Mount)
	off(p) for _ = 1, 20 do wait(0.5) Mounts.tick() end
	check("слез сам: зверь не навязывается", p.attrs.Mount == nil)
end
both("зверя продали", function(p) people[p].keep, people[p].data.Pets.wolf = people[p].data.Pets.wolf, nil end, function(p) people[p].data.Pets.wolf = people[p].keep end)
both("улетел на шаре", function(p) people[p].data.Trek.Fly = { who = { "wolf" } } end, function(p) people[p].data.Trek.Fly = nil end)
both("обучение новичка", function(p) people[p].data.Intro = false end, function(p) people[p].data.Intro = true end)
both("нет персонажа", function(p) people[p].at = nil end, function(p) people[p].at = Vector3.new(0, 3, 0) end)
do
	local p = person(50) on(p, "wolf") p.Character = {} Mounts.tick()
	check("погиб и ожил: пешком", p.attrs.Mount == nil)
end
do
	local p = person(51) on(p, "wolf") check("зверя во дворе нет, позвали из окна: пускает", p.attrs.Mount ~= nil)
end
-- Чужое и мусор.
Marks.KIND.void_tarasque = nil -- закрыт только здесь
for name, uid in { ["нет такого зверя"] = "none", ["этот вид не под седло"] = "tiny" } do
	local p = person(60 + #name) on(p, uid) check(name, p.attrs.Mount == nil)
end
do
	local p = person(70) people[p].data = nil on(p, "wolf") check("данных ещё нет", p.attrs.Mount == nil)
	on({ Character = {}, GetAttribute = function() end }, "wolf") check("незнакомый игрок не роняет", true)
end
-- Другие дела верхом: сперва слезает.
do
	local p, q = person(80), person(81)
	on(p, "wolf")
	calls["Lake.Hand"].handler(p)
	check("рука верхом: слез, руки ещё нет", p.attrs.Mount == nil and p.attrs.Lake == nil)
	calls["Lake.Hand"].handler(p) on(p, "wolf")
	wait(Marks.DOWN + 0.4)
	check("сошёл и протянул руку сам", p.attrs.Lake ~= nil and p.attrs.Mount == nil, p.attrs.Lake)
	clock += 2 on(p, "wolf") check("за руку не садится", p.attrs.Mount == nil)
	on(q, "wolf") calls["Lake.Trick"].handler(q, "spin", 0) wait(2)
	check("верхом на льду не кружится", q.attrs.Lake == nil)
	local used = 0
	local r = person(82)
	Places.add("probe", { use = function() used += 1 end, tick = function() end, leave = function() end })
	on(r, "wolf") calls["Place.Use"].handler(r, "probe", "sit", 0)
	check("место верхом: сперва слез", used == 0 and r.attrs.Mount == nil)
	wait(Marks.DOWN + 0.4) check("потом занял, один раз", used == 1, used)
	calls["Place.Use"].handler(r, "probe", "sit", 0) check("пешком сразу", used == 2)
	Places.busy[r] = {} clock += 2 on(r, "wolf") check("с места не садится", r.attrs.Mount == nil)
end
-- Ключ туда и обратно.
for _, k in { { "storm_wolf", "normal", 1, "" }, { "storm_wolf", "gold", 25, "b" } } do
	local text = Marks.write(Marks.key(k[1], k[2], k[3], if k[4] ~= "" then k[4] else nil), 12.5)
	local r = Marks.read(text)
	check("запись " .. text, r and r.s == k[1] and r.m == k[2] and r.level == k[3] and math.abs(r.at - 12.5) < 0.01)
end
for _, bad in { "", "@", "storm_wolf", "a:b:c@d", "storm_wolf:normal:1@" } do check("мусор «" .. bad .. "»", Marks.read(bad) == nil) end
return table.concat(log, "\n") .. "\nошибок " .. fails
