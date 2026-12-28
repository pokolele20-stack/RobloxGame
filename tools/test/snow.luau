-- Правила снежков на сервере: попадания, снеговик, пинки, Большой Бо, трасса, ноги у дороги.
-- bash tools/roblox/run_luau.sh tools/test/snow.luau
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (cond and "ok   " or "FAIL ") .. name .. (extra ~= nil and (" | " .. tostring(extra)) or ""))
end
local G = SSS.Server.Game
-- Соседние модули настоящие, у них подменены только ответы об игроках.
local Net = require(RS.LihFolk.Net)
local calls, sent = {}, {}
Net.Listen = function(name, spec) calls[name] = spec end
Net.Handle = Net.Listen
Net.Push = function(name)
	return {
		Fire = function(_, p, m) table.insert(sent, { name = name, to = p, m = m }) end,
		FireAll = function(_, m) table.insert(sent, { name = name, m = m }) end,
	}
end
local P, Runs, Duels, Progress = require(G.Profile), require(G.Runs), require(G.Duels), require(G.Progress)
local Rules, Fallen, Track, Zones = require(RS.Shared.Snow), require(G.Fallen), require(RS.Shared.Track), require(RS.Shared.Zones)
local Snow = require(G.Snow)

local clock, queue = 100, {}
Snow.now = function() return clock end
Snow.delay = function(t, f, ...) table.insert(queue, { at = clock + t, f = f, a = table.pack(...) }) end
local function pass(secs)
	local till = clock + secs
	while true do
		table.sort(queue, function(a, b) return a.at < b.at end)
		local q = queue[1]
		if not q or q.at > till then break end
		table.remove(queue, 1)
		clock = math.max(clock, q.at)
		q.f(table.unpack(q.a, 1, q.a.n))
	end
	clock = till
end
local people = {}
local function person(name, id, at)
	local p = Instance.new("Folder") p.Name = name
	local shown = Instance.new("StringValue") shown.Name = "DisplayName" shown.Value = name shown.Parent = p
	-- UserId у папки нет: сервер читает его как поле, поэтому игрок это таблица поверх папки.
	local me = setmetatable({ UserId = id, DisplayName = name, attrs = {} }, { __index = {
		SetAttribute = function(s, k, v) s.attrs[k] = v end,
		GetAttribute = function(s, k) return s.attrs[k] end,
	} })
	people[me] = { at = at, way = Vector3.zero, data = { Intro = true, Settings = {} } }
	return me
end
P.get = function(p) return people[p] and people[p].data end
Runs.where = function(p) return people[p].d end
Duels.busy = function(p) return people[p].duel or false end
Duels.find = function(id) for p in people do if p.UserId == id then return p end end return nil end
Progress.onMill = function(p) return people[p].mill or false end
Snow.place = function(p) return people[p].at, people[p].way end
Snow.Init()
local function call(p, name, ...)
	local ok, e = pcall(calls[name].handler, p, ...)
	if not ok then check(name .. " без ошибки", false, e) end
end
local function count(name, f) local n = 0 for _, s in sent do if s.name == name and (not f or f(s.m, s.to)) then n += 1 end end return n end
local a, b, c = person("Olaf", 11, Vector3.new(0, 3, 0)), person("Fox", 22, Vector3.new(30, 3, 0)), person("Bear", 33, Vector3.new(0, 3, 200))

