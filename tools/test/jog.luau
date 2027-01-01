-- Разминка на общей дорожке: кто, как часто, надолго ли, и что при этом во дворе. Настоящий Paths, полчаса игры.
-- python3 tools/test/bundle.py tools/test/jog.luau && luau -O2 --codegen out/test.luau
local fails = 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	print((cond and "ok   " or "FAIL ") .. name .. (extra ~= nil and (" | " .. tostring(extra)) or ""))
end
Instance = { new = function() return { Value = "" } end } :: any
PROFILE = { Pets = {}, Team = {}, Trek = {} } :: any
task = { spawn = function(_, why) error(why, 0) end } :: any
require("Cf")
local Paths, Walk, Rules, Plots, Kerb = require("Paths"), require("Walk"), require("Yard"), require("Plots"), require("Kerb")
local T = 7e8
Paths.now = function() return T end
local function person(kinds)
	local home = {}
	PROFILE.Pets, PROFILE.Team = {}, {}
	for i, s in kinds do
		PROFILE.Pets["p" .. i] = { s = s, m = "normal", x = 100 }
		table.insert(home, `{s}:normal:9::{Rules.name("p" .. i)}`)
	end
	local at: any = { Decor = "", Home = table.concat(home, ","), Plot = 1 }
	local root: any = { Position = (Plots.yard(1) * CFrame.new(0, 3, -200)).Position }
	local char = { FindFirstChild = function() return root end }
	return { Character = char, GetAttribute = function(_, k) return at[k] end, SetAttribute = function(_, k, v) at[k] = v end, IsA = function() return true end } :: any, at, root
end
local function play(me, at, sec, each)
	local o = { times = 0, total = 0, long = 0, short = 1e9, few = 99, who = {}, back = 0, lost = 0 }
	local role, since, gone = nil, 0, nil
	for i = 1, sec * 20 do
		T += 1 / 20
		if each then each(i / 20) end
		Paths.step()
		if at.Jog ~= role then
			if at.Jog then
				o.times += 1 since = T o.who[at.Jog] = true
			else
				local long = T - since
				o.total += long o.long = math.max(o.long, long) o.short = math.min(o.short, long)
				gone = { role = role, t = T }
			end
			role = at.Jog
		end
		local home = 0
		for _, a in Paths.tracks(me) do
			if Walk.here(a, T) then home += 1 end
			if gone and a.role == gone.role and a.role ~= at.Jog then
				o.back += 1 gone = nil
			end
		end
		if gone and T - gone.t > 14 then o.lost += 1 gone = nil end
		if i > 600 then o.few = math.min(o.few, home) end
	end
	return o
end
math.randomseed(3)
local me, at = person({ "storm_wolf", "snow_markhor", "frost_jerboa", "frost_mammoth", "hoop_cobra", "prism_ceratops" })
Paths.join(me)
local o = play(me, at, 1800)
local kinds = 0 for _ in o.who do kinds += 1 end
check("раз в минуту-две", o.times >= 10 and o.times <= 24, o.times .. " раз за полчаса")
check("от пятнадцати до тридцати секунд вместе с дорогой", o.short >= 15 and o.long <= 30, string.format("%.1f..%.1f", o.short, o.long))
check("не один и тот же", kinds >= 4, kinds)
check("каждый вернулся во двор за 14 секунд", o.lost == 0 and o.back >= o.times - 1, o.back .. ", потерян " .. o.lost)
check("двор при этом не пуст", o.few >= 3, o.few)
-- Тренировка: пока зверь хозяина на дорожке, никто другой туда не идёт, а с разминки уступают.
local bad = 0
Paths.out(me, "drill", "p1")
play(me, at, 300, function() if at.Jog ~= Rules.name("p1") then bad += 1 end end)
check("идёт тренировка: на дорожке только он", bad == 0, bad)
Paths.out(me, "drill", nil)
check("кончилась: дорожка свободна", at.Jog == nil, at.Jog)
at.Running, bad = true, 0
play(me, at, 300, function() if at.Jog then bad += 1 end end)
check("хозяин в заезде: сами не бегают", bad == 0, bad)
Paths.leave(me)
-- Хозяин стоит у дорожки: она его, разминка не мешает.
local root
me, at, root = person({ "storm_wolf", "snow_markhor", "frost_jerboa", "frost_mammoth" })
root.Position = (Plots.yard(1) * CFrame.new(Plots.side(1) * 8, 3, Rules.TO + 8)).Position
Paths.join(me)
o = play(me, at, 600)
check("хозяин у дорожки: сами не занимают", o.times == 0, o.times)
Paths.leave(me)
for n = 1, 2 do
	me, at = person(n == 1 and { "frost_jerboa" } or { "frost_jerboa", "storm_wolf" })
	Paths.join(me)
	o = play(me, at, 600)
	check(`зверей {n}: двор не пустеет`, o.times == 0, o.times)
	Paths.leave(me)
end
assert(fails == 0, "провалов " .. fails)
