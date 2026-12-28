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
local Rules, Plots = require(RS.Shared.Yard), require(RS.Shared.Plots)
local Yard = require(G.Yard)
local clock, queue = 1000, {}
Yard.now = function() return clock end
Yard.delay = function(t, f) table.insert(queue, { at = clock + t, f = f }) end
local function pass(secs)
	clock += secs
	for i = #queue, 1, -1 do if queue[i].at <= clock then table.remove(queue, i).f() end end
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
-- Расписание
for role, life in Rules.LIFE do
	local s = life.stops
	local grows = true
	for i = 2, #s do grows = grows and s[i][1] > s[i - 1][1] end
	check(role .. ": секунды идут вперёд", grows)
	check(role .. ": день кончается там же, где начался", s[1][1] == 0 and s[#s][1] == Rules.LONG and s[1][2] == s[#s][2] and s[1][3] == s[#s][3] and math.abs((s[1].yaw - s[#s].yaw + math.pi) % (2 * math.pi) - math.pi) < 0.01)
	local quiet, part, inside = true, 0, true
	for _, w in life.still do
		part += w[2] - w[1]
		local x, z = Rules.place(role, w[1])
		for t = w[1], w[2], 0.1 do local a, b = Rules.place(role, t) quiet = quiet and math.abs(a - x) + math.abs(b - z) < 0.05 end
	end
	for t = 0, Rules.LONG, 0.1 do local a, b = Rules.place(role, t) inside = inside and math.abs(a) < Rules.HALF - 3 and b > 3 and b < Rules.TO - 3 end
	check(role .. ": в окнах для руки стоит", quiet, string.format("можно гладить %.0f%% дня", part / Rules.LONG * 100))
	check(role .. ": за забор не выходит", inside)
end
check("в доме по одному на роль", #Rules.home("storm_wolf:normal:3,storm_wolf:gold:9,frost_jerboa:ice:1:rare,sun_lion:normal:2") == 2)
-- Рука
local a, b = person(1, 1), person(2, 4)
a.attrs.Home = "storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10"
local function to(role, c, dx) local x, z = Rules.place(role, c) people[b].at = (Plots.yard(1) * CFrame.new(x + dx, 3, z)).Position return x, z end
local function set(c) a.attrs.Yard = Rules.go(1, c, clock) end
set(2) local x, z = to("chief", 2, 8)
check("часы ставятся", math.abs((Rules.clock(1, a.attrs.Yard, clock)) - 2) < 0.01)
pet(b, 1, "chief", 1, x, z, 1) check("чужого вожака погладил", #sent == 1 and sent[1].owner == 1 and sent[1].by == 2)
local c, held = Rules.clock(1, a.attrs.Yard, clock) check("двор замер", held and math.abs(c - 2) < 0.01, a.attrs.Yard)
pet(b, 1, "guard", 1, x, z, 1) check("второй раз сразу нельзя", #sent == 1)
pass(Rules.TURN + Rules.TIME.storm_wolf[1] + 0.5)
c, held = Rules.clock(1, a.attrs.Yard, clock) check("пошёл с того же места", not held and math.abs(c - 2) < 0.6, c)
set(2) to("chief", 2, 40) pet(b, 1, "chief", 1, x, z, 1) check("издалека нельзя", #sent == 1)
set(2) x, z = to("chief", 2, 8) pet(b, 1, "chief", 1, x + 40, z, 1) check("чужое место сцены не принимается", #sent == 1)
b.attrs.Running = true pet(b, 1, "chief", 1, x, z, 1) check("в заезде нельзя", #sent == 1) b.attrs.Running = nil
people[b].duel = true pet(b, 1, "chief", 1, x, z, 1) check("в гонке вдвоём нельзя", #sent == 1) people[b].duel = nil
b.attrs.Snowman = 5 pet(b, 1, "chief", 1, x, z, 1) check("снеговиком нельзя", #sent == 1) b.attrs.Snowman = nil
a.attrs.Home = "frost_jerboa:normal:10" pet(b, 1, "chief", 1, x, z, 1) check("кого нет дома, того не погладишь", #sent == 1)
a.attrs.Home = "storm_wolf:normal:10" pet(b, 1, "nobody", 1, x, z, 1) pet(b, 77, "chief", 1, x, z, 1) check("чужие имена не роняют сервер", #sent == 1)
pet(b, 1, "chief", 1, x, z, 1) check("а теперь можно", #sent == 2)
-- На ходу тоже можно: зверь тормозит. Встреча хозяина не мешает, чужая рука мешает.
pass(30) set(24) x, z = to("chief", 24, 5) pet(b, 1, "chief", 1, x, z + 5, 1) check("на бегу можно", #sent == 3) table.remove(sent)
pass(30) a.attrs.Yard = "0:2.000h" x, z = to("chief", 2, 8) pet(b, 1, "chief", 1, x, z, 1) check("во время встречи можно", #sent == 3) table.remove(sent)
pass(30) a.attrs.Yard = "0:2.000" pet(b, 1, "chief", 1, x, z, 1) check("пока гладит другой, нельзя", #sent == 2) set(2) people[b].data.Met = {} pet(b, 1, "chief", 1, x, z, 1) table.remove(sent)
-- Знакомство и уход посреди сцены
pass(30)
check("досмотрел до конца: знакомы", people[b].data.Met.storm_wolf == true)
pet(b, 1, "chief", 7, x, z, 1) check("сцены с таким номером нет", #sent == 2)
local gone = calls["Yard.Leave"].handler
gone(b) check("уход без поглаживания ничего не делает", #left == 0)
people[b].data.Met = {}
set(2) pet(b, 1, "chief", 1, x, z, 1) pass(2) gone(b)
check("ушёл сразу: остальным сказали, встреча не засчитана", #sent == 3 and #left == 1 and left[1].owner == 1 and not people[b].data.Met.storm_wolf)
c, held = Rules.clock(1, a.attrs.Yard, clock) check("зверь ещё встаёт", held)
pass(Rules.RISE + 0.1) c, held = Rules.clock(1, a.attrs.Yard, clock) check("и двор живёт дальше", not held and math.abs(c - 2) < 0.3, c)
pet(b, 1, "chief", 2, x, z, 1) check("после ухода рука свободна", #sent == 4 and sent[4].n == 2)
pass(4) gone(b) check("посмотрел больше половины: знакомы", people[b].data.Met.storm_wolf == true)
pass(30) c, held = Rules.clock(1, a.attrs.Yard, clock) check("старая остановка новую не держит", not held)
-- Угощение (8) и мяч (9)
do
	local names = {}
	for kind in Rules.PLAY do table.insert(names, kind) end
	check("угощают шестерых", #names == 6, table.concat(names, " "))
	local count = #sent
	local function offer(home, n) pass(30) a.attrs.Home = home set(2) x, z = to("chief", 2, 8) pet(b, 1, "chief", n, x, z, 1) return #sent end
	people[b].data.Met = {}
	check("волка угостил", offer("storm_wolf:normal:10", 8) == count + 1 and sent[#sent].n == 8 and sent[#sent].s == "storm_wolf")
	local d = person(3, 5) people[d].at = people[b].at pet(d, 1, "chief", 9, x, z, 1) check("двое разом: второму отказ", #sent == count + 1)
	a.attrs.Home = "" pass(1) check("хозяин увёл зверя: остановка доиграна", select(2, Rules.clock(1, a.attrs.Yard, clock)))
	pass(Rules.TURN + Rules.time("storm_wolf", 8)) check("потом двор свободен", not select(2, Rules.clock(1, a.attrs.Yard, clock)))
	check("угощение знакомства не даёт", not people[b].data.Met.storm_wolf)
	check("мяч волку бросил", offer("storm_wolf:normal:10", 9) == count + 2)
	pet(b, 1, "chief", 9, x, z, 1) check("подряд нельзя", #sent == count + 2)
	pass(Rules.TURN + 2) gone(b) pass(Rules.RISE + 0.5) check("бросил мяч и ушёл: волк ещё бежит", select(2, Rules.clock(1, a.attrs.Yard, clock)))
	pet(d, 1, "chief", 9, x, z, 1) check("пока бежит, другому отказ", #sent == count + 2)
	pass(3) check("прибежал: двор свободен", not select(2, Rules.clock(1, a.attrs.Yard, clock)))
	check("у кого мяча нет, тому не бросают", offer("phoenix:normal:10", 9) == count + 2) check("у кого угощения нет, того не кормят", offer("sun_lion:normal:10", 8) == count + 2)
	check("номер между сценами не принят", offer("storm_wolf:normal:10", 7) == count + 2)
	pass(30) people[a].at = people[b].at pet(a, 1, "chief", 8, x, z, 1) check("своего тоже можно", #sent == count + 3 and sent[#sent].by == 1)
	pass(30) set(2) to("chief", 2, 6) a.attrs.Down = string.format("%.2f:4:0:0:0:1::storm_wolf.normal.|frost_jerboa.gold.|", clock)
	pet(b, 1, "chief", 8, x, z, 1) pet(b, 1, "chief", 9, x, z, 1) pet(b, 1, "chief", 1, x, z, 1) check("носит ящики с шара: ни угостить, ни бросить мяч, ни погладить", #sent == count + 3)
	pass(16) set(2) to("chief", 2, 6) pet(b, 1, "chief", 8, x, z, 1) check("ящики донёс: можно", #sent == count + 4) a.attrs.Down = nil count += 1
	pass(30) set(2) to("chief", 2, 40) pet(b, 1, "chief", 8, x, z, 1) check("угостить издалека нельзя", #sent == count + 3)
	people[d] = nil
end
check("ступень двора растёт", Rules.level(1, 0) == 1 and Rules.level(2, 0) == 1 and Rules.level(3, 0) == 2 and Rules.level(1, 1) == 2 and Rules.level(6, 0) == 3 and Rules.level(1, 3) == 3)
print(table.concat(log, "\n")) print("провалов " .. fails)
return fails
