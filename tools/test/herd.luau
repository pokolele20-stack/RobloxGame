-- Двор для всего набора (docs/home.md): кто дома, заезд и возвращение, зов хозяина, смена, место под ящик, восемь полных дворов.
-- python3 tools/test/bundle.py tools/test/herd.luau && luau -O2 --codegen out/test.luau
local fails = 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	print((cond and "ok   " or "FAIL ") .. name .. (extra ~= nil and (" | " .. tostring(extra)) or ""))
end
Instance = { new = function() return { Value = "" } end } :: any
PROFILE = { Pets = {}, Team = {}, Trek = {} } :: any
task = { spawn = function(_, why) error(why, 0) end, wait = function() return coroutine.yield() end } :: any
require("Cf")
local Paths, Walk, Yard, Decor = require("Paths"), require("Walk"), require("Yard"), require("Decor")
local T = 7e8
Paths.now = function() return T end
local ALL = { "frost_jerboa", "storm_wolf", "moss_shoebill", "snow_markhor", "ember_tarsier", "sun_lion", "leaf_pangolin", "phoenix", "crystal_nautilus", "night_panther", "frost_mammoth", "spirit_stag", "moon_moth", "dune_secretary" }
for i = #ALL, 1, -1 do if not Yard.ROLE[ALL[i]] then print("     нет такого вида: " .. ALL[i]) ALL[i] = "storm_wolf" end end
local function set(from, to, team)
	local rows = {}
	table.clear(PROFILE.Team)
	for i = from, to do
		local uid = `uid-{i}`
		PROFILE.Pets[uid] = { s = ALL[i], m = "normal", x = 100 }
		if i < from + team then table.insert(PROFILE.Team, uid) end
		table.insert(rows, `{ALL[i]}:normal:10::{Yard.name(uid)}`)
	end
	return table.concat(rows, ",")
end
local function player(at)
	at.Team = "" at.Decor = at.Decor or ""
	return { at = at, IsA = function() return false end, GetAttribute = function(_, name) return at[name] end, SetAttribute = function(_, name, v) at[name] = v end } :: any
end
local function run(t) for _ = 1, t * 60 do T += 1 / 60 Paths.step() end end
local function tracks(me) return Walk.read((Paths.box(me) :: any).Value) end
local function home(me) local n, names = 0, {} for _, k in tracks(me) do if Walk.here(k, T) then n += 1 names[k.role] = k end end return n, names end