check("номер цели проверяется", not (calls["Snow.Throw"].args[1]("x")) and not (calls["Snow.Throw"].args[1](1.5)) and not (calls["Snow.Throw"].args[1](-1)))
-- Три попадания.
call(a, "Snow.Throw", 22) call(a, "Snow.Throw", 22)
check("чаще паузы не кинуть", count("Snow.Ball") == 1, count("Snow.Ball"))
check("до долёта попадания нет", count("Snow.Hit") == 0)
pass(1) check("одно попадание", count("Snow.Hit") == 1 and not b.attrs.Snowman)
call(a, "Snow.Throw", 22) pass(1) call(a, "Snow.Throw", 22) pass(1)
check("с третьего снеговик", b.attrs.Snowman ~= nil and count("Snow.Hit", function(m) return m.frozen and m.by == "Olaf" and m.to == 22 end) == 1)
local balls = count("Snow.Ball") call(b, "Snow.Throw", 11) check("снеговик не кидает", count("Snow.Ball") == balls)
local hits = count("Snow.Hit") call(a, "Snow.Throw", 22) pass(1) check("в снеговика не попасть", count("Snow.Hit") == hits)
-- Пинок.
call(a, "Snow.Kick", 22) check("издалека не пнуть", count("Snow.Roll") == 0)
people[a].at = Vector3.new(24, 3, 0)
call(a, "Snow.Kick", 22) call(a, "Snow.Kick", 22)
check("пинок один за паузу и от того, кто пнул", count("Snow.Roll", function(m) return (m.way - Vector3.xAxis).Magnitude < 1e-3 end) == 1, count("Snow.Roll"))
pass(6) check("сам растаял", b.attrs.Snowman == nil)
call(a, "Snow.Kick", 22) check("обычного игрока не пнуть", count("Snow.Roll") == 1)
hits = count("Snow.Hit") call(a, "Snow.Throw", 22) pass(1) check("после снеговика передышка", count("Snow.Hit") == hits)
pass(6)
-- Вырывается сам.
for _ = 1, 3 do call(a, "Snow.Throw", 22) pass(1) end
check("снова снеговик", b.attrs.Snowman ~= nil)
for _ = 1, 15 do call(b, "Snow.Break") pass(0.05) end
check("нажатиями вырвался раньше", b.attrs.Snowman == nil)
pass(30)
-- Счёт забывается, промах не считается.
call(a, "Snow.Throw", 22) pass(1) call(a, "Snow.Throw", 22) pass(Rules.MEMORY + 2) call(a, "Snow.Throw", 22) pass(1)
check("старые попадания забыты", b.attrs.Snowman == nil)
pass(20) hits = count("Snow.Hit") call(a, "Snow.Throw", 22) people[b].at += Vector3.new(0, 0, 12) pass(1)
check("отошёл и увернулся", count("Snow.Hit") == hits) people[b].at -= Vector3.new(0, 0, 12)
balls = count("Snow.Ball")
call(a, "Snow.Throw", 33) check("далеко не долетит", count("Snow.Ball") == balls)
call(a, "Snow.Throw", 11) check("в себя не кинуть", count("Snow.Ball") == balls)
call(a, "Snow.Throw", 999) check("в ушедшего не кинуть", count("Snow.Ball") == balls)
people[b].data.Settings.snow_off = true call(a, "Snow.Throw", 22) check("выключил снежки: не трогают", count("Snow.Ball") == balls) people[b].data.Settings.snow_off = nil
people[b].duel = true call(a, "Snow.Throw", 22) check("в гонке вдвоём не трогают", count("Snow.Ball") == balls) people[b].duel = nil
people[b].data.Intro = false call(a, "Snow.Throw", 22) check("новичка на уроке не трогают", count("Snow.Ball") == balls) people[b].data.Intro = true
people[b].mill = true for _ = 1, 4 do call(a, "Snow.Throw", 22) pass(1) end check("на дорожке не замерзает", b.attrs.Snowman == nil) people[b].mill = nil
pass(20) for _ = 1, 3 do call(a, "Snow.Throw", 22) pass(1) end
P.Away:Fire(b) check("уехал: снеговик снят", b.attrs.Snowman == nil)
pass(20)
-- Большой Бо.
people[a].at = Snow.BO + Vector3.new(30, -23, 30) table.clear(sent)
for i = 1, 3 do call(a, "Snow.Throw", 0) pass(5) if i < 3 then check("Бо отвечает " .. i, count("Snow.Ball", function(m) return m.from == 0 and not m.aim end) == i and a.attrs.Snowman == nil) end end
check("на третий Бо лепит снеговика", count("Snow.Ball", function(m) return m.big end) == 1 and count("Snow.Hit", function(m) return m.frozen end) == 1)
pass(20) table.clear(sent) a.attrs.Snowman = nil
local when = {} for _ = 1, 30 do call(a, "Snow.Throw", 0) pass(0.81) for _, s in sent do if s.name == "Snow.Ball" and s.m.from == 0 and not s.m.aim and not when[s] then when[s] = clock table.insert(when, s) end end end
local tight = 99 for i = 2, #when do tight = math.min(tight, when[when[i]] - when[when[i - 1]]) end
check("закидали: Бо бросает по одному, каждый с полным замахом", #when >= 4 and tight >= Rules.BO_TOSS - 0.82, #when .. " за 24 с, теснее всего " .. tight)
pass(20)
-- Трасса.
people[a].d, people[b].d = 1000, 1200 table.clear(sent)
call(a, "Snow.Throw", 22) check("снег в лицо обоим", count("Snow.Face") == 2)
pass(5) call(a, "Snow.Throw", 22) check("второй раз подряд нельзя", count("Snow.Face") == 2)
pass(5) people[b].d = 1500 call(a, "Snow.Throw", 22) check("далеко по трассе нельзя", count("Snow.Face") == 2)
people[b].d = nil call(a, "Snow.Throw", 22) check("из заезда в лагерь нельзя", count("Snow.Face") + count("Snow.Ball") == 2)
-- Ноги.
for i = 1, 40 do Fallen.add("P" .. i, i % 9, 150 + i * 173, if i % 2 == 0 then 1 else -1) end
local bad, total, slow = {}, 0, 0
for seed = 1, 25 do
	local from = os.clock() local marks = Fallen.marks(seed) slow = math.max(slow, os.clock() - from) total += #marks
	local own = {}
	for i, m in marks do
		own[m.u] = (own[m.u] or 0) + 1
		if own[m.u] > 2 then bad.many = true end
		if marks[i - 1] and m.d - marks[i - 1].d < 260 then bad.close = true end
		if Track.giantAt(Track.giantsOf(seed), m.d - 30, m.d + 30) then bad.giant = true end
		for index = math.floor((m.d - 70) / Track.CHUNK), math.floor((m.d + 20) / Track.CHUNK) do for _, it in Track.chunk(seed, index) do
			if it.kind == "block" and math.abs(it.d - m.d) < 14 and math.abs(it.x - m.s * Rules.SIDE) < it.r + 5 then bad.block = true end
		end end
	end
end
check("ноги стоят на свободном месте", next(bad) == nil and total > 25 * 4, total .. " " .. tostring(next(bad)) .. string.format(" %.1f мс", slow * 1000))
local dug = 0 local marks = { { n = "x", u = 1, d = 300, s = 1 }, { n = "y", u = 2, d = 600, s = -1 } }
local i = Rules.pass(marks, 1, 310, Rules.SIDE, function() dug += 1 end) i = Rules.pass(marks, i, 700, Rules.SIDE, function() dug += 1 end)
check("откапывает только проехав рядом", dug == 1 and i == 3)
table.insert(log, fails == 0 and "ВСЁ ПРОШЛО" or "ПРОВАЛОВ " .. fails)
return table.concat(log, "\n")