check("имена из старой записи свои", (function() local h = Yard.home("sun_lion:gold:9,storm_wolf:normal:3,frost_jerboa:ice:1:rare") return #h == 3 and h[1].role ~= h[2].role and h[2].role ~= h[3].role and h[1].role ~= h[3].role and h[3].g == "rare" end)())
check("имя влезает в запрос", #Yard.name("0a1b2c3d-4e5f-6789") <= 12 and string.find(Yard.name("0a1b2c3d-4e5f-6789"), "%W") == nil, Yard.name("0a1b2c3d-4e5f-6789"))

-- Новичок: единственный зверь в упряжке, и он во дворе.
local me = player({ Home = set(1, 1, 1), Decor = Decor.pack(Decor.START[1]) })
Paths.join(me) run(1)
check("у новичка зверь во дворе через секунду", home(me) == 1)
me.at.Home = set(1, 2, 2) run(1.2)
local late = nil for _, k in tracks(me) do if k.s == ALL[2] then late = k end end
check("новый зверь приходит от гнёзд", late and late.n == Walk.DOOR.nest and late.from > T, late and late.from - T)
run(3) check("и встаёт во дворе", home(me) == 2)
-- Заезд: упряжка ушла, потом бежит домой с дороги.
me.at.Running = true run(1) check("в заезде упряжки во дворе нет", home(me) == 0)
run(60) me.at.Running = false run(1)
local back = 0 for _, k in tracks(me) do back += if k.n == Walk.DOOR.road and k.from > T then 1 else 0 end
check("после заезда бегут с дороги", back == 2, back)
run(8) check("и дома", home(me) == 2)
me.at.Running = true run(0.1) me.at.Running = false run(9) check("вышел и сразу вернулся: оба дома", home(me) == 2)
-- Зов.
local function call(role, x, z)
	local got
	local co = coroutine.create(function() got = Paths.beckon(me, role, x, z, 0) end)
	coroutine.resume(co)
	for _ = 1, 270 do T += 1 / 60 Paths.step() if coroutine.status(co) ~= "dead" then coroutine.resume(co) end end
	return got
end
local names = {} for _, uid in { "uid-1", "uid-2" } do table.insert(names, Yard.name(uid)) end
local since = T
local function sits(role) for _, k in tracks(me) do if k.role == role then for _, a in k.acts do if a.act == "wait" then return a, k end end end end return nil end
for i, at in { { 0, 40 }, { -20, 30 }, { 25, 70 }, { 0, 1 }, { 5, 82 } } do
	since = T
	local ok = call(names[i % 2 + 1], at[1], at[2])
	if not ok then ok = call(names[i % 2 + 1], at[1], at[2]) end -- отказал: экран спросит снова
	local a, k = sits(names[i % 2 + 1])
	local x, z, w = 0, 0, 0
	if a then x, z, w = Walk.place(k, a.a + 0.1) end
	local far = math.sqrt((x - at[1]) ^ 2 + (z - at[2]) ^ 2)
	local face = math.abs(Walk.wrap(math.atan2(at[1] - x, at[2] - z) - w))
	face = math.min(face, math.abs(Walk.wrap(math.atan2(x - at[1], z - at[2]) - w)))
	check(`зов {i}: бежит, садится рядом лицом`, ok and a ~= nil and far < 17 and face < 0.5 and a.a - since < 9 + math.sqrt((k.x - at[1]) ^ 2 + (k.z - at[2]) ^ 2) / 8 + 3, if a then string.format("за %.1f с, до него %.1f, поворот %.2f", a.a - since, far, face) else ok)
	if k and (not a or a.a - since > 5) then for _, l in k.legs do print("     ", l.how, string.format("%.1f..%.1f", l.a - since, l.b - since), (function() local t = "" for i = 1, #l.x, 5 do t ..= string.format("%.0f,%.0f ", l.x[i], l.z[i]) end return t end)()) end end
	if a then
		if T < a.a + 1 then run(a.a + 1 - T) end
		if i % 2 == 1 then
			Paths.heard(me, k.role) run(1.5)
			local b = sits(k.role)
			check("погладили: встаёт и идёт играть", not b or b.b <= T, b and b.b - T)
		else
			run(Yard.WAIT + 1) local b = sits(k.role) check("не дождался: идёт играть", not b or b.b <= T)
		end
	end
	run(3)
end
check("нет такого: не бежит", not call("p000", 0, 30))
-- Пока зверь бежит на зов или ждёт, перемены во дворе его не снимают: вход с готовым ящиком, новая вещь, новый жилец, смена, второй зов.
-- Ящик здесь встаёт в стороне от зверя: легший прямо под него зверя сгоняет, и экран зовёт его заново.
local function calm(name, prepare, change, moment)
	local keep = me
	me = player({ Home = set(1, 2, 2) })
	Paths.join(me)
	prepare(me)
	run(0.2)
	local role = names[1]
	local t = 0
	while t < 12 and not (function() for _, k in tracks(me) do if k.role == role and k.from < T then return true end end return false end)() do run(0.25) t += 0.25 end
	local ok = false
	for _ = 1, 4 do ok = ok or call(role, -14, 60) end -- тесно: экран спросит снова, как и в игре
	local a = sits(role)
	if a and moment == "wait" and T < a.a + 0.5 then run(a.a + 0.5 - T) end
	change(me)
	local lost, gap = nil, 0 -- переложить дорогу в обход новой вещи можно, но сразу
	for _ = 1, 8 * Yard.WAIT do
		run(0.125)
		local b = sits(role)
		if a and T < a.a + Yard.WAIT - 1.5 and (not b or b.b < a.a + Yard.WAIT - 0.5) then gap += 0.125 if gap > 1.5 then lost = lost or T - a.a end else gap = 0 end
	end
	check(`зов держится: {name}`, ok and a ~= nil and lost == nil, lost and string.format("снят на %.2f с", lost))
	Paths.leave(me)
	me = keep
end
local START = Decor.pack(Decor.START[1])
local function none() end
calm("вход с готовым ящиком", function(p) p.at.Crate, p.at.Decor = true, START end, none)
calm("расстановка пришла после входа", function(p) run(0.1) p.at.Crate, p.at.Decor = true, START end, none)
calm("всё пришло порознь", function(p) p.at.Crate = true local h = p.at.Home p.at.Home = "" run(0.3) p.at.Decor = START run(0.3) p.at.Home = h end, none)
for _, moment in { "run", "wait" } do
	local function base(p) p.at.Decor = START end
	local when = if moment == "wait" then "ждёт" else "бежит"
	calm(`ящик появился, {when}`, base, function(p) p.at.Crate = true end, moment)
	calm(`поставили вещь, {when}`, base, function(p) local l = Decor.unpack(START) for _, q in { { 0, 20 }, { -22, 40 }, { 22, 40 }, { 20, 60 } } do local t = Decor.snap("fire", 0, q[1], q[2]) if Decor.free(l, t) then table.insert(l, t) break end end p.at.Decor = Decor.pack(l) end, moment)
	calm(`убрали вещь, {when}`, base, function(p) local l = Decor.unpack(START) table.remove(l, 1) p.at.Decor = Decor.pack(l) end, moment)
	calm(`новый жилец, {when}`, base, function(p) p.at.Home = set(1, 5, 2) end, moment)
	calm(`второй ушёл под седло, {when}`, base, function(p) Paths.out(p, "ride", "uid-2") end, moment)
end
-- Садится перед глазами, а не за спиной у камеры: шестнадцать мест и взглядов, зверь прибегает откуда придётся.
local front, came = 0, 0
for i = 1, 16 do
	local x, z, yaw = -14 + (i * 7) % 28, 20 + (i * 11) % 50, i * 2.4
	local role = names[i % 2 + 1]
	local got
	local co = coroutine.create(function() got = Paths.beckon(me, role, x, z, yaw) end)
	coroutine.resume(co)
	for _ = 1, 270 do T += 1 / 60 Paths.step() if coroutine.status(co) ~= "dead" then coroutine.resume(co) end end
	local a, k = sits(role)
	if got and a then
		came += 1
		local px, pz = Walk.place(k, a.a + 0.1)
		if math.abs(Walk.wrap(math.atan2(px - x, pz - z) - yaw)) < 1.1 then front += 1 else print("     сбоку", i, x, z) end
	end
	run(math.max(1, if a then a.a + 1 - T else 1)) Paths.heard(me, role) run(6)
end
check("на зов садится перед глазами", came >= 12 and front >= came - 2, `{front} из {came}`)
set(1, 2, 2)
-- Место под ящик.
me.at.Crate = true run(12)
local c, near = Yard.CRATE, 99
for _ = 1, 400 do run(0.25) for _, k in tracks(me) do if Walk.here(k, T) then local x, z, w = Walk.place(k, T) for _, d in Walk.body(k.s).discs do near = math.min(near, math.max(math.abs(x + math.sin(w) * d[1] - c.X), math.abs(z + math.cos(w) * d[1] - c.Z)) - d[2]) end end end end
check("в круг ящика никто не заходит", near > Walk.CRATE - 0.05, near)
local list = Decor.unpack(me.at.Decor)
check("и построить там нельзя", not Decor.free(list, Decor.snap("fire", 0, c.X, c.Z), nil, Yard.crate(true)))
for i, ready in Decor.START do local p = Decor.crate(ready, Yard.CRATE) check(`готовый двор {i}: ящику есть место`, p ~= nil and math.sqrt((p.X - c.X) ^ 2 + (p.Z - c.Z) ^ 2) < 12, p and `{p.X} {p.Z}`) end
me.at.Crate = nil run(2)
Paths.leave(me)
-- Мест меньше, чем зверей: за десять минут погулял каждый, упряжка дома всегда.
me = player({ Home = set(1, 14, 3), Decor = Decor.pack(Decor.START[1]) })
Paths.join(me) run(2)
local n0 = home(me)
local was, seen, team = {}, 0, 0
for _ = 1, 600 do run(1) local _, by = home(me) for role in by do if not was[role] then was[role] = true seen += 1 end end for i = 1, 3 do team += if by[Yard.name(`uid-{i}`)] then 1 else 0 end end
check("погуляли все", seen >= 13, `{seen} из 14, сразу {n0}`)
check("упряжка почти всегда дома", team / 1800 > 0.8, team / 1800)
Paths.leave(me)
-- Восемь полных дворов.
local many, gen = {}, Walk.rng(5)
local function die(n) return math.floor(gen() * n) + 1 end
for i = 1, 8 do
	local list = {}
	for _ = 1, 2000 do local t = { id = Decor.order[die(#Decor.order)], cx = die(18) - 1, cz = die(28) - 1, r = die(4) - 1 } if #list < i * 6 and Decor.free(list, t) then table.insert(list, t) end end
	many[i] = player({ Home = set(1, 14, 3), Decor = Decor.pack(list) })
	Paths.join(many[i])
end
run(60)
Paths.spent, Paths.peak = 0, 0
local dry, frames, lived, clock0 = 0, 0, 0, os.clock()
for _ = 1, 300 do run(1) for _, p in many do local n = home(p) lived += n for _, k in tracks(p) do if not Walk.here(k, T) then continue end frames += 1 local e = 0 for _, l in k.legs do e = math.max(e, l.b) end for _, a in k.acts do e = math.max(e, a.b) end if e < T - 4 then dry += 1 end end end end
print(string.format("     восемь дворов: зверей в среднем %.1f, %.2f мс на кадр (всё с проверкой %.2f), самый долгий кадр %.1f мс", lived / 2400, Paths.spent / 18000 * 1000, (os.clock() - clock0) / 18000 * 1000, Paths.peak * 1000))
check("планы успевают", dry / frames < 0.05, dry / frames)
assert(fails == 0, "провалов " .. fails)
